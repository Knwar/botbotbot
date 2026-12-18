/**
 * Hermes event names, per transport, and what the companion's normaliser
 * makes of each (spec §5 RunHub and chat-stream turns, card P0-3 / spikes S1, S8).
 *
 * Status of every entry:
 * - `source`: read in hermes-agent 0.19.0's gateway/platforms/api_server.py
 *   (PyPI sdist, 2026-07-20; the newest source reachable from the dev sandbox).
 *   The pinned image is v1.0.3, so even these are **to confirm in CI**.
 * - `expected`: not in 0.19.0; named by the spec (§5, §9 S1) after the
 *   v1.0.3 docs. **To confirm in CI.**
 * Spikes S1 and S8 record the names they see on the pinned tag
 * (docs/phase0/spikes/*.md, companion/test/fixtures/hermes/<tag>/); the test
 * test/unit/events-mapping.test.ts fails when a committed fixture carries a
 * name that is not listed here, so this file follows the fixtures.
 *
 * Framing (0.19.0, to confirm in CI):
 * - `GET /v1/runs/{id}/events`: `data: {"event": "<name>", "run_id", "timestamp", ...}`;
 *   no `event:` or `id:` lines; a `: stream closed` comment at the end.
 * - `POST /api/sessions/{id}/chat/stream`: `event: <name>` and
 *   `data: {..., "session_id", "run_id", "seq", "ts"}`; ends with `done`.
 *   Its `run_id` is minted per turn and not registered in /v1/runs in 0.19.0
 *   (S1(b) decides whether v1.0.3 differs: chatApprovals).
 */

/** What the normaliser turns an event into (§5, §6). */
export type NormalisedKind =
  | 'run.started'
  | 'text.delta'
  | 'message.completed'
  | 'tool.started'
  | 'tool.completed'
  | 'tool.failed'
  | 'reasoning'
  | 'approval.requested'
  | 'approval.answered'
  | 'clarify.requested'
  | 'clarify.answered'
  | 'run.completed'
  | 'run.failed'
  | 'run.cancelled'
  | 'stream.end'
  | 'ignore';

export type Transport = 'runs' | 'chatStream';
export type Evidence = 'source' | 'expected';

export interface EventMapping {
  name: string;
  kind: NormalisedKind;
  evidence: Evidence;
  /** Fields the normaliser reads (0.19.0 source unless marked expected). */
  fields: readonly string[];
  note?: string;
}

/** Events on `GET /v1/runs/{id}/events` (the name is the JSON's `event` field). */
export const RUN_EVENTS: readonly EventMapping[] = [
  { name: 'message.delta', kind: 'text.delta', evidence: 'source', fields: ['delta'] },
  { name: 'tool.started', kind: 'tool.started', evidence: 'source', fields: ['tool', 'preview'] },
  { name: 'tool.completed', kind: 'tool.completed', evidence: 'source', fields: ['tool', 'duration', 'error'] },
  { name: 'reasoning.available', kind: 'reasoning', evidence: 'source', fields: ['text'] },
  {
    name: 'approval.request',
    kind: 'approval.requested',
    evidence: 'source',
    fields: ['command', 'description', 'pattern_key', 'pattern_keys', 'allow_permanent', 'choices', 'prompt_id', 'execution_generation'],
    note: 'prompt_id and execution_generation are not in 0.19.0 (expected from v1.0.3, §6 resolver); S1 records the real field list',
  },
  { name: 'approval.responded', kind: 'approval.answered', evidence: 'source', fields: ['choice', 'resolved'] },
  {
    name: 'clarify.request',
    kind: 'clarify.requested',
    evidence: 'expected',
    fields: ['question', 'choices', 'prompt_id', 'execution_generation'],
    note: '0.19.0 has no clarify on the run API; answered by POST v1/runs/{id}/clarify (expected)',
  },
  { name: 'clarify.responded', kind: 'clarify.answered', evidence: 'expected', fields: [] },
  { name: 'run.completed', kind: 'run.completed', evidence: 'source', fields: ['output', 'usage'] },
  { name: 'run.failed', kind: 'run.failed', evidence: 'source', fields: ['error'] },
  { name: 'run.cancelled', kind: 'run.cancelled', evidence: 'source', fields: [] },
];

/** Events on `POST /api/sessions/{id}/chat/stream` (the `event:` line). */
export const CHAT_STREAM_EVENTS: readonly EventMapping[] = [
  { name: 'run.started', kind: 'run.started', evidence: 'source', fields: ['run_id', 'session_id', 'user_message'] },
  { name: 'message.started', kind: 'ignore', evidence: 'source', fields: ['message'] },
  { name: 'assistant.delta', kind: 'text.delta', evidence: 'source', fields: ['message_id', 'delta'] },
  { name: 'tool.progress', kind: 'reasoning', evidence: 'source', fields: ['tool_name', 'delta'] },
  { name: 'tool.started', kind: 'tool.started', evidence: 'source', fields: ['tool_name', 'preview', 'args'] },
  { name: 'tool.completed', kind: 'tool.completed', evidence: 'source', fields: ['tool_name', 'preview', 'args'] },
  { name: 'tool.failed', kind: 'tool.failed', evidence: 'source', fields: ['tool_name', 'preview', 'args'] },
  { name: 'assistant.completed', kind: 'message.completed', evidence: 'source', fields: ['content', 'interrupted', 'partial'] },
  {
    name: 'run.completed',
    kind: 'run.completed',
    evidence: 'source',
    fields: ['messages', 'usage'],
    note: 'the completion event of a chat turn (§5: a turn ending without it fails with stream_ended)',
  },
  { name: 'run.cancelled', kind: 'run.cancelled', evidence: 'source', fields: ['interrupted', 'pending_steer'], note: 'a turn stopped through POST v1/runs/{rid}/stop' },
  {
    name: 'run.failed',
    kind: 'run.failed',
    evidence: 'source',
    fields: ['reason', 'error'],
    note:
      "the companion's own failure event for a chat turn (proxy/chat.ts): Hermes's run.failed (a turn that ended unfinished: " +
      'turn_exit_reason), its error event, a non-2xx status or a stream that ended early all become one, carrying `reason`',
  },
  {
    name: 'error',
    kind: 'ignore',
    evidence: 'source',
    fields: ['message'],
    note: "Hermes's error event for a chat turn: proxy/chat.ts follows it with run.failed (reason error), which the normaliser reads",
  },
  { name: 'done', kind: 'stream.end', evidence: 'source', fields: [] },
  {
    name: 'approval.request',
    kind: 'approval.requested',
    evidence: 'expected',
    fields: ['run_id', 'prompt_id', 'execution_generation', 'command', 'description', 'choices'],
    note: 'not emitted by 0.19.0 chat/stream; S1(b) records whether and how v1.0.3 emits it',
  },
  { name: 'approval.responded', kind: 'approval.answered', evidence: 'expected', fields: [] },
  { name: 'clarify.request', kind: 'clarify.requested', evidence: 'expected', fields: ['question', 'choices', 'prompt_id', 'execution_generation'] },
  { name: 'clarify.responded', kind: 'clarify.answered', evidence: 'expected', fields: [] },
];

const byTransport: Record<Transport, ReadonlyMap<string, EventMapping>> = {
  runs: new Map(RUN_EVENTS.map((e) => [e.name, e])),
  chatStream: new Map(CHAT_STREAM_EVENTS.map((e) => [e.name, e])),
};

/** The mapping for an event name, or undefined for a name not seen yet (the normaliser logs and forwards it). */
export function mappingFor(transport: Transport, name: string): EventMapping | undefined {
  return byTransport[transport].get(name);
}

/** Terminal for a run or chat turn (§5). */
export function isTerminalKind(kind: NormalisedKind): boolean {
  return kind === 'run.completed' || kind === 'run.failed' || kind === 'run.cancelled';
}

// ── Provisional field and body shapes (S1 confirms; kept here with the names) ──

/** Whether an `approval.responded` event is Hermes's own timeout-deny (the item expires instead of resolving). */
export function isTimeoutResponse(data: Record<string, unknown>): boolean {
  return data.timeout === true || data.timed_out === true || data.reason === 'timeout' || data.resolved === 'timeout';
}

/**
 * The body of POST v1/runs/{rid}/approval (and a session approval path): §6 resolver step 2.
 * Hermes 1.0.3 takes exactly {request_id, execution_generation, choice}: the
 * prompt's ID goes in `request_id` (events carry it as `prompt_id`), and any
 * other key is refused with 400 invalid_params.
 */
export function approvalAnswerBody(choice: string, promptId: string | null, executionGeneration: number | null): Record<string, unknown> {
  return {
    choice,
    ...(promptId === null ? {} : { request_id: promptId }),
    ...(executionGeneration === null ? {} : { execution_generation: executionGeneration }),
  };
}

/** A clarify answer in Hermes's shape: our `{answer}` or `{choiceId}` translated (provisional). */
export function clarifyAnswerBody(
  answer: { answer?: string; choiceId?: string },
  promptId: string | null,
  executionGeneration: number | null,
): Record<string, unknown> {
  return {
    ...(answer.answer === undefined ? {} : { answer: answer.answer }),
    ...(answer.choiceId === undefined ? {} : { choice_id: answer.choiceId }),
    ...(promptId === null ? {} : { request_id: promptId }),
    ...(executionGeneration === null ? {} : { execution_generation: executionGeneration }),
  };
}
