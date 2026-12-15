import { randomUUID } from 'node:crypto';
import type { Db } from '../db/db.ts';

/** Where the resolver sends an answer (§6): a Hermes run, or a recorded session path. null = unanswerable. */
export type AnswerRoute =
  | { route: 'run'; hermesRunId: string }
  | { route: 'path'; approvalPath: string; clarifyPath: string };

export type ItemKind = 'approval' | 'clarify' | 'failure';
export type ItemStatus = 'pending' | 'unanswerable' | 'resolved' | 'dismissed' | 'expired' | 'superseded';

export interface InboxRow {
  id: string;
  botId: string;
  runId: string | null;
  sessionId: string | null;
  kind: ItemKind;
  promptId: string | null;
  executionGeneration: number | null;
  summary: string;
  payload: Record<string, unknown>;
  risk: 'low' | 'high';
  answerRoute: AnswerRoute | null;
  status: ItemStatus;
  createdAt: number;
  expiresAt: number | null;
  resolvedAt: number | null;
  resolvedByDevice: string | null;
  resolution: Record<string, unknown> | null;
}

interface Raw {
  id: string;
  bot_id: string;
  run_id: string | null;
  session_id: string | null;
  kind: ItemKind;
  prompt_id: string | null;
  execution_generation: number | null;
  summary: string;
  payload: string;
  risk: 'low' | 'high';
  answer_route: string | null;
  status: ItemStatus;
  created_at: number;
  expires_at: number | null;
  resolved_at: number | null;
  resolved_by_device: string | null;
  resolution: string | null;
}

const SELECT = `SELECT i.*, r.session_id AS session_id FROM inbox_items i LEFT JOIN runs r ON r.bot_id = i.bot_id AND r.run_id = i.run_id`;

const toRow = (r: Raw): InboxRow => ({
  id: r.id,
  botId: r.bot_id,
  runId: r.run_id,
  sessionId: r.session_id,
  kind: r.kind,
  promptId: r.prompt_id,
  executionGeneration: r.execution_generation,
  summary: r.summary,
  payload: JSON.parse(r.payload) as Record<string, unknown>,
  risk: r.risk,
  answerRoute: r.answer_route === null ? null : (JSON.parse(r.answer_route) as AnswerRoute),
  status: r.status,
  createdAt: r.created_at,
  expiresAt: r.expires_at,
  resolvedAt: r.resolved_at,
  resolvedByDevice: r.resolved_by_device,
  resolution: r.resolution === null ? null : (JSON.parse(r.resolution) as Record<string, unknown>),
});

const iso = (ms: number | null): string | null => (ms === null ? null : new Date(ms).toISOString());

/** The contract's `InboxItem`: camelCase, ISO times, no `answer_route` or `execution_generation`. */
export function itemJson(i: InboxRow): Record<string, unknown> {
  return {
    id: i.id,
    botId: i.botId,
    runId: i.runId,
    sessionId: i.sessionId,
    kind: i.kind,
    promptId: i.promptId,
    summary: i.summary,
    payload: i.payload,
    risk: i.risk,
    status: i.status,
    answerable: i.answerRoute !== null,
    createdAt: iso(i.createdAt),
    expiresAt: iso(i.expiresAt),
    resolvedAt: iso(i.resolvedAt),
    resolvedByDevice: i.resolvedByDevice,
    resolution: i.resolution,
  };
}

export interface NewItem {
  botId: string;
  runId: string | null;
  kind: ItemKind;
  promptId: string | null;
  executionGeneration: number | null;
  summary: string;
  payload: Record<string, unknown>;
  risk: 'low' | 'high';
  answerRoute: AnswerRoute | null;
  expiresAt: number | null;
}

export class InboxStore {
  /** Item IDs the resolver is answering right now: an upstream echo of that answer must not resolve them as "outside". */
  readonly answering = new Set<string>();
  readonly db: Db;
  private readonly now: () => number;

  constructor(db: Db, now: () => number = Date.now) {
    this.db = db;
    this.now = now;
  }

  get(id: string): InboxRow | null {
    const r = this.db.prepare(`${SELECT} WHERE i.id = ?`).get(id) as Raw | undefined;
    return r === undefined ? null : toRow(r);
  }

  /** `pending` also returns `unanswerable` items (§4); `all` returns everything. Newest first. */
  list(status: string): InboxRow[] {
    const where = status === 'all' ? '' : status === 'pending' ? `WHERE i.status IN ('pending', 'unanswerable')` : `WHERE i.status = ?`;
    const rows = (status === 'all' || status === 'pending'
      ? this.db.prepare(`${SELECT} ${where} ORDER BY i.created_at DESC, i.rowid DESC`).all()
      : this.db.prepare(`${SELECT} ${where} ORDER BY i.created_at DESC, i.rowid DESC`).all(status)) as Raw[];
    return rows.map(toRow);
  }

  /**
   * Creates an item, de-duplicated by (run, kind, prompt). Returns null when
   * it already exists. Without a prompt ID the de-duplication is against the
   * run's still-open item of that kind (SQLite treats NULLs as distinct in
   * the UNIQUE index).
   */
  create(n: NewItem): InboxRow | null {
    if (n.runId !== null) {
      // One failure per run; a prompt ID is the key when Hermes gives one; else the run's open item of that kind.
      const dup =
        n.kind === 'failure'
          ? this.db.prepare(`SELECT 1 FROM inbox_items WHERE bot_id = ? AND run_id = ? AND kind = 'failure'`).get(n.botId, n.runId)
          : n.promptId !== null
            ? this.db.prepare(`SELECT 1 FROM inbox_items WHERE run_id = ? AND kind = ? AND prompt_id = ?`).get(n.runId, n.kind, n.promptId)
            : this.db
                .prepare(`SELECT 1 FROM inbox_items WHERE bot_id = ? AND run_id = ? AND kind = ? AND prompt_id IS NULL AND status IN ('pending', 'unanswerable')`)
                .get(n.botId, n.runId, n.kind);
      if (dup !== undefined) return null;
    }
    const id = randomUUID();
    try {
      this.db
        .prepare(
          `INSERT INTO inbox_items (id, bot_id, run_id, kind, prompt_id, execution_generation, summary, payload, risk, answer_route, status, created_at, expires_at)
           VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)`,
        )
        .run(
          id,
          n.botId,
          n.runId,
          n.kind,
          n.promptId,
          n.executionGeneration,
          n.summary,
          JSON.stringify(n.payload),
          n.risk,
          n.answerRoute === null ? null : JSON.stringify(n.answerRoute),
          n.kind === 'failure' || n.answerRoute !== null ? 'pending' : 'unanswerable',
          this.now(),
          n.expiresAt,
        );
    } catch (err) {
      if (err instanceof Error && 'code' in err && String((err as { code: unknown }).code).startsWith('SQLITE_CONSTRAINT')) return null;
      throw err;
    }
    return this.get(id);
  }

  /** The open item an upstream answer event is about: by prompt ID when given, else the run's newest open item of that kind. */
  findOpen(botId: string, runId: string, kind: 'approval' | 'clarify', promptId: string | null): InboxRow | null {
    const r =
      promptId !== null
        ? (this.db
            .prepare(`${SELECT} WHERE i.bot_id = ? AND i.run_id = ? AND i.kind = ? AND i.prompt_id = ? AND i.status IN ('pending', 'unanswerable')`)
            .get(botId, runId, kind, promptId) as Raw | undefined)
        : (this.db
            .prepare(`${SELECT} WHERE i.bot_id = ? AND i.run_id = ? AND i.kind = ? AND i.status IN ('pending', 'unanswerable') ORDER BY i.created_at DESC, i.rowid DESC LIMIT 1`)
            .get(botId, runId, kind) as Raw | undefined);
    return r === undefined ? null : toRow(r);
  }

  /** A proxied Hermes-shaped answer finds its item by (hermes_run_id, prompt_id) (§4). */
  findByHermesRun(botId: string, hermesRunId: string, kind: 'approval' | 'clarify', promptId: string): InboxRow | null {
    const r = this.db
      .prepare(
        `${SELECT} WHERE i.bot_id = ? AND r.hermes_run_id = ? AND i.kind = ? AND i.prompt_id = ? ORDER BY i.created_at DESC LIMIT 1`,
      )
      .get(botId, hermesRunId, kind, promptId) as Raw | undefined;
    return r === undefined ? null : toRow(r);
  }

  /** Session-route answers (chatApprovalPath / chatClarifyPath) have no run ID: found by (session_id, prompt_id) (§4). */
  findBySession(botId: string, sessionId: string, kind: 'approval' | 'clarify', promptId: string): InboxRow | null {
    const r = this.db
      .prepare(`${SELECT} WHERE i.bot_id = ? AND r.session_id = ? AND i.kind = ? AND i.prompt_id = ? ORDER BY i.created_at DESC LIMIT 1`)
      .get(botId, sessionId, kind, promptId) as Raw | undefined;
    return r === undefined ? null : toRow(r);
  }

  /** Moves an open item to a final status. False when it was not open any more (someone else won). */
  close(id: string, status: Exclude<ItemStatus, 'pending' | 'unanswerable'>, by: string | null, resolution: Record<string, unknown> | null): boolean {
    return (
      this.db
        .prepare(
          `UPDATE inbox_items SET status = ?, resolved_at = ?, resolved_by_device = ?, resolution = ? WHERE id = ? AND status IN ('pending', 'unanswerable')`,
        )
        .run(status, this.now(), by, resolution === null ? null : JSON.stringify(resolution), id).changes === 1
    );
  }

  /** Open items past `expires_at`. */
  due(now: number): InboxRow[] {
    const rows = this.db
      .prepare(`${SELECT} WHERE i.status IN ('pending', 'unanswerable') AND i.expires_at IS NOT NULL AND i.expires_at <= ?`)
      .all(now) as Raw[];
    return rows.map(toRow);
  }

  openCount(botId: string, runId: string): number {
    return (
      this.db
        .prepare(`SELECT COUNT(*) AS n FROM inbox_items WHERE bot_id = ? AND run_id = ? AND kind <> 'failure' AND status IN ('pending', 'unanswerable')`)
        .get(botId, runId) as { n: number }
    ).n;
  }

  /** `waiting` → `running` when nothing is open on the run any more. */
  resumeRun(botId: string, runId: string): void {
    if (this.openCount(botId, runId) > 0) return;
    this.db.prepare(`UPDATE runs SET status = 'running' WHERE bot_id = ? AND run_id = ? AND status = 'waiting'`).run(botId, runId);
  }

  audit(action: string, actor: string | null, target: string | null, detail: Record<string, unknown>, at: number = this.now()): void {
    this.db.prepare('INSERT INTO audit_log (at, device_id, action, target, detail) VALUES (?, ?, ?, ?, ?)').run(at, actor, action, target, JSON.stringify(detail));
  }
}
