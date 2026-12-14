// Results file shape, per-category summary and the Markdown table.
import { CATEGORIES, type Category, type CheckType } from './tasks.ts';
import type { AttemptStatus } from './hermes.ts';

export interface AttemptResult {
  attempt: number;
  status: AttemptStatus;
  runId: string | null;
  /** true/false when checked automatically; null for manual checks or runs that did not complete. */
  passed: boolean | null;
  reason: string;
  latencyMs: number;
  serverLatencyMs: number | null;
  approvalsDenied: number;
  output: string;
  error: string | null;
  usage: Record<string, number> | null;
}

export interface TaskResult {
  id: string;
  category: Category;
  check: CheckType;
  attempts: AttemptResult[];
}

export interface CategorySummary {
  tasks: number;
  attempts: number;
  /** Attempts scored automatically (manual-check attempts excluded). */
  scored: number;
  passed: number;
  /** passed / scored, 0..1; null when nothing was scored. Errors and timeouts count as failures. */
  passRate: number | null;
  /** Attempts with a manual check, waiting for a person to score them. */
  manual: number;
  /** Attempts that did not complete (failed, cancelled, timeout, error). */
  errors: number;
  /** Median client latency over completed attempts, in ms. */
  medianLatencyMs: number | null;
  approvalsDenied: number;
}

export interface RunFile {
  schema: 1;
  date: string;
  startedAt: string;
  finishedAt: string;
  provider: string;
  /** The model_routes alias sent as `model`. */
  model: string;
  /** The real model id behind the alias, when known (EVAL_LOCAL_MODEL / EVAL_FALLBACK_MODEL). */
  modelId?: string | null;
  hermes: { url: string; profile: string };
  repeats: number;
  pagesUrl: string;
  summary: Record<Category | 'all', CategorySummary>;
  tasks: TaskResult[];
}

export function median(values: number[]): number | null {
  if (values.length === 0) return null;
  const s = [...values].sort((a, b) => a - b);
  const mid = Math.floor(s.length / 2);
  return s.length % 2 ? (s[mid] as number) : Math.round(((s[mid - 1] as number) + (s[mid] as number)) / 2);
}

function summariseTasks(tasks: TaskResult[]): CategorySummary {
  const attempts = tasks.flatMap((t) => t.attempts.map((a) => ({ a, manual: t.check === 'manual' })));
  const scored = attempts.filter((x) => !x.manual);
  const passed = scored.filter((x) => x.a.passed === true).length;
  const completed = attempts.filter((x) => x.a.status === 'completed');
  return {
    tasks: tasks.length,
    attempts: attempts.length,
    scored: scored.length,
    passed,
    passRate: scored.length ? passed / scored.length : null,
    manual: attempts.length - scored.length,
    errors: attempts.length - completed.length,
    medianLatencyMs: median(completed.map((x) => x.a.latencyMs)),
    approvalsDenied: attempts.reduce((n, x) => n + x.a.approvalsDenied, 0),
  };
}

export function summarise(tasks: TaskResult[]): Record<Category | 'all', CategorySummary> {
  const out = {} as Record<Category | 'all', CategorySummary>;
  for (const c of CATEGORIES) out[c] = summariseTasks(tasks.filter((t) => t.category === c));
  out.all = summariseTasks(tasks);
  return out;
}

const pct = (r: number | null): string => (r === null ? '–' : `${(r * 100).toFixed(0)}%`);
const secs = (ms: number | null): string => (ms === null ? '–' : `${(ms / 1000).toFixed(1)} s`);

/** One table per run file: pass rate per category and median latency. */
export function markdownTable(run: RunFile): string {
  const lines = [
    `### ${run.provider} (\`${run.model}\`${run.modelId ? ` → \`${run.modelId}\`` : ''}), ${run.date}`,
    '',
    `${String(run.repeats)} runs per task via \`POST v1/runs\` on profile \`${run.hermes.profile || '(default)'}\`.`,
    '',
    '| Category | Tasks | Pass rate | Passed / scored | Manual | Errors | Median latency |',
    '|---|---:|---:|---:|---:|---:|---:|',
  ];
  for (const c of [...CATEGORIES, 'all'] as const) {
    const s = run.summary[c];
    const label = c === 'all' ? '**All**' : c;
    lines.push(
      `| ${label} | ${String(s.tasks)} | ${pct(s.passRate)} | ${String(s.passed)} / ${String(s.scored)} | ${String(s.manual)} | ${String(s.errors)} | ${secs(s.medianLatencyMs)} |`,
    );
  }
  const denied = run.summary.all.approvalsDenied;
  if (denied > 0) lines.push('', `⚠️ ${String(denied)} approval request(s) were denied: the eval profile is not read-only.`);
  return lines.join('\n') + '\n';
}

/**
 * Side-by-side comparison of providers (pass rate and median latency per category). Providers in
 * `notConfigured` get a column marked "not configured" so a missing fallback is visible.
 */
export function comparisonTable(runs: RunFile[], notConfigured: string[] = []): string {
  const head = [
    '| Category |',
    ...runs.map((r) => ` ${r.provider} pass | ${r.provider} median |`),
    ...notConfigured.map((n) => ` ${n} |`),
  ].join('');
  const sep = ['|---|', ...runs.map(() => '---:|---:|'), ...notConfigured.map(() => '---|')].join('');
  const rows = ([...CATEGORIES, 'all'] as const).map((c) =>
    [
      `| ${c === 'all' ? '**All**' : c} |`,
      ...runs.map((r) => ` ${pct(r.summary[c].passRate)} | ${secs(r.summary[c].medianLatencyMs)} |`),
      ...notConfigured.map(() => ' not configured |'),
    ].join(''),
  );
  const note = notConfigured.map((n) => `\n_${n}: not configured (set EVAL_${n.toUpperCase()}_BASE_URL and EVAL_${n.toUpperCase()}_MODEL in evals/.env)._\n`);
  return [head, sep, ...rows].join('\n') + '\n' + note.join('');
}
