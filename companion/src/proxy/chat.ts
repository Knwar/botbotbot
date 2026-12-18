import { randomUUID } from 'node:crypto';
import type { Db } from '../db/db.ts';
import { CHAT_COMPLETED_EVENT, CHAT_ERROR_EVENTS, CHAT_STOPPED_EVENTS, chatRunIdOf, RUN_FAILED_EVENT } from '../runs/events.ts';
import type { HubEvent } from '../runs/hub.ts';
import { SseParser, type SseMessage } from '../runs/sse.ts';

/**
 * A chat-stream turn (spec §5, ADR 8): the tee side of
 * POST api/sessions/{sid}/chat/stream.
 *
 * - The companion makes the turn UUID. The turn is a `runs` row with
 *   origin=chat. Its `run_id` is Hermes's run ID when the stream's first event
 *   carries one, else the local key `chat:<sid>:<uuid>` (never sent to
 *   Hermes). A Hermes run ID seen later is kept in `hermes_run_id` only, so
 *   the ID already given to the app in X-Companion-Run-Id stays valid.
 * - Every event goes to the normaliser (no ring: chat turns cannot be
 *   re-subscribed).
 * - A turn stopped on request ends with `run.cancelled`: the row becomes
 *   `stopped` and nothing fails.
 * - The turn fails on Hermes's error event (`error`), a non-2xx status
 *   (`http_<status>`), or a stream that ends without `run.completed`
 *   (`stream_ended`): the row becomes `failed` and the normaliser gets a
 *   `run.failed` with that `reason`.
 */

export type ChatFailure = 'error' | 'stream_ended' | `http_${string}`;

export interface ChatTurnInput {
  botId: string;
  sessionId: string;
  deviceId: string | null;
  correlationId: string;
}

export interface ChatTurnDeps {
  db: Db;
  onEvent: (e: HubEvent) => void;
  now: () => number;
}

export class ChatTurn {
  readonly turnId = randomUUID();
  readonly localKey: string;
  /** The row's run_id; null until `open` (first event, end, or a non-2xx status). */
  runId: string | null = null;
  hermesRunId: string | null = null;
  private ended = false;
  private readonly parser = new SseParser();
  private readonly decoder = new TextDecoder();
  private readonly pending: SseMessage[] = [];

  private readonly deps: ChatTurnDeps;
  private readonly input: ChatTurnInput;

  constructor(deps: ChatTurnDeps, input: ChatTurnInput) {
    this.deps = deps;
    this.input = input;
    this.localKey = `chat:${input.sessionId}:${this.turnId}`;
  }

  get done(): boolean {
    return this.ended;
  }

  /**
   * Feeds upstream bytes. Returns true once the turn's ID is decided (after
   * its first event), so the caller can send the response headers.
   */
  feed(chunk: Uint8Array): boolean {
    for (const msg of this.parser.feed(this.decoder.decode(chunk, { stream: true }))) {
      if (this.runId === null) {
        this.open(chatRunIdOf(msg.data));
        this.pending.push(msg);
        this.flush();
      } else {
        this.handle(msg);
      }
    }
    return this.runId !== null;
  }

  /** Records the row (once): with Hermes's run ID when given, else the local key. */
  open(hermesRunId: string | null = null): string {
    if (this.runId !== null) return this.runId;
    const insert = this.deps.db.prepare(
      `INSERT INTO runs (run_id, hermes_run_id, bot_id, session_id, origin, status, created_by_device, correlation_id, created_at)
       VALUES (?, ?, ?, ?, 'chat', 'running', ?, ?, ?)
       ON CONFLICT (bot_id, run_id) DO NOTHING`,
    );
    const { botId, sessionId, deviceId, correlationId } = this.input;
    const now = this.deps.now();
    // A Hermes ID that is already a row (it should not be) falls back to the local key.
    if (hermesRunId !== null && insert.run(hermesRunId, hermesRunId, botId, sessionId, deviceId, correlationId, now).changes === 1) {
      this.runId = hermesRunId;
      this.hermesRunId = hermesRunId;
    } else {
      insert.run(this.localKey, hermesRunId, botId, sessionId, deviceId, correlationId, now);
      this.runId = this.localKey;
      this.hermesRunId = hermesRunId;
    }
    return this.runId;
  }

  /** The upstream answered with a non-2xx status: the turn failed. */
  failHttp(status: number): void {
    this.open();
    this.fail(`http_${String(status)}`, null);
  }

  /** The upstream ended (cleanly or broken). Without its completion event, the turn failed. */
  end(): void {
    for (const msg of this.parser.feed('\n\n')) {
      if (this.runId === null) this.open(chatRunIdOf(msg.data));
      this.handle(msg);
    }
    this.open();
    this.flush();
    if (!this.ended) this.fail('stream_ended', null);
  }

  private flush(): void {
    for (const msg of this.pending.splice(0)) this.handle(msg);
  }

  private handle(msg: SseMessage): void {
    if (this.ended) return;
    if (this.hermesRunId === null) {
      const rid = chatRunIdOf(msg.data);
      if (rid !== null) {
        this.hermesRunId = rid;
        this.deps.db.prepare(`UPDATE runs SET hermes_run_id = ? WHERE bot_id = ? AND run_id = ?`).run(rid, this.input.botId, this.runId);
      }
    }
    if (CHAT_ERROR_EVENTS.has(msg.event)) {
      this.fail('error', msg.data, msg.event);
      return;
    }
    this.emit(msg.event, msg.data);
    if (msg.event === CHAT_COMPLETED_EVENT) {
      this.ended = true;
      this.setStatus('completed');
    } else if (CHAT_STOPPED_EVENTS.has(msg.event)) {
      this.ended = true;
      this.setStatus('stopped');
    }
  }

  private fail(reason: ChatFailure, upstreamData: string | null, upstreamEvent?: string): void {
    if (this.ended) return;
    this.ended = true;
    this.setStatus('failed');
    // Hermes's own error event reaches the normaliser first, unless it already is run.failed.
    if (upstreamEvent !== undefined && upstreamEvent !== RUN_FAILED_EVENT && upstreamData !== null) this.emit(upstreamEvent, upstreamData);
    let detail: unknown = null;
    if (upstreamData !== null) {
      try {
        detail = JSON.parse(upstreamData);
      } catch {
        detail = upstreamData;
      }
    }
    // Hermes's run.failed carries the whole turn (messages, usage): only why it failed goes on.
    if (detail !== null && typeof detail === 'object' && !Array.isArray(detail)) {
      detail = Object.fromEntries(Object.entries(detail).filter(([k]) => k !== 'messages' && k !== 'usage' && k !== 'runtime'));
    }
    this.emit(
      RUN_FAILED_EVENT,
      JSON.stringify({ run_id: this.runId, status: 'failed', reason, ...(detail === null ? {} : { error: detail }) }),
    );
  }

  private emit(event: string, data: string): void {
    if (this.runId === null) return;
    this.deps.onEvent({ botId: this.input.botId, runId: this.runId, origin: 'chat', seq: null, event, data });
  }

  private setStatus(status: 'completed' | 'failed' | 'stopped'): void {
    this.deps.db
      .prepare(`UPDATE runs SET status = ?, ended_at = COALESCE(ended_at, ?) WHERE bot_id = ? AND run_id = ? AND status IN ('running', 'waiting')`)
      .run(status, this.deps.now(), this.input.botId, this.runId);
  }
}
