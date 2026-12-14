// Runs every task N times for one provider and writes results/<date>-<provider>.{json,md}.
import { mkdirSync, writeFileSync } from 'node:fs';
import { join } from 'node:path';
import { score } from './check.ts';
import type { HermesClient } from './hermes.ts';
import { markdownTable, summarise, type AttemptResult, type RunFile, type TaskResult } from './report.ts';
import { renderPrompt, type Task } from './tasks.ts';

export interface Provider {
  /** Used in the file name, e.g. "local" or "fallback". */
  name: string;
  /** The model_routes alias sent as `model`. */
  model: string;
  /** The real model id behind the alias (from evals/.env), recorded in the results. */
  modelId?: string | null;
}

export interface RunOptions {
  tasks: Task[];
  client: HermesClient;
  provider: Provider;
  repeats: number;
  fixturesDir: string;
  pagesUrl: string;
  hermes: { url: string; profile: string };
  now?: () => Date;
  log?: (line: string) => void;
}

export function isoDate(d: Date): string {
  return d.toISOString().slice(0, 10);
}

export async function runProvider(o: RunOptions): Promise<RunFile> {
  const now = o.now ?? (() => new Date());
  const log = o.log ?? (() => undefined);
  const startedAt = now();
  const stamp = startedAt.getTime().toString(36);
  const results: TaskResult[] = [];

  for (const task of o.tasks) {
    const input = renderPrompt(task, o.fixturesDir, o.pagesUrl);
    const attempts: AttemptResult[] = [];
    for (let n = 1; n <= o.repeats; n++) {
      // A fresh session per attempt so attempts never see each other's history.
      const outcome = await o.client.run(input, o.provider.model, `eval-${o.provider.name}-${stamp}-${task.id}-${String(n)}`);
      const verdict =
        outcome.status === 'completed'
          ? score(task.check, outcome.output)
          : { passed: task.check.type === 'manual' ? null : false, reason: `run ${outcome.status}: ${outcome.error ?? ''}`.trim() };
      attempts.push({ attempt: n, ...outcome, passed: verdict.passed, reason: verdict.reason });
      const mark = verdict.passed === null ? '?' : verdict.passed ? '✓' : '✗';
      log(`${o.provider.name} ${task.id} #${String(n)} ${mark} ${outcome.status} ${String(outcome.latencyMs)}ms ${verdict.passed === false ? verdict.reason : ''}`.trimEnd());
    }
    results.push({ id: task.id, category: task.category, check: task.check.type, attempts });
  }

  return {
    schema: 1,
    date: isoDate(startedAt),
    startedAt: startedAt.toISOString(),
    finishedAt: now().toISOString(),
    provider: o.provider.name,
    model: o.provider.model,
    modelId: o.provider.modelId ?? null,
    hermes: o.hermes,
    repeats: o.repeats,
    pagesUrl: o.pagesUrl,
    summary: summarise(results),
    tasks: results,
  };
}

/** Writes <date>-<provider>.json and .md; returns their paths. */
export function writeRun(resultsDir: string, run: RunFile): { json: string; md: string } {
  mkdirSync(resultsDir, { recursive: true });
  const base = join(resultsDir, `${run.date}-${run.provider}`);
  writeFileSync(`${base}.json`, JSON.stringify(run, null, 2) + '\n');
  writeFileSync(`${base}.md`, markdownTable(run));
  return { json: `${base}.json`, md: `${base}.md` };
}
