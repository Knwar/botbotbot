import type { Logger } from 'pino';
import type { Db } from '../db/db.ts';
import type { ProfileStore } from '../hermes/profiles.ts';
import { chatTransport, type TestedHermes } from '../hermes/tested.ts';
import { HttpProblem } from '../http/errors.ts';
import { ChatTurn } from '../proxy/chat.ts';
import { runIdOf } from '../proxy/handlers.ts';
import type { HubEvent, RunHub } from '../runs/hub.ts';
import type { InboxRow, InboxStore } from './store.ts';

/**
 * `POST /inbox/{id}/retry` (spec §6): for an expired item, asks Hermes again
 * with "The approval for '<summary>' expired before I answered. Please ask me
 * again.", by transport:
 *  - chatTransport=chat_stream and the item has a session: a chat-stream turn
 *    on that session, opened and drained by the companion; `{runId: null}`;
 *  - runs, chat_stream_degraded, or no session: `POST v1/runs`, with
 *    `X-Hermes-Session-Id` when there is a session; `{runId}`.
 *    (Under chat_stream_degraded a retry always goes as a run: a chat turn
 *    could not be approved again either.)
 */

export interface RetryDeps {
  db: Db;
  store: InboxStore;
  runs: Pick<RunHub, 'startRun' | 'publish'>;
  hermesUrl: string;
  profiles: Pick<ProfileStore, 'profile' | 'keyFor' | 'onUnauthorized'>;
  tested: Pick<TestedHermes, 'chatApprovals' | 'runsHonourSessionId'>;
  fetch?: typeof fetch;
  now?: () => number;
  log?: Pick<Logger, 'warn' | 'info'>;
}

export type RetryTransport = 'chat_stream' | 'run';

/** The message sent to the bot. */
export const retryMessage = (summary: string): string => `The approval for '${summary}' expired before I answered. Please ask me again.`;

/** Which way a retry goes for an item (§6). */
export function retryTransport(tested: Pick<TestedHermes, 'chatApprovals' | 'runsHonourSessionId'>, sessionId: string | null): RetryTransport {
  return chatTransport(tested) === 'chat_stream' && sessionId !== null ? 'chat_stream' : 'run';
}

export class Retrier {
  private readonly d: RetryDeps;
  private readonly now: () => number;
  private readonly doFetch: typeof fetch;

  constructor(deps: RetryDeps) {
    this.d = deps;
    this.now = deps.now ?? Date.now;
    this.doFetch = deps.fetch ?? ((...a) => fetch(...a));
  }

  async retry(itemId: string, deviceId: string | null, correlationId: string): Promise<{ runId: string | null }> {
    const item = this.d.store.get(itemId);
    if (item === null) throw new HttpProblem(404, 'inbox_item_not_found', 'no inbox item with this ID');
    if (item.status !== 'expired') throw new HttpProblem(409, 'not_expired', 'only an expired item can be retried');
    if (item.kind === 'failure') throw new HttpProblem(409, 'not_expired', 'a failure cannot be retried');
    const profile = this.d.profiles.profile(item.botId);
    const key = this.d.profiles.keyFor(item.botId);
    if (profile === undefined || key === null) throw new HttpProblem(502, 'hermes_unauthorized', 'no Hermes key for this bot');
    const message = retryMessage(item.summary);
    const transport = retryTransport(this.d.tested, item.sessionId);
    const headers: Record<string, string> = { authorization: `Bearer ${key}`, 'content-type': 'application/json', 'x-correlation-id': correlationId };

    this.d.store.audit('approval.retry', deviceId, item.id, { transport, runId: item.runId });
    if (transport === 'chat_stream') return this.viaChat(item, profile.prefix, headers, message, deviceId, correlationId);
    return this.viaRun(item, profile.prefix, headers, message, deviceId, correlationId);
  }

  private async viaRun(item: InboxRow, prefix: string, headers: Record<string, string>, message: string, deviceId: string | null, correlationId: string): Promise<{ runId: string }> {
    if (item.sessionId !== null) headers['x-hermes-session-id'] = item.sessionId;
    const res = await this.send(`${this.d.hermesUrl}${prefix}/v1/runs`, headers, { input: message, ...(item.sessionId === null ? {} : { session_id: item.sessionId }) });
    const text = await res.text();
    const runId = runIdOf(text);
    if (runId === null) throw new HttpProblem(502, 'hermes_bad_response', 'Hermes did not name the run it started');
    this.d.runs.startRun({ botId: item.botId, runId, sessionId: item.sessionId, createdByDevice: deviceId, correlationId });
    return { runId };
  }

  private async viaChat(item: InboxRow, prefix: string, headers: Record<string, string>, message: string, deviceId: string | null, correlationId: string): Promise<{ runId: null }> {
    const sid = item.sessionId ?? '';
    const res = await this.send(`${this.d.hermesUrl}${prefix}/api/sessions/${encodeURIComponent(sid)}/chat/stream`, { ...headers, accept: 'text/event-stream' }, { message });
    const turn = new ChatTurn(
      { db: this.d.db, now: this.now, onEvent: (e: HubEvent) => { this.d.runs.publish(e); } },
      { botId: item.botId, sessionId: sid, deviceId, correlationId },
    );
    // Drained to its end in the background, like a proxied turn: tracking does not depend on the phone.
    void (async () => {
      try {
        if (res.body !== null) for await (const chunk of res.body) turn.feed(chunk as Uint8Array);
      } catch (err) {
        this.d.log?.warn({ itemId: item.id, err: String(err) }, 'retry: chat stream broke upstream');
      } finally {
        turn.end();
      }
    })();
    return { runId: null };
  }

  private async send(url: string, headers: Record<string, string>, body: unknown): Promise<Response> {
    let res: Response;
    try {
      res = await this.doFetch(url, { method: 'POST', headers, body: JSON.stringify(body), signal: AbortSignal.timeout(15_000) });
    } catch (err) {
      throw new HttpProblem(502, 'hermes_unreachable', `cannot reach Hermes: ${String(err)}`);
    }
    if (res.status === 429 || res.status === 503) {
      await res.body?.cancel().catch(() => undefined);
      throw new HttpProblem(503, 'hermes_busy', 'Hermes is busy; try again', { retryAfter: Math.max(1, Number(res.headers.get('retry-after')) || 2) });
    }
    if (res.status < 200 || res.status >= 300) {
      await res.body?.cancel().catch(() => undefined);
      throw new HttpProblem(502, 'hermes_error', `Hermes answered ${String(res.status)}`);
    }
    return res;
  }
}
