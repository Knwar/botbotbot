import type { Db } from '../db/db.ts';

/**
 * Persisted companion events and their fan-out to `GET /events` (spec §3, §6).
 *
 * Visibility rule (stated in companion.v1.yaml under GET /events): every
 * device with scope `chat` receives every persisted event, whatever bot or
 * run it belongs to. The one exception is `device.revoked`, which only the
 * revoked device receives (just before its streams close). Token deltas and
 * tool progress are never persisted, so they never reach /events.
 */

export type CompanionKind =
  | 'run.started'
  | 'run.completed'
  | 'run.failed'
  | 'run.stopped'
  | 'approval.requested'
  | 'approval.resolved'
  | 'approval.expired'
  | 'clarify.requested'
  | 'clarify.resolved'
  | 'inbox.changed'
  | 'message.created'
  | 'task.run'
  | 'room.changed'
  | 'appearance.changed'
  | 'pairing.changed'
  | 'device.revoked';

export interface StoredEvent {
  seq: number;
  kind: CompanionKind;
  botId: string;
  runId: string | null;
  at: number;
  /** Kind-specific fields (itemId, reason, deviceId, …). */
  data: Record<string, unknown>;
}

export const EVENT_RETENTION_MS = 7 * 24 * 60 * 60 * 1000;
export const EVENT_MAX_ROWS = 50_000;
const DAY_MS = 24 * 60 * 60 * 1000;

/** The JSON of one event on /events (the contract's `CompanionEvent`). */
export function eventJson(e: StoredEvent): Record<string, unknown> {
  return { seq: e.seq, kind: e.kind, botId: e.botId === '' ? null : e.botId, runId: e.runId, at: new Date(e.at).toISOString(), ...e.data };
}

/** One SSE frame for an event. */
export function eventFrame(e: StoredEvent): string {
  return `id: ${String(e.seq)}\nevent: ${e.kind}\ndata: ${JSON.stringify(eventJson(e))}\n\n`;
}

/** The frame that tells a client its Last-Event-ID is gone: it re-fetches GET /inbox. */
export function resetFrame(seq: number): string {
  return `id: ${String(seq)}\nevent: reset\ndata: {}\n\n`;
}

type Listener = (e: StoredEvent) => void;

interface EventRow {
  seq: number;
  bot_id: string;
  run_id: string | null;
  kind: CompanionKind;
  payload: string;
  created_at: number;
}

const toEvent = (r: EventRow): StoredEvent => ({
  seq: r.seq,
  kind: r.kind,
  botId: r.bot_id,
  runId: r.run_id,
  at: r.created_at,
  data: JSON.parse(r.payload) as Record<string, unknown>,
});

/** Whether a device may see an event (the visibility rule). */
export function visibleTo(deviceId: string, e: Pick<StoredEvent, 'kind' | 'data'>): boolean {
  return e.kind !== 'device.revoked' || e.data.deviceId === deviceId;
}

export class EventBus {
  private readonly listeners = new Set<{ deviceId: string; fn: Listener }>();
  private readonly db: Db;
  private readonly now: () => number;

  constructor(db: Db, now: () => number = Date.now) {
    this.db = db;
    this.now = now;
  }

  /** Persists an event and hands it to every subscriber that may see it. */
  publish(kind: CompanionKind, botId: string, runId: string | null, data: Record<string, unknown> = {}): StoredEvent {
    const at = this.now();
    const info = this.db
      .prepare(`INSERT INTO events (bot_id, run_id, kind, payload, created_at) VALUES (?, ?, ?, ?, ?)`)
      .run(botId, runId, kind, JSON.stringify(data), at);
    const e: StoredEvent = { seq: Number(info.lastInsertRowid), kind, botId, runId, at, data };
    for (const l of [...this.listeners]) {
      if (!visibleTo(l.deviceId, e)) continue;
      try {
        l.fn(e);
      } catch {
        // A subscriber that throws is on a dead stream; its close handler removes it.
      }
    }
    return e;
  }

  /** The highest seq ever issued (survives pruning), 0 when none. */
  lastSeq(): number {
    const r = this.db.prepare(`SELECT seq FROM sqlite_sequence WHERE name = 'events'`).get() as { seq: number } | undefined;
    return r?.seq ?? 0;
  }

  /**
   * Subscribes a device. With a `lastEventId`: replays what it missed, or, when
   * that ID has been pruned (or is newer than anything issued), sends one
   * `reset` and goes live. Without one: live only (the app fetches GET /inbox).
   * `write` receives SSE text. Returns the unsubscribe function.
   */
  open(deviceId: string, lastEventId: string | undefined, write: (sse: string) => void): () => void {
    // Replay and subscribe in one synchronous step (better-sqlite3 is sync), so nothing falls between them.
    const entry: { deviceId: string; fn: Listener } = { deviceId, fn: (e) => { write(eventFrame(e)); } };
    if (lastEventId !== undefined && lastEventId !== '') {
      const id = /^\d{1,15}$/.test(lastEventId) ? Number(lastEventId) : null;
      const newest = this.lastSeq();
      const oldest = (this.db.prepare(`SELECT MIN(seq) AS m FROM events`).get() as { m: number | null }).m;
      const gap = id === null || id > newest || (id < newest && (oldest === null || oldest > id + 1));
      if (gap) {
        write(resetFrame(newest));
      } else {
        const rows = this.db.prepare(`SELECT * FROM events WHERE seq > ? ORDER BY seq`).all(id) as EventRow[];
        for (const r of rows) {
          const e = toEvent(r);
          if (visibleTo(deviceId, e)) write(eventFrame(e));
        }
      }
    }
    this.listeners.add(entry);
    return () => {
      this.listeners.delete(entry);
    };
  }

  get subscribers(): number {
    return this.listeners.size;
  }

  /**
   * Retention (§3): events older than 7 days, then the oldest beyond 50,000
   * rows; used or expired action tokens and pairing codes after 1 day.
   */
  prune(): { events: number; tokens: number; codes: number } {
    const now = this.now();
    let events = this.db.prepare(`DELETE FROM events WHERE created_at < ?`).run(now - EVENT_RETENTION_MS).changes;
    events += this.db
      .prepare(`DELETE FROM events WHERE seq <= (SELECT seq FROM events ORDER BY seq DESC LIMIT 1 OFFSET ?)`)
      .run(EVENT_MAX_ROWS).changes;
    const tokens = this.db
      .prepare(`DELETE FROM action_tokens WHERE (used_at IS NOT NULL AND used_at < ?) OR expires_at < ?`)
      .run(now - DAY_MS, now - DAY_MS).changes;
    const codes = this.db
      .prepare(`DELETE FROM pairing_codes WHERE (used_at IS NOT NULL AND used_at < ?) OR expires_at < ?`)
      .run(now - DAY_MS, now - DAY_MS).changes;
    return { events, tokens, codes };
  }
}
