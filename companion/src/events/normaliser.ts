import type { Logger } from 'pino';
import type { Db } from '../db/db.ts';
import type { TestedHermes } from '../hermes/tested.ts';
import { riskOf } from '../inbox/risk.ts';
import type { AnswerRoute, InboxRow, InboxStore } from '../inbox/store.ts';
import type { HubEvent } from '../runs/hub.ts';
import type { EventBus } from './bus.ts';
import { isTimeoutResponse, mappingFor, type NormalisedKind } from './mapping.ts';

/**
 * The normaliser (spec §6): turns Hermes events, from the RunHub and from the
 * chat-stream tee, into `CompanionEvent`s on the bus and into inbox items.
 *
 * Names come only from events/mapping.ts. A name it does not list is logged
 * and dropped, never guessed. Token deltas and tool progress are not
 * persisted.
 */

export interface NormaliserDeps {
  db: Db;
  store: InboxStore;
  bus: EventBus;
  tested: Pick<TestedHermes, 'chatApprovals' | 'chatApprovalPath' | 'chatClarifyPath'>;
  /** Hermes's approvals.timeout in seconds (config.yaml), the fallback expiry. */
  approvalsTimeoutSec: () => number;
  now?: () => number;
  log?: Pick<Logger, 'warn' | 'debug'>;
  /** Called after an item is created (the push policy's hook, next card). */
  onItemCreated?: (item: InboxRow) => void;
}

interface RunRow {
  origin: 'run' | 'chat';
  hermes_run_id: string | null;
  session_id: string | null;
}

const SUMMARY_MAX = 200;
const str = (v: unknown): string | null => (typeof v === 'string' && v !== '' ? v : null);

/** An expiry from an event: epoch seconds or ms, or an ISO string; null when absent or unusable. */
export function expiryFromEvent(v: unknown): number | null {
  if (typeof v === 'number' && Number.isFinite(v) && v > 0) return v < 1e11 ? Math.round(v * 1000) : Math.round(v);
  if (typeof v === 'string') {
    const t = Date.parse(v);
    return Number.isNaN(t) ? null : t;
  }
  return null;
}

export class Normaliser {
  private readonly d: NormaliserDeps;
  private readonly now: () => number;

  constructor(deps: NormaliserDeps) {
    this.d = deps;
    this.now = deps.now ?? Date.now;
  }

  /** Late binding: buildApp hooks the push policy here once the push service exists. */
  setOnItemCreated(fn: (item: InboxRow) => void): void {
    this.d.onItemCreated = fn;
  }

  /** The RunHub's `onEvent`. */
  onEvent = (e: HubEvent): void => {
    let data: Record<string, unknown> = {};
    try {
      const parsed: unknown = JSON.parse(e.data);
      if (parsed !== null && typeof parsed === 'object' && !Array.isArray(parsed)) data = parsed as Record<string, unknown>;
    } catch {
      /* not JSON: the name decides */
    }
    const transport = e.origin === 'run' ? 'runs' : 'chatStream';
    // v1/runs streams carry the name in the JSON (`data.event`); an SSE `event:` line wins when present.
    const name = e.event !== 'message' ? e.event : (str(data.event) ?? e.event);
    const mapping = mappingFor(transport, name);
    if (mapping === undefined) {
      this.d.log?.warn({ botId: e.botId, runId: e.runId, name, transport }, 'normaliser: unknown upstream event name, dropped');
      return;
    }
    this.apply(mapping.kind, e, data);
  };

  private apply(kind: NormalisedKind, e: HubEvent, data: Record<string, unknown>): void {
    const { bus } = this.d;
    switch (kind) {
      case 'run.started':
        bus.publish('run.started', e.botId, e.runId, { origin: e.origin });
        return;
      case 'run.completed':
        bus.publish('run.completed', e.botId, e.runId);
        return;
      case 'run.cancelled':
        bus.publish('run.stopped', e.botId, e.runId);
        return;
      case 'run.failed':
        this.failed(e, data);
        return;
      case 'approval.requested':
        this.requested(e, data, 'approval');
        return;
      case 'clarify.requested':
        this.requested(e, data, 'clarify');
        return;
      case 'approval.answered':
        this.answeredOutside(e, data, 'approval');
        return;
      case 'clarify.answered':
        this.answeredOutside(e, data, 'clarify');
        return;
      default:
        // text.delta, tool.*, reasoning, message.completed, stream.end, ignore: not persisted.
    }
  }

  private runRow(botId: string, runId: string): RunRow | undefined {
    return this.d.db.prepare(`SELECT origin, hermes_run_id, session_id FROM runs WHERE bot_id = ? AND run_id = ?`).get(botId, runId) as RunRow | undefined;
  }

  /** The route that answers this run's request (§5 table, §6 `answer_route`), or null when nothing can. */
  routeFor(row: RunRow | undefined, runId: string, eventRunId: string | null): AnswerRoute | null {
    if (row === undefined) return null;
    if (row.origin === 'run') return { route: 'run', hermesRunId: row.hermes_run_id ?? runId };
    const hermesRunId = row.hermes_run_id ?? (eventRunId !== null && !eventRunId.startsWith('chat:') ? eventRunId : null);
    const { chatApprovals, chatApprovalPath, chatClarifyPath } = this.d.tested;
    if (chatApprovals === 'run') return hermesRunId === null ? null : { route: 'run', hermesRunId };
    if (chatApprovals === 'session' && chatApprovalPath !== undefined && chatClarifyPath !== undefined && row.session_id !== null) {
      const fill = (t: string): string | null => {
        if (t.includes('{rid}') && hermesRunId === null) return null;
        return `/${t.replaceAll('{sid}', encodeURIComponent(row.session_id ?? '')).replaceAll('{rid}', encodeURIComponent(hermesRunId ?? ''))}`;
      };
      const approvalPath = fill(chatApprovalPath);
      const clarifyPath = fill(chatClarifyPath);
      return approvalPath === null || clarifyPath === null ? null : { route: 'path', approvalPath, clarifyPath };
    }
    return null;
  }

  private requested(e: HubEvent, data: Record<string, unknown>, kind: 'approval' | 'clarify'): void {
    const row = this.runRow(e.botId, e.runId);
    const promptId = promptIdOf(data);
    const gen = typeof data.execution_generation === 'number' ? data.execution_generation : null;
    const command = str(data.command);
    const description = str(data.description);
    const question = str(data.question);
    const tool = str(data.tool) ?? str(data.tool_name);
    const summary = (kind === 'approval' ? (command ?? description ?? tool ?? 'Approval needed') : (question ?? description ?? 'Hermes has a question')).slice(0, SUMMARY_MAX);
    const now = this.now();
    const expiresAt = expiryFromEvent(data.expires_at ?? data.expiresAt) ?? now + this.d.approvalsTimeoutSec() * 1000;
    const item = this.d.store.create({
      botId: e.botId,
      runId: e.runId,
      kind,
      promptId,
      executionGeneration: gen,
      summary,
      payload: payloadOf(data),
      risk: kind === 'approval' ? riskOf({ flagged: data.risk === 'high' || data.dangerous === true, command, description, tool }) : 'low',
      answerRoute: this.routeFor(row, e.runId, str(data.run_id)),
      expiresAt,
    });
    if (item === null) return; // de-duplicated
    this.d.db.prepare(`UPDATE runs SET status = 'waiting' WHERE bot_id = ? AND run_id = ? AND status = 'running'`).run(e.botId, e.runId);
    this.d.bus.publish(`${kind}.requested`, e.botId, e.runId, { itemId: item.id, summary: item.summary, risk: item.risk, answerable: item.answerRoute !== null, expiresAt: new Date(expiresAt).toISOString() });
    this.d.bus.publish('inbox.changed', e.botId, e.runId, { itemId: item.id, status: item.status });
    this.d.onItemCreated?.(item);
  }

  private failed(e: HubEvent, data: Record<string, unknown>): void {
    const reason = str(data.reason);
    this.d.bus.publish('run.failed', e.botId, e.runId, reason === null ? {} : { reason });
    const err = data.error;
    const errObj = err !== null && typeof err === 'object' ? (err as Record<string, unknown>) : null;
    // Hermes's error event says `message`; its run.failed says why the turn ended unfinished.
    const detail = typeof err === 'string' ? err : errObj === null ? null : (str(errObj.message) ?? str(errObj.turn_exit_reason));
    const item = this.d.store.create({
      botId: e.botId,
      runId: e.runId,
      kind: 'failure',
      promptId: null,
      executionGeneration: null,
      summary: `The run failed${reason === null ? '' : ` (${reason})`}${detail === null ? '' : `: ${detail}`}`.slice(0, SUMMARY_MAX),
      payload: payloadOf(data),
      risk: 'low',
      answerRoute: null,
      expiresAt: null,
    });
    if (item === null) return;
    this.d.bus.publish('inbox.changed', e.botId, e.runId, { itemId: item.id, status: item.status });
    this.d.onItemCreated?.(item);
  }

  /** An answer made outside the companion, or Hermes's own timeout (§6). */
  private answeredOutside(e: HubEvent, data: Record<string, unknown>, kind: 'approval' | 'clarify'): void {
    const item = this.d.store.findOpen(e.botId, e.runId, kind, promptIdOf(data));
    if (item === null) return; // already closed (our own answer's echo, or an expiry)
    if (this.d.store.answering.has(item.id)) return; // the resolver is answering it and will finish it
    const timedOut = kind === 'approval' && isTimeoutResponse(data);
    const resolution = { source: 'upstream', ...(str(data.choice) === null ? {} : { choice: data.choice }), ...(timedOut ? { timeout: true } : {}) };
    if (!this.d.store.close(item.id, timedOut ? 'expired' : 'resolved', null, resolution)) return;
    this.d.store.resumeRun(item.botId, e.runId);
    this.d.bus.publish(timedOut ? 'approval.expired' : `${kind}.resolved`, item.botId, e.runId, { itemId: item.id, itemKind: kind, resolution });
    this.d.bus.publish('inbox.changed', item.botId, e.runId, { itemId: item.id, status: timedOut ? 'expired' : 'resolved' });
  }
}

/** The inputs of the request, without Hermes's bookkeeping fields. */
function payloadOf(data: Record<string, unknown>): Record<string, unknown> {
  const out: Record<string, unknown> = {};
  for (const [k, v] of Object.entries(data)) if (k !== 'event' && k !== 'timestamp' && k !== 'run_id') out[k] = v;
  return out;
}

/** The prompt's ID: Hermes 1.0.3 events carry it as `request_id`, earlier ones as `prompt_id`. */
function promptIdOf(data: Record<string, unknown>): string | null {
  return str(data.prompt_id) ?? str(data.request_id);
}
