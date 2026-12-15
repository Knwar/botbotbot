import type { Logger } from 'pino';
import type { Db } from '../db/db.ts';
import type { ProfileStore } from '../hermes/profiles.ts';
import { RUN_FAILED_EVENT, statusAfter, statusFromHermes, TERMINAL_EVENT_FOR, TERMINAL_EVENTS } from './events.ts';
import { RunRing } from './ring.ts';
import { SseParser, type SseMessage } from './sse.ts';
import { isTerminal, type RunFrame, type RunStatus } from './types.ts';

/**
 * RunHub (spec §5, ADR 2): the companion owns run streams so tracking does
 * not depend on the phone.
 *
 * - `startRun` (the proxy calls it on a 202 from POST v1/runs) records the
 *   run and opens ONE upstream GET v1/runs/{rid}/events for it.
 * - Every upstream event goes into a per-run ring (last 5,000, numbered
 *   1, 2, 3, … per run; dropped 10 minutes after the run ends) and to
 *   `onEvent` (the normaliser).
 * - `stream` serves the app's GET .../v1/runs/{rid}/events from the ring:
 *   replay after Last-Event-ID (or from the start), or one `snapshot` frame
 *   when the ID is too old or the ring is empty after a restart; then live.
 * - The upstream reconnects with backoff (1 s → 30 s), passing Hermes's
 *   Last-Event-ID, and reconciles with GET v1/runs/{rid} before reconnecting.
 * - `resume` (boot) resubscribes non-terminal `origin=run` rows and fails
 *   non-terminal chat rows with reason `interrupted`.
 * - A run Hermes no longer knows (404) gets POST v1/runs/{rid}/resolve-unknown,
 *   status `lost` and a `run.failed` event with reason `lost`.
 */

export type FetchFn = typeof fetch;

/** What the normaliser receives for every run event (upstream or synthesised). */
export interface HubEvent {
  botId: string;
  runId: string;
  origin: 'run' | 'chat';
  /** Run seq in the ring; null for chat rows (they have no ring). */
  seq: number | null;
  event: string;
  data: string;
}

export interface StartRunInput {
  botId: string;
  /** Hermes's run id (from the 202 body). */
  runId: string;
  sessionId?: string | null;
  createdByDevice?: string | null;
  idempotencyKey?: string | null;
  correlationId?: string | null;
}

export interface RunHubOptions {
  db: Db;
  hermesUrl: string;
  profiles: Pick<ProfileStore, 'profile' | 'keyFor' | 'onUnauthorized'>;
  /** False while Hermes has not passed the version check: upstream calls wait. Default: always ready. */
  ready?: () => boolean;
  /** The normaliser. Errors it throws are logged and do not stop the stream. */
  onEvent?: (e: HubEvent) => void;
  fetch?: FetchFn;
  log?: Pick<Logger, 'debug' | 'info' | 'warn' | 'error'>;
  now?: () => number;
  ringCap?: number;
  /** How long a run's ring is kept after it ends (default 10 min). */
  retentionMs?: number;
  backoffMinMs?: number;
  backoffMaxMs?: number;
  /** Timeout of the snapshot's GET v1/runs/{rid} and of resolve-unknown (default 5 s). */
  requestTimeoutMs?: number;
}

export const RING_CAP = 5000;
export const RING_RETENTION_MS = 10 * 60 * 1000;

type Listener = (frame: RunFrame | null) => void;

interface Tracked {
  botId: string;
  runId: string;
  ring: RunRing;
  status: RunStatus;
  ended: boolean;
  listeners: Set<Listener>;
  upstreamLastId: string | null;
  seenUpstream: Set<string>;
  conn: AbortController | null;
  dropTimer: NodeJS.Timeout | null;
}

interface RunRow {
  run_id: string;
  bot_id: string;
  origin: 'run' | 'chat';
  status: RunStatus;
  upstream_last_event_id: string | null;
  last_seq: number;
}

type Outcome = 'ended' | 'lost' | 'retry';

const key = (botId: string, runId: string): string => `${botId}\u0000${runId}`;

export class RunHub {
  private readonly runs = new Map<string, Tracked>();
  private readonly o: Required<Omit<RunHubOptions, 'log' | 'onEvent'>> & Pick<RunHubOptions, 'log' | 'onEvent'>;
  private closed = false;
  private readonly sleeps = new Set<{ timer: NodeJS.Timeout; resolve: () => void }>();

  constructor(opts: RunHubOptions) {
    this.o = {
      ready: () => true,
      fetch: (...args) => fetch(...args),
      now: Date.now,
      ringCap: RING_CAP,
      retentionMs: RING_RETENTION_MS,
      backoffMinMs: 1000,
      backoffMaxMs: 30_000,
      requestTimeoutMs: 5000,
      ...opts,
    };
  }

  // ── Interface for the proxy (C4) ────────────────────────────────────────

  /**
   * The proxy got a 202 from POST v1/runs: record the run (`origin=run`,
   * `running`) and open its upstream subscription. Idempotent per (bot, run).
   */
  startRun(input: StartRunInput): void {
    this.o.db
      .prepare(
        `INSERT INTO runs (run_id, hermes_run_id, bot_id, session_id, origin, status, created_by_device, idempotency_key, correlation_id, created_at)
         VALUES (?, ?, ?, ?, 'run', 'running', ?, ?, ?, ?)
         ON CONFLICT (bot_id, run_id) DO NOTHING`,
      )
      .run(input.runId, input.runId, input.botId, input.sessionId ?? null, input.createdByDevice ?? null, input.idempotencyKey ?? null, input.correlationId ?? null, this.o.now());
    const row = this.row(input.botId, input.runId);
    if (row === undefined || isTerminal(row.status)) return;
    this.track(row, false);
  }

  /** The run an Idempotency-Key already created, for the proxy's de-duplication (24 h window is the caller's). */
  findByIdempotencyKey(idempotencyKey: string): { botId: string; runId: string; createdAt: number } | null {
    const r = this.o.db.prepare(`SELECT bot_id, run_id, created_at FROM runs WHERE idempotency_key = ?`).get(idempotencyKey) as
      | { bot_id: string; run_id: string; created_at: number }
      | undefined;
    return r === undefined ? null : { botId: r.bot_id, runId: r.run_id, createdAt: r.created_at };
  }

  /** Whether the companion tracks this run (an `origin=run` row): else the proxy answers 404. */
  knows(botId: string, runId: string): boolean {
    return this.row(botId, runId)?.origin === 'run';
  }

  /** The run's status as the RunHub knows it, or null for an unknown run. */
  status(botId: string, runId: string): RunStatus | null {
    return this.runs.get(key(botId, runId))?.status ?? this.row(botId, runId)?.status ?? null;
  }

  /**
   * The app's run stream: frames to write as SSE (see `formatSse`). Replays
   * after `lastEventId` from the ring, or sends one `snapshot` frame; then
   * live events until the run ends or `signal` aborts. Null when the run is
   * not known (the proxy answers 404).
   */
  stream(botId: string, runId: string, lastEventId: string | undefined, signal?: AbortSignal): AsyncIterable<RunFrame> | null {
    const row = this.row(botId, runId);
    if (row?.origin !== 'run') return null;
    return this.serve(row, lastEventId, signal);
  }

  // ── Boot and shutdown ───────────────────────────────────────────────────

  /**
   * Boot: resubscribe every non-terminal run; fail every non-terminal chat
   * turn with reason `interrupted` (chat streams cannot be re-subscribed).
   */
  resume(): { resubscribed: number; interrupted: number } {
    const open = this.o.db.prepare(`SELECT run_id, bot_id, origin, status, upstream_last_event_id, last_seq FROM runs WHERE status IN ('running', 'waiting')`).all() as RunRow[];
    let resubscribed = 0;
    let interrupted = 0;
    for (const row of open) {
      if (row.origin === 'run') {
        if (this.track(row, true)) resubscribed++;
      } else {
        this.setStatus(row.bot_id, row.run_id, 'failed');
        this.emit({ botId: row.bot_id, runId: row.run_id, origin: 'chat', seq: null, event: RUN_FAILED_EVENT, data: JSON.stringify({ run_id: row.run_id, status: 'failed', reason: 'interrupted' }) });
        interrupted++;
      }
    }
    this.o.log?.info({ resubscribed, interrupted }, 'runhub resumed');
    return { resubscribed, interrupted };
  }

  /** Stops every upstream subscription and ends every app stream (shutdown). */
  close(): void {
    this.closed = true;
    for (const s of this.sleeps) {
      clearTimeout(s.timer);
      s.resolve();
    }
    this.sleeps.clear();
    for (const t of this.runs.values()) {
      t.conn?.abort();
      if (t.dropTimer !== null) clearTimeout(t.dropTimer);
      for (const l of t.listeners) l(null);
      t.listeners.clear();
    }
    this.runs.clear();
  }

  // ── Upstream ────────────────────────────────────────────────────────────

  private track(row: RunRow, partial: boolean): boolean {
    const k = key(row.bot_id, row.run_id);
    if (this.runs.has(k) || this.closed) return false;
    const t: Tracked = {
      botId: row.bot_id,
      runId: row.run_id,
      ring: new RunRing(this.o.ringCap, { resumedAt: partial ? row.last_seq : null }),
      status: row.status,
      ended: false,
      listeners: new Set(),
      upstreamLastId: row.upstream_last_event_id,
      seenUpstream: new Set(),
      conn: null,
      dropTimer: null,
    };
    this.runs.set(k, t);
    void this.subscribe(t).catch((err: unknown) => {
      this.o.log?.error({ err, botId: t.botId, runId: t.runId }, 'runhub subscription crashed');
    });
    return true;
  }

  private async subscribe(t: Tracked): Promise<void> {
    let backoff = this.o.backoffMinMs;
    let attempt = 0;
    while (!t.ended && !this.closed) {
      if (!this.o.ready()) {
        await this.sleep(this.o.backoffMinMs);
        continue;
      }
      let outcome: Outcome = 'retry';
      // Before a reconnect, ask Hermes where the run is: it may have ended,
      // or be gone, while we were disconnected.
      if (attempt > 0) outcome = await this.reconcile(t);
      if (outcome === 'retry') {
        const before = t.ring.lastSeq;
        outcome = await this.connect(t);
        if (t.ring.lastSeq > before) backoff = this.o.backoffMinMs; // made progress
      }
      if (outcome === 'lost') await this.markLost(t);
      if (outcome !== 'retry') return;
      attempt++;
      this.o.log?.debug({ botId: t.botId, runId: t.runId, inMs: backoff }, 'runhub reconnecting');
      await this.sleep(backoff);
      backoff = Math.min(backoff * 2, this.o.backoffMaxMs);
    }
  }

  private url(t: Tracked, suffix: string): string | null {
    const profile = this.o.profiles.profile(t.botId);
    if (profile === undefined) return null;
    return `${this.o.hermesUrl}${profile.prefix}/v1/runs/${encodeURIComponent(t.runId)}${suffix}`;
  }

  private authHeaders(botId: string): Record<string, string> | null {
    const k = this.o.profiles.keyFor(botId);
    return k === null ? null : { authorization: `Bearer ${k}` };
  }

  /** One upstream connection, read to its end. */
  private async connect(t: Tracked): Promise<Outcome> {
    const url = this.url(t, '/events');
    const auth = this.authHeaders(t.botId);
    if (url === null || auth === null) {
      this.o.log?.warn({ botId: t.botId, runId: t.runId }, 'runhub: no profile or key for this bot; will retry');
      return 'retry';
    }
    const conn = new AbortController();
    t.conn = conn;
    try {
      const headers: Record<string, string> = { ...auth, accept: 'text/event-stream', 'cache-control': 'no-cache' };
      if (t.upstreamLastId !== null) headers['last-event-id'] = t.upstreamLastId;
      const res = await this.o.fetch(url, { headers, signal: conn.signal });
      if (res.status === 404) {
        await res.body?.cancel();
        return 'lost';
      }
      if (res.status === 401) {
        await res.body?.cancel();
        this.o.profiles.onUnauthorized(t.botId);
        return 'retry';
      }
      if (res.status < 200 || res.status >= 300 || res.body === null) {
        await res.body?.cancel();
        this.o.log?.warn({ botId: t.botId, runId: t.runId, status: res.status }, 'runhub: upstream refused the event stream');
        return 'retry';
      }
      const parser = new SseParser();
      const decoder = new TextDecoder();
      for await (const chunk of res.body) {
        for (const msg of parser.feed(decoder.decode(chunk as Uint8Array, { stream: true }))) {
          this.ingest(t, msg);
          if (t.ended) {
            conn.abort();
            return 'ended';
          }
        }
      }
      return 'retry'; // the stream ended without a terminal event
    } catch (err) {
      if (!this.closed && !t.ended) this.o.log?.warn({ botId: t.botId, runId: t.runId, err: errText(err) }, 'runhub: upstream stream broke');
      return t.ended ? 'ended' : 'retry';
    } finally {
      if (t.conn === conn) t.conn = null;
    }
  }

  /** GET v1/runs/{rid}: 404 → lost; a terminal status → end the run with a synthesised terminal event. */
  private async reconcile(t: Tracked): Promise<Outcome> {
    let run: { status: number; body: unknown };
    try {
      run = await this.getRun(t.botId, t.runId);
    } catch (err) {
      this.o.log?.debug({ botId: t.botId, runId: t.runId, err: errText(err) }, 'runhub: reconcile failed');
      return 'retry';
    }
    if (run.status === 404) return 'lost';
    if (run.status !== 200) return 'retry';
    const status = statusFromHermes((run.body as { status?: unknown } | null)?.status);
    if (status === 'completed' || status === 'failed' || status === 'stopped') {
      this.append(t, TERMINAL_EVENT_FOR[status], JSON.stringify({ run_id: t.runId, status, reconciled: true }));
      return 'ended';
    }
    return 'retry';
  }

  private async getRun(botId: string, runId: string): Promise<{ status: number; body: unknown }> {
    const profile = this.o.profiles.profile(botId);
    const auth = this.authHeaders(botId);
    if (profile === undefined || auth === null) throw new Error('no profile or key for this bot');
    const res = await this.o.fetch(`${this.o.hermesUrl}${profile.prefix}/v1/runs/${encodeURIComponent(runId)}`, {
      headers: { ...auth, accept: 'application/json' },
      signal: AbortSignal.timeout(this.o.requestTimeoutMs),
    });
    if (res.status === 401) this.o.profiles.onUnauthorized(botId);
    let body: unknown = null;
    try {
      body = await res.json();
    } catch {
      /* not JSON */
    }
    return { status: res.status, body };
  }

  private async markLost(t: Tracked): Promise<void> {
    const url = this.url(t, '/resolve-unknown');
    const auth = this.authHeaders(t.botId);
    if (url !== null && auth !== null) {
      try {
        const res = await this.o.fetch(url, { method: 'POST', headers: auth, signal: AbortSignal.timeout(this.o.requestTimeoutMs) });
        await res.body?.cancel();
        if (res.status >= 300) this.o.log?.warn({ botId: t.botId, runId: t.runId, status: res.status }, 'runhub: resolve-unknown refused');
      } catch (err) {
        this.o.log?.warn({ botId: t.botId, runId: t.runId, err: errText(err) }, 'runhub: resolve-unknown failed');
      }
    }
    this.o.log?.warn({ botId: t.botId, runId: t.runId }, 'runhub: hermes no longer knows this run; marked lost');
    this.append(t, RUN_FAILED_EVENT, JSON.stringify({ run_id: t.runId, status: 'lost', reason: 'lost' }), 'lost');
  }

  private ingest(t: Tracked, msg: SseMessage): void {
    if (msg.id !== null && msg.id !== '') {
      // After a reconnect Hermes may replay what we already have.
      if (t.seenUpstream.has(msg.id)) return;
      t.seenUpstream.add(msg.id);
      // Bounded like the ring: Set keeps insertion order, so the first is the oldest.
      if (t.seenUpstream.size > this.o.ringCap) {
        const oldest = t.seenUpstream.values().next().value;
        if (oldest !== undefined) t.seenUpstream.delete(oldest);
      }
      t.upstreamLastId = msg.id;
    }
    this.append(t, msg.event, msg.data);
  }

  /**
   * Puts one event in the ring, persists the run seq (and Hermes's last event
   * id) so numbering continues after a restart, updates the status, tells the
   * normaliser and the app streams.
   */
  private append(t: Tracked, event: string, data: string, forceStatus?: RunStatus): void {
    if (t.ended) return;
    const frame = t.ring.push(event, data);
    this.o.db
      .prepare(`UPDATE runs SET last_seq = ?, upstream_last_event_id = ? WHERE bot_id = ? AND run_id = ?`)
      .run(frame.id, t.upstreamLastId, t.botId, t.runId);
    const next = forceStatus ?? statusAfter(event);
    if (next !== null && next !== t.status) {
      t.status = next;
      this.setStatus(t.botId, t.runId, next);
    }
    const terminal = forceStatus !== undefined || TERMINAL_EVENTS[event] !== undefined;
    if (terminal) t.ended = true;
    this.emit({ botId: t.botId, runId: t.runId, origin: 'run', seq: frame.id, event, data });
    for (const l of t.listeners) l(frame);
    if (terminal) {
      for (const l of t.listeners) l(null);
      t.listeners.clear();
      t.conn?.abort();
      t.dropTimer = setTimeout(() => {
        this.runs.delete(key(t.botId, t.runId));
      }, this.o.retentionMs);
      t.dropTimer.unref();
    }
  }

  /** For the proxy's chat tee: hands an event to the normaliser, as the hub does for its own. */
  publish(e: HubEvent): void {
    this.emit(e);
  }

  private emit(e: HubEvent): void {
    try {
      this.o.onEvent?.(e);
    } catch (err) {
      this.o.log?.error({ err, botId: e.botId, runId: e.runId, event: e.event }, 'runhub: normaliser threw');
    }
  }

  private setStatus(botId: string, runId: string, status: RunStatus): void {
    const ended = isTerminal(status) ? this.o.now() : null;
    this.o.db
      .prepare(`UPDATE runs SET status = ?, ended_at = COALESCE(ended_at, ?) WHERE bot_id = ? AND run_id = ? AND status NOT IN ('completed', 'failed', 'stopped', 'lost')`)
      .run(status, ended, botId, runId);
  }

  private row(botId: string, runId: string): RunRow | undefined {
    return this.o.db.prepare(`SELECT run_id, bot_id, origin, status, upstream_last_event_id, last_seq FROM runs WHERE bot_id = ? AND run_id = ?`).get(botId, runId) as RunRow | undefined;
  }

  private sleep(ms: number): Promise<void> {
    return new Promise((resolve) => {
      const s = {
        timer: setTimeout(() => {
          this.sleeps.delete(s);
          resolve();
        }, ms),
        resolve,
      };
      s.timer.unref();
      this.sleeps.add(s);
    });
  }

  // ── Serving the app ─────────────────────────────────────────────────────

  private async *serve(row: RunRow, lastEventId: string | undefined, signal: AbortSignal | undefined): AsyncGenerator<RunFrame> {
    const t = this.runs.get(key(row.bot_id, row.run_id));
    const queue: (RunFrame | null)[] = [];
    let wake: (() => void) | null = null;
    const push: Listener = (f) => {
      queue.push(f);
      wake?.();
    };
    const onAbort = (): void => {
      push(null);
    };

    // Listen before reading the ring (same tick), so nothing falls between replay and live.
    const live = t !== undefined && !t.ended;
    if (live) t.listeners.add(push);
    signal?.addEventListener('abort', onAbort, { once: true });
    try {
      if (signal?.aborted === true) return;
      const lastId = parseLastEventId(lastEventId);
      const replay = t === undefined || lastId === null ? null : t.ring.after(lastId);
      if (replay !== null) {
        yield* replay;
      } else {
        // Too old, from before a restart, or the run's ring was dropped.
        const seq = t?.ring.lastSeq ?? row.last_seq;
        yield { id: seq, event: 'snapshot', data: JSON.stringify({ run: await this.snapshotBody(row), stepsTruncated: true }) };
      }
      if (!live) return;
      for (;;) {
        const f = queue.shift();
        if (f === undefined) {
          await new Promise<void>((resolve) => {
            wake = resolve;
          });
          wake = null;
          continue;
        }
        if (f === null) return;
        yield f;
      }
    } finally {
      t?.listeners.delete(push);
      signal?.removeEventListener('abort', onAbort);
    }
  }

  /** Hermes's GET v1/runs/{rid} body; our row when Hermes cannot answer (down, or the run is lost). */
  private async snapshotBody(row: RunRow): Promise<unknown> {
    try {
      const run = await this.getRun(row.bot_id, row.run_id);
      if (run.status === 200 && run.body !== null && typeof run.body === 'object') return run.body;
    } catch {
      /* fall through */
    }
    const status = this.status(row.bot_id, row.run_id) ?? row.status;
    return { id: row.run_id, status };
  }
}

function parseLastEventId(v: string | undefined): number | null {
  if (v === undefined || v === '') return 0;
  return /^\d{1,15}$/.test(v) ? Number(v) : null;
}

function errText(err: unknown): string {
  if (err instanceof Error) return err.cause instanceof Error ? `${err.message}: ${err.cause.message}` : err.message;
  return String(err);
}
