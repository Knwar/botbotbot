/**
 * Hermes run event names the RunHub acts on (spec §5).
 *
 * PROVISIONAL: `events/mapping.ts` (the normaliser's table, checked by the
 * contract test against real Hermes streams) does not exist yet. Until it
 * does, these names are the documented ones; when mapping.ts lands, import
 * them from there and delete this table.
 */
import type { RunStatus } from './types.ts';

export const PROVISIONAL_EVENT_NAMES = true;

/** Terminal run events → the run's final status. */
export const TERMINAL_EVENTS: Readonly<Record<string, RunStatus>> = {
  'run.completed': 'completed',
  'run.failed': 'failed',
  'run.cancelled': 'stopped',
  'run.stopped': 'stopped',
};

/** Events that move a running run to `waiting` (on the user) and back. */
export const WAITING_EVENTS: ReadonlySet<string> = new Set(['approval.request', 'clarify.request']);
export const RESUMED_EVENTS: ReadonlySet<string> = new Set(['approval.responded', 'clarify.responded']);

/** The event the RunHub emits itself when a run fails without Hermes saying so (lost, interrupted). */
export const RUN_FAILED_EVENT = 'run.failed';

/** The terminal event to synthesise when reconciliation finds a run already ended. */
export const TERMINAL_EVENT_FOR: Readonly<Record<'completed' | 'failed' | 'stopped', string>> = {
  completed: 'run.completed',
  failed: 'run.failed',
  stopped: 'run.cancelled',
};

/** The chat stream's completion event: a turn that ends without it (or a stop) failed (§5). */
export const CHAT_COMPLETED_EVENT = 'run.completed';

/** A chat turn stopped on request (POST v1/runs/{rid}/stop): it ends `stopped`, not failed. */
export const CHAT_STOPPED_EVENTS: ReadonlySet<string> = new Set(['run.cancelled', 'run.stopped']);

/** Hermes's error events on a chat stream (S1 records the real name). */
export const CHAT_ERROR_EVENTS: ReadonlySet<string> = new Set(['error', 'run.failed']);

/** Fields of a chat-stream event's data that may hold Hermes's run ID (S1(b) records which). */
export const CHAT_RUN_ID_FIELDS: readonly string[] = ['run_id', 'runId'];

/** Hermes's run ID in a chat-stream event's data, or null. */
export function chatRunIdOf(data: string): string | null {
  let parsed: unknown;
  try {
    parsed = JSON.parse(data);
  } catch {
    return null;
  }
  if (parsed === null || typeof parsed !== 'object') return null;
  for (const f of CHAT_RUN_ID_FIELDS) {
    const v = (parsed as Record<string, unknown>)[f];
    if (typeof v === 'string' && v !== '' && v.length <= 256 && !v.startsWith('chat:')) return v;
  }
  return null;
}

/** Maps the `status` of Hermes's GET v1/runs/{rid} body onto ours (provisional, P0 confirms). */
export function statusFromHermes(status: unknown): RunStatus | null {
  switch (status) {
    case 'queued':
    case 'pending':
    case 'running':
    case 'in_progress':
      return 'running';
    case 'waiting':
    case 'requires_action':
    case 'awaiting_approval':
      return 'waiting';
    case 'completed':
    case 'succeeded':
      return 'completed';
    case 'failed':
    case 'error':
      return 'failed';
    case 'cancelled':
    case 'canceled':
    case 'stopped':
      return 'stopped';
    default:
      return null;
  }
}

/** Status a run moves to after `event`, or null when the event does not change it. */
export function statusAfter(event: string): RunStatus | null {
  const terminal = TERMINAL_EVENTS[event];
  if (terminal !== undefined) return terminal;
  if (WAITING_EVENTS.has(event)) return 'waiting';
  if (RESUMED_EVENTS.has(event)) return 'running';
  return null;
}
