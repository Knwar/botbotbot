import { once } from 'node:events';
import { PassThrough, Readable } from 'node:stream';
import type { FastifyReply, FastifyRequest } from 'fastify';
import { deviceOf } from '../auth/hook.ts';
import type { Db } from '../db/db.ts';
import type { EventBus } from '../events/bus.ts';
import type { StreamRegistry } from '../devices/streams.ts';
import type { HermesGate } from '../hermes/gate.ts';
import { chatTransport, type TestedHermes } from '../hermes/tested.ts';
import type { Handlers } from '../http/contract.ts';
import { HttpProblem } from '../http/errors.ts';
import type { RunHub } from '../runs/hub.ts';
import { formatSse } from '../runs/sse.ts';
import { applyChatSettings } from '../control/chats.ts';
import { ChatTurn } from './chat.ts';
import { withContext, type MessageStore } from '../messages/store.ts';
import { HermesClient, queryOf, SSE_HEADERS, type Upstream } from './upstream.ts';

/**
 * The Hermes proxy's route handlers (spec §5), keyed by the contract's
 * operationId. The allowlist is the contract: a path or method that has no
 * operation under /bots/{id}/hermes/ is a 404 from the router.
 */

export const IDEMPOTENCY_TTL_MS = 24 * 60 * 60 * 1000;
/** How long a chat turn waits for its first event before the response headers go out anyway. */
export const CHAT_HEAD_WAIT_MS = 1000;

export interface ProxyDeps {
  db: Db;
  /** Messages the bot sent on its own: the next chat turn hands them to Hermes as context. */
  messages: MessageStore;
  client: HermesClient;
  runs: RunHub;
  gate: HermesGate;
  tested: TestedHermes;
  streams: StreamRegistry;
  now: () => number;
  /** Where `inbox.changed` goes when a deleted session's open items are dismissed. */
  bus?: Pick<EventBus, 'publish'>;
  /** Tests: how long a chat turn waits for its first event (default CHAT_HEAD_WAIT_MS). */
  chatHeadWaitMs?: number;
}

type Params = { id: string; sid?: string; rid?: string; jid?: string };

const enc = encodeURIComponent;

/** operationId → the Hermes path below the profile prefix. */
const PASSTHROUGH: Record<string, { method: 'GET' | 'POST' | 'PATCH'; path: (p: Params) => string }> = {
  hermesGetCapabilities: { method: 'GET', path: () => '/v1/capabilities' },
  hermesListModels: { method: 'GET', path: () => '/v1/models' },
  hermesListSessions: { method: 'GET', path: () => '/api/sessions' },
  hermesCreateSession: { method: 'POST', path: () => '/api/sessions' },
  hermesGetSession: { method: 'GET', path: (p) => `/api/sessions/${enc(p.sid ?? '')}` },
  hermesUpdateSession: { method: 'PATCH', path: (p) => `/api/sessions/${enc(p.sid ?? '')}` },
  hermesListSessionMessages: { method: 'GET', path: (p) => `/api/sessions/${enc(p.sid ?? '')}/messages` },
  hermesAddSessionMessage: { method: 'POST', path: (p) => `/api/sessions/${enc(p.sid ?? '')}/messages` },
  hermesGetRun: { method: 'GET', path: (p) => `/v1/runs/${enc(p.rid ?? '')}` },
  // Scheduled jobs (the app's Routines). Hermes serves them at /api/jobs.
  hermesListJobs: { method: 'GET', path: () => '/api/jobs' },
  hermesPauseJob: { method: 'POST', path: (p) => `/api/jobs/${enc(p.jid ?? '')}/pause` },
  hermesResumeJob: { method: 'POST', path: (p) => `/api/jobs/${enc(p.jid ?? '')}/resume` },
};

const NO_BODY = new Set([204, 205, 304]);

/** Sends Hermes's answer on as it is (status, allowlisted headers, body streamed). */
async function relay(reply: FastifyReply, up: Upstream, extra: Record<string, string> = {}): Promise<FastifyReply> {
  void reply.code(up.status);
  for (const [k, v] of Object.entries(up.headers)) if (k !== 'content-length') void reply.header(k, v);
  if (up.sse) for (const [k, v] of Object.entries(SSE_HEADERS)) void reply.header(k, v);
  for (const [k, v] of Object.entries(extra)) void reply.header(k, v);
  if (NO_BODY.has(up.status)) {
    await up.body.dump();
    return reply.send();
  }
  return reply.send(up.body);
}

/** Reads a small upstream body (a JSON answer) in full. */
async function readText(up: Upstream, limit = 1_000_000): Promise<string> {
  const chunks: Buffer[] = [];
  let size = 0;
  for await (const c of up.body) {
    const b = Buffer.from(c as Uint8Array);
    size += b.length;
    if (size > limit) throw new HttpProblem(502, 'hermes_bad_response', 'Hermes sent an answer that is too large');
    chunks.push(b);
  }
  return Buffer.concat(chunks).toString('utf8');
}

export function makeProxyHandlers(deps: ProxyDeps): Handlers {
  const { client, runs, db, gate } = deps;
  /** Run creations in flight per Idempotency-Key, so a concurrent repeat waits for the first. */
  const inflight = new Map<string, Promise<string>>();

  const handlers: Handlers = {};

  for (const [operationId, spec] of Object.entries(PASSTHROUGH)) {
    handlers[operationId] = async (req: FastifyRequest, reply: FastifyReply) => {
      gate.assertReady();
      const params = req.params as Params;
      const up = await client.call({ botId: params.id, path: spec.path(params), query: queryOf(req.url), method: spec.method, req });
      return relay(reply, up);
    };
  }

  // ── Stop and steer: a chat turn's local key becomes its Hermes run ID ────

  /** The Hermes run ID behind `rid`: itself, or the Hermes ID a chat turn's local key stands for. */
  function hermesRunFor(botId: string, rid: string): string {
    if (!rid.startsWith('chat:')) return rid;
    const row = db.prepare(`SELECT hermes_run_id FROM runs WHERE bot_id = ? AND run_id = ?`).get(botId, rid) as
      | { hermes_run_id: string | null }
      | undefined;
    if (row?.hermes_run_id == null) throw new HttpProblem(409, 'run_not_started', 'Hermes has not named this turn\'s run yet; try again');
    return row.hermes_run_id;
  }

  for (const [operationId, verb] of [['hermesStopRun', 'stop'], ['hermesSteerRun', 'steer']] as const) {
    handlers[operationId] = async (req: FastifyRequest, reply: FastifyReply) => {
      gate.assertReady();
      const { id: botId, rid = '' } = req.params as Params;
      const path = `/v1/runs/${enc(hermesRunFor(botId, rid))}/${verb}`;
      return relay(reply, await client.call({ botId, path, query: queryOf(req.url), method: 'POST', req }));
    };
  }

  // ── DELETE api/sessions/{sid}: its open inbox items go with it ───────────

  handlers.hermesDeleteSession = async (req: FastifyRequest, reply: FastifyReply) => {
    gate.assertReady();
    const { id: botId, sid = '' } = req.params as Params;
    const up = await client.call({ botId, path: `/api/sessions/${enc(sid)}`, query: queryOf(req.url), method: 'DELETE', req });
    if (up.status >= 200 && up.status < 300) {
      const dismissed = db
        .prepare(
          `UPDATE inbox_items SET status = 'dismissed', resolved_at = ?
           WHERE bot_id = ? AND status IN ('pending', 'unanswerable')
             AND run_id IN (SELECT run_id FROM runs WHERE bot_id = ? AND session_id = ?)`,
        )
        .run(deps.now(), botId, botId, sid).changes;
      if (dismissed > 0) deps.bus?.publish('inbox.changed', botId, null, { reason: 'session_deleted', sessionId: sid });
    }
    return relay(reply, up);
  };

  // ── POST v1/runs: de-duplicated, recorded, followed ──────────────────────

  handlers.hermesCreateRun = async (req: FastifyRequest, reply: FastifyReply) => {
    gate.assertReady();
    const { id: botId } = req.params as Params;
    client.profile(botId); // 404 bot_not_found before anything is recorded
    // A chat turn sent as a run takes the chat's model and effort.
    const sessionId = headerOf(req, 'x-hermes-session-id');
    if (sessionId !== null) applyChatSettings(db, botId, sessionId, req.body, { model: true });
    const key = headerOf(req, 'idempotency-key');
    if (key === null) {
      await createRun(req, reply, botId, null);
      return reply;
    }

    // A repeat of a key that is still being created waits for that creation.
    const pending = inflight.get(key);
    if (pending !== undefined) return replay(reply, botId, await pending, req);
    const existing = findKey(botId, key);
    if (existing !== null) return replay(reply, botId, existing, req);

    // createRun answers the client itself; the promise carries the run ID for waiters.
    const creation = createRun(req, reply, botId, key);
    inflight.set(key, creation.catch(() => ''));
    try {
      await creation;
    } finally {
      inflight.delete(key);
    }
    return reply;
  };

  /** The run an Idempotency-Key created within 24 h, or null. A key from another bot is a 409. */
  function findKey(botId: string, key: string): string | null {
    const found = runs.findByIdempotencyKey(key);
    if (found === null) return null;
    if (deps.now() - found.createdAt >= IDEMPOTENCY_TTL_MS) {
      // Expired: free the key (it is UNIQUE) so it can be used again.
      db.prepare(`UPDATE runs SET idempotency_key = NULL WHERE idempotency_key = ?`).run(key);
      return null;
    }
    if (found.botId !== botId) throw new HttpProblem(409, 'idempotency_key_conflict', 'this Idempotency-Key was used for another bot');
    return found.runId;
  }

  function replay(reply: FastifyReply, botId: string, runId: string, req: FastifyRequest): FastifyReply {
    if (runId === '') {
      // The first request failed before it made a run: this one is a fresh attempt.
      throw new HttpProblem(409, 'idempotency_in_progress', 'the first request with this Idempotency-Key did not create a run; retry', { retryAfter: 1 });
    }
    req.log.info({ botId, runId, idempotent: true }, 'run request de-duplicated');
    void reply.header('idempotent-replayed', 'true');
    return reply.code(202).send({ run_id: runId, id: runId, status: runs.status(botId, runId) ?? 'running' });
  }

  /**
   * Puts the bot's unattached messages in front of the user's text in the
   * request body's `field`. Returns the newest message ID it added, or null
   * when there were none (or no text to add them to). Chat-stream turns only:
   * under chatTransport `runs` a chat turn and a task look the same.
   */
  function attachContext(req: FastifyRequest, botId: string, field: 'message'): number | null {
    const body = req.body as Record<string, unknown> | undefined;
    const content = body?.[field];
    if (body === undefined || (typeof content !== 'string' && !Array.isArray(content))) return null;
    const pending = deps.messages.unattached(botId);
    const last = pending.at(-1);
    if (last === undefined) return null;
    if (typeof content === 'string') {
      body[field] = withContext(pending, content);
    } else {
      // Parts (text and images): the context goes into the first text part, or a new one in front.
      const parts = content as unknown[];
      const i = parts.findIndex((p) => typeof p === 'object' && p !== null && (p as { type?: unknown }).type === 'text');
      const first = i < 0 ? undefined : (parts[i] as { text?: unknown });
      const text = typeof first?.text === 'string' ? first.text : '';
      const part = { ...(first ?? {}), type: 'text', text: withContext(pending, text) };
      body[field] = i < 0 ? [part, ...parts] : parts.map((p, j) => (j === i ? part : p));
    }
    return last.id;
  }

  /** Forwards POST v1/runs. Resolves with the run ID ('' when Hermes did not create one); the client is answered here. */
  async function createRun(req: FastifyRequest, reply: FastifyReply, botId: string, key: string | null): Promise<string> {
    const up = await client.call({ botId, path: '/v1/runs', query: queryOf(req.url), method: 'POST', req });
    if (up.status < 200 || up.status >= 300) {
      // 429 (max_concurrent_runs), 503 and the rest come back as they are, Retry-After included.
      await relay(reply, up);
      return '';
    }
    const text = await readText(up);
    const runId = runIdOf(text);
    if (runId === null) throw new HttpProblem(502, 'hermes_bad_response', 'Hermes did not name the run it started');
    runs.startRun({
      botId,
      runId,
      sessionId: headerOf(req, 'x-hermes-session-id'),
      createdByDevice: deviceOf(req).id,
      idempotencyKey: key,
      correlationId: req.id,
    });
    void reply.code(up.status);
    for (const [k, v] of Object.entries(up.headers)) if (k !== 'content-length') void reply.header(k, v);
    void reply.send(text);
    return runId;
  }

  // ── GET v1/runs/{rid}/events: served by RunHub ───────────────────────────

  handlers.hermesRunEvents = async (req: FastifyRequest, reply: FastifyReply) => {
    gate.assertReady();
    const { id: botId, rid = '' } = req.params as Params;
    const abort = new AbortController();
    const frames = runs.stream(botId, rid, headerOf(req, 'last-event-id') ?? undefined, abort.signal);
    if (frames === null) throw new HttpProblem(404, 'run_not_found', 'this run was not started through the companion');
    const body = Readable.from(sseText(frames), { objectMode: false });
    const done = deps.streams.open(deviceOf(req).id, () => {
      abort.abort();
    });
    const finish = (): void => {
      abort.abort();
      done();
    };
    body.once('close', finish);
    req.raw.once('close', finish);
    for (const [k, v] of Object.entries(SSE_HEADERS)) void reply.header(k, v);
    return reply.send(body);
  };

  // ── POST api/sessions/{sid}/chat/stream: passthrough + tee + drain ───────

  handlers.hermesChatStream = async (req: FastifyRequest, reply: FastifyReply) => {
    gate.assertReady();
    const { id: botId, sid = '' } = req.params as Params;
    if (chatTransport(deps.tested) === 'runs') {
      throw new HttpProblem(409, 'use_runs', 'send chat turns as POST v1/runs with X-Hermes-Session-Id (chatTransport is runs)');
    }
    const turn = new ChatTurn(
      { db, now: deps.now, onEvent: (e) => { runs.publish(e); } },
      { botId, sessionId: sid, deviceId: deviceOf(req).id, correlationId: req.id },
    );
    // Messages the bot sent on its own since the last turn go along, so Hermes
    // knows what the user is answering. They are marked once Hermes took the turn.
    const context = attachContext(req, botId, 'message');
    // The chat's reasoning effort; its model is the session's lock in Hermes.
    applyChatSettings(db, botId, sid, req.body, { model: false });
    // No abort signal: the upstream is read to its end even if the phone goes away.
    const up = await client.call({ botId, path: `/api/sessions/${enc(sid)}/chat/stream`, query: queryOf(req.url), method: 'POST', req });
    if (up.status >= 200 && up.status < 300 && context !== null) deps.messages.markAttached(botId, context);
    const runIdHeader = (): Record<string, string> => ({ 'x-companion-run-id': turn.runId ?? turn.open() });

    if (up.status < 200 || up.status >= 300) {
      turn.failHttp(up.status);
      return relay(reply, up, runIdHeader());
    }

    const out = new PassThrough();
    let decided!: () => void;
    const headDecided = new Promise<void>((r) => { decided = r; });
    const timer = setTimeout(() => { turn.open(); decided(); }, deps.chatHeadWaitMs ?? CHAT_HEAD_WAIT_MS);
    timer.unref();

    // The drain: runs to the end of the upstream whatever the client does.
    void (async () => {
      try {
        for await (const chunk of up.body) {
          const bytes = chunk as Uint8Array;
          if (turn.feed(bytes)) decided();
          if (!out.destroyed && !out.write(bytes)) {
            await Promise.race([once(out, 'drain'), once(out, 'close')]).catch(() => undefined);
          }
        }
      } catch (err) {
        req.log.warn({ botId, sid, err: String(err) }, 'chat stream broke upstream');
        out.destroy();
      } finally {
        clearTimeout(timer);
        turn.end();
        decided();
        if (!out.destroyed) out.end();
      }
    })();

    await headDecided;
    void reply.code(up.status);
    for (const [k, v] of Object.entries(up.headers)) if (k !== 'content-length') void reply.header(k, v);
    for (const [k, v] of Object.entries({ ...SSE_HEADERS, ...runIdHeader() })) void reply.header(k, v);
    return reply.send(out);
  };

  return handlers;
}

function headerOf(req: FastifyRequest, name: string): string | null {
  const v = req.headers[name];
  return typeof v === 'string' && v !== '' ? v : null;
}

/** Hermes's run ID in a POST v1/runs answer (`run_id`, else `id`). */
export function runIdOf(text: string): string | null {
  let body: unknown;
  try {
    body = JSON.parse(text);
  } catch {
    return null;
  }
  if (body === null || typeof body !== 'object') return null;
  for (const f of ['run_id', 'id']) {
    const v = (body as Record<string, unknown>)[f];
    if (typeof v === 'string' && v !== '' && v.length <= 256) return v;
  }
  return null;
}

async function* sseText(frames: AsyncIterable<import('../runs/types.ts').RunFrame>): AsyncGenerator<string> {
  for await (const f of frames) yield formatSse(f);
}
