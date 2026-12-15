import type { Logger } from 'pino';
import type { EventBus } from '../events/bus.ts';
import { approvalAnswerBody, clarifyAnswerBody } from '../events/mapping.ts';
import type { ProfileStore } from '../hermes/profiles.ts';
import { HttpProblem } from '../http/errors.ts';
import type { InboxRow, InboxStore } from './store.ts';

/**
 * The one resolver (spec §6, ADR 3): `POST /inbox/{id}/resolve`, the proxied
 * Hermes-shaped answer paths and `POST /actions/{token}` all come here.
 *
 *  1. the item must be open and not past `expires_at` (410), and have an
 *     `answer_route` (422);
 *  2. Hermes is called on that route, never on `run_id`, so a local
 *     `chat:` key can never reach Hermes;
 *  3. a Hermes 409 marks the item `superseded`; a 503 is retried up to 3
 *     times (honouring Retry-After) inside one 8 s cap, then 503
 *     `hermes_busy` and the item stays pending;
 *  4. on success the item is resolved, the run goes back to `running`, the
 *     audit log gets the moment Hermes accepted (exit test E1) and the bus an
 *     `approval.resolved` / `clarify.resolved`.
 */

export const RESOLVE_CAP_MS = 8000;
export const MAX_RETRIES_503 = 3;

export type Answer =
  | { dismiss: true }
  | { choice: 'once' | 'session' | 'always' | 'deny' }
  | { answer: string }
  | { choiceId: string };

/**
 * What `POST /actions/{token}` (C7) calls: the same resolver as the app's
 * `POST /inbox/{id}/resolve`. `ctx.canApprove` is true for an action token
 * (it is bound to one device, item and choice, and issued only to devices
 * with scope `approve`).
 */
export interface ItemResolver {
  resolve(itemId: string, answer: Answer, ctx: ResolveContext): Promise<InboxRow>;
}

export interface ResolverDeps {
  store: InboxStore;
  bus: EventBus;
  hermesUrl: string;
  profiles: Pick<ProfileStore, 'profile' | 'keyFor' | 'onUnauthorized'>;
  fetch?: typeof fetch;
  now?: () => number;
  /** The whole resolve is capped at this (default 8 s). */
  capMs?: number;
  /** Tests: replaces setTimeout-based waiting between retries. */
  sleep?: (ms: number) => Promise<void>;
  log?: Pick<Logger, 'info' | 'warn'>;
}

export interface ResolveContext {
  /** The device answering; null for an action token's device is still a device. */
  deviceId: string | null;
  /** Whether the device holds scope `approve` (dismiss needs only `chat`). */
  canApprove: boolean;
}

const realSleep = (ms: number): Promise<void> => new Promise((r) => setTimeout(r, ms));

export class Resolver implements ItemResolver {
  private readonly d: ResolverDeps;
  private readonly now: () => number;
  private readonly cap: number;
  private readonly sleep: (ms: number) => Promise<void>;
  private readonly doFetch: typeof fetch;
  /** Per item: the tail of the answers queued on it, so a second press waits for the first. */
  private readonly chains = new Map<string, Promise<unknown>>();

  constructor(deps: ResolverDeps) {
    this.d = deps;
    this.now = deps.now ?? Date.now;
    this.cap = deps.capMs ?? RESOLVE_CAP_MS;
    this.sleep = deps.sleep ?? realSleep;
    this.doFetch = deps.fetch ?? ((...a) => fetch(...a));
  }

  /** Answers an item. Concurrent answers to one item run one after the other: the first wins, the rest see `already_resolved`. */
  resolve(itemId: string, answer: Answer, ctx: ResolveContext): Promise<InboxRow> {
    const prev = this.chains.get(itemId) ?? Promise.resolve();
    const run = prev.catch(() => undefined).then(() => this.run(itemId, answer, ctx));
    this.chains.set(itemId, run);
    const clear = (): void => {
      if (this.chains.get(itemId) === run) this.chains.delete(itemId);
    };
    run.then(clear, clear);
    return run;
  }

  private async run(itemId: string, answer: Answer, ctx: ResolveContext): Promise<InboxRow> {
    const { store } = this.d;
    let item = store.get(itemId);
    if (item === null) throw new HttpProblem(404, 'inbox_item_not_found', 'no inbox item with this ID');

    // 1. open and not expired.
    item = this.settleExpiry(item);
    if (item.status === 'expired') throw new HttpProblem(410, 'expired', 'this request has expired');
    if (item.status !== 'pending' && item.status !== 'unanswerable') throw new HttpProblem(409, 'already_resolved', `this item is already ${item.status}`);

    if ('dismiss' in answer) return this.dismiss(item, ctx);
    this.matchKind(item, answer);
    if (!ctx.canApprove) throw new HttpProblem(403, 'insufficient_scope', 'answering needs the "approve" scope');
    if (item.answerRoute === null) throw new HttpProblem(422, 'unanswerable', 'this server version cannot answer this request from here');

    // 2-3. Hermes, on the item's route only.
    store.answering.add(item.id);
    try {
      await this.callHermes(item, answer);
    } catch (err) {
      if (err instanceof Superseded) {
        if (store.close(item.id, 'superseded', ctx.deviceId, { by: 'hermes_409' })) this.finish(item, 'superseded');
        throw new HttpProblem(409, 'already_resolved', 'someone else answered first');
      }
      if (err instanceof Gone) {
        if (store.close(item.id, 'expired', null, { by: `hermes_${String(err.status)}` })) this.finish(item, 'expired');
        throw new HttpProblem(410, 'expired', 'Hermes no longer has this request');
      }
      throw err;
    } finally {
      store.answering.delete(item.id);
    }

    // 4. success: Hermes accepted at `at`.
    const at = this.now();
    const resolution = 'choice' in answer ? { choice: answer.choice } : 'answer' in answer ? { answer: answer.answer } : { choiceId: answer.choiceId };
    if (store.close(item.id, 'resolved', ctx.deviceId, resolution)) {
      store.audit(`${item.kind}.resolved`, ctx.deviceId, item.id, { runId: item.runId, summary: item.summary, risk: item.risk, ...resolution }, at);
      if ('choice' in answer && answer.choice === 'always') {
        store.audit('approval.always', ctx.deviceId, item.id, { summary: item.summary, payload: item.payload }, at);
      }
      this.finish(item, 'resolved', resolution);
    }
    return store.get(item.id) ?? item;
  }

  /** An open item past its expiry becomes expired right here, whenever the sweeper has not got to it. */
  private settleExpiry(item: InboxRow): InboxRow {
    if ((item.status === 'pending' || item.status === 'unanswerable') && item.expiresAt !== null && item.expiresAt <= this.now()) {
      if (this.d.store.close(item.id, 'expired', null, { by: 'companion' })) this.finish(item, 'expired');
      return this.d.store.get(item.id) ?? item;
    }
    return item;
  }

  private matchKind(item: InboxRow, answer: Exclude<Answer, { dismiss: true }>): void {
    const ok = item.kind === 'approval' ? 'choice' in answer : item.kind === 'clarify' ? 'answer' in answer || 'choiceId' in answer : false;
    if (!ok) throw new HttpProblem(400, 'invalid_body', `the body does not match a ${item.kind} item`);
  }

  private dismiss(item: InboxRow, ctx: ResolveContext): InboxRow {
    if (item.kind !== 'failure' && item.status !== 'unanswerable') {
      throw new HttpProblem(400, 'invalid_body', 'only a failure or an unanswerable item can be dismissed');
    }
    if (this.d.store.close(item.id, 'dismissed', ctx.deviceId, { dismissed: true })) {
      this.d.store.audit(`${item.kind}.dismissed`, ctx.deviceId, item.id, { runId: item.runId, summary: item.summary });
      this.finish(item, 'dismissed');
    }
    return this.d.store.get(item.id) ?? item;
  }

  /** After an item closes: wake the run, emit the events. */
  private finish(item: InboxRow, status: string, resolution?: Record<string, unknown>): void {
    if (item.runId !== null) this.d.store.resumeRun(item.botId, item.runId);
    if (item.kind !== 'failure') {
      const kind = status === 'expired' ? 'approval.expired' : status === 'resolved' ? (item.kind === 'approval' ? 'approval.resolved' : 'clarify.resolved') : null;
      if (kind !== null) this.d.bus.publish(kind, item.botId, item.runId, { itemId: item.id, itemKind: item.kind, ...(resolution === undefined ? {} : { resolution }) });
    }
    this.d.bus.publish('inbox.changed', item.botId, item.runId, { itemId: item.id, status });
  }

  /** POSTs the answer to the item's route, within the 8 s cap. Throws Superseded, Gone or an HttpProblem. */
  private async callHermes(item: InboxRow, answer: Exclude<Answer, { dismiss: true }>): Promise<void> {
    const route = item.answerRoute;
    if (route === null) throw new HttpProblem(422, 'unanswerable', 'no answer route');
    const profile = this.d.profiles.profile(item.botId);
    const key = this.d.profiles.keyFor(item.botId);
    if (profile === undefined || key === null) throw new HttpProblem(502, 'hermes_unauthorized', 'no Hermes key for this bot');

    let path: string;
    if (route.route === 'run') path = `/v1/runs/${encodeURIComponent(route.hermesRunId)}/${item.kind === 'approval' ? 'approval' : 'clarify'}`;
    else path = item.kind === 'approval' ? route.approvalPath : route.clarifyPath;
    const body =
      item.kind === 'approval' && 'choice' in answer
        ? approvalAnswerBody(answer.choice, item.promptId, item.executionGeneration)
        : clarifyAnswerBody(answer as { answer?: string; choiceId?: string }, item.promptId, item.executionGeneration);

    const deadline = this.now() + this.cap;
    const busy = (retryAfter: number): HttpProblem => new HttpProblem(503, 'hermes_busy', 'Hermes is busy; try again', { retryAfter });
    for (let attempt = 0; ; attempt++) {
      const remaining = deadline - this.now();
      if (remaining <= 0) throw busy(2);
      let res: Response;
      try {
        res = await this.doFetch(`${this.d.hermesUrl}${profile.prefix}${path}`, {
          method: 'POST',
          headers: { authorization: `Bearer ${key}`, 'content-type': 'application/json', accept: 'application/json' },
          body: JSON.stringify(body),
          signal: AbortSignal.timeout(remaining),
        });
      } catch (err) {
        if (err instanceof Error && (err.name === 'TimeoutError' || err.name === 'AbortError')) throw busy(2);
        this.d.log?.warn({ itemId: item.id, err: String(err) }, 'resolver: Hermes unreachable');
        throw new HttpProblem(502, 'hermes_unreachable', 'cannot reach Hermes');
      }
      await res.body?.cancel().catch(() => undefined);
      if (res.status >= 200 && res.status < 300) return;
      if (res.status === 409) throw new Superseded();
      if (res.status === 404 || res.status === 410) throw new Gone(res.status);
      if (res.status === 401) {
        this.d.profiles.onUnauthorized(item.botId);
        throw new HttpProblem(502, 'hermes_unauthorized', 'Hermes refused the key');
      }
      if (res.status === 503) {
        const retryAfter = Math.max(1, Number(res.headers.get('retry-after')) || 1);
        if (attempt >= MAX_RETRIES_503 || this.now() + retryAfter * 1000 >= deadline) throw busy(retryAfter);
        await this.sleep(retryAfter * 1000);
        continue;
      }
      throw new HttpProblem(502, 'hermes_error', `Hermes answered ${String(res.status)}`);
    }
  }
}

class Superseded extends Error {}
class Gone extends Error {
  readonly status: number;
  constructor(status: number) {
    super(`hermes ${String(status)}`);
    this.status = status;
  }
}
