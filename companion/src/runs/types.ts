export type RunStatus = 'running' | 'waiting' | 'completed' | 'failed' | 'stopped' | 'lost';

export const TERMINAL_STATUSES: ReadonlySet<RunStatus> = new Set(['completed', 'failed', 'stopped', 'lost']);

export function isTerminal(status: string): boolean {
  return TERMINAL_STATUSES.has(status as RunStatus);
}

/** One SSE frame on the app's run stream: `id` is the per-run sequence number. */
export interface RunFrame {
  id: number;
  event: string;
  /** The event's data as Hermes sent it (the RunEvent shape), or the snapshot JSON. */
  data: string;
}
