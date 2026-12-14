// Loads and validates evals/tasks/*.yaml (spec §9, "Eval harness (S6)").
//
// A task is {id, category, prompt, fixtures[], check: {type, expected}}.
// A YAML file holds one task or a list of tasks.
import { existsSync, readdirSync, readFileSync } from 'node:fs';
import { join, normalize, isAbsolute } from 'node:path';
import { parse } from 'yaml';

export const CATEGORIES = ['triage', 'scheduling', 'search', 'summarise'] as const;
export type Category = (typeof CATEGORIES)[number];

export const CHECK_TYPES = ['json_match', 'regex', 'contains', 'manual'] as const;
export type CheckType = (typeof CHECK_TYPES)[number];

/** For `contains`: every entry must appear; an entry that is a list passes if any of its strings appears. */
export type ContainsEntry = string | string[];

export type Check =
  | { type: 'json_match'; expected: Record<string, unknown> }
  | { type: 'regex'; expected: string; flags?: string }
  | { type: 'contains'; expected: ContainsEntry[] }
  | { type: 'manual'; expected: string };

export interface Task {
  id: string;
  category: Category;
  prompt: string;
  /** Paths relative to evals/fixtures. Files under pages/ are served by the static server; others are inlined. */
  fixtures: string[];
  check: Check;
}

export class TaskError extends Error {}

function isRecord(v: unknown): v is Record<string, unknown> {
  return typeof v === 'object' && v !== null && !Array.isArray(v);
}

function parseCheck(where: string, raw: unknown): Check {
  if (!isRecord(raw)) throw new TaskError(`${where}: check must be a mapping`);
  const { type, expected } = raw;
  switch (type) {
    case 'json_match':
      if (!isRecord(expected)) throw new TaskError(`${where}: json_match expects a mapping`);
      return { type, expected };
    case 'regex': {
      if (typeof expected !== 'string') throw new TaskError(`${where}: regex expects a string`);
      const flags = raw['flags'];
      if (flags !== undefined && typeof flags !== 'string') throw new TaskError(`${where}: flags must be a string`);
      try {
        new RegExp(expected, flags);
      } catch (e) {
        throw new TaskError(`${where}: invalid regex: ${(e as Error).message}`);
      }
      return flags === undefined ? { type, expected } : { type, expected, flags };
    }
    case 'contains': {
      const list = typeof expected === 'string' ? [expected] : expected;
      const ok =
        Array.isArray(list) &&
        list.length > 0 &&
        list.every(
          (e) =>
            (typeof e === 'string' && e.trim() !== '') ||
            (Array.isArray(e) && e.length > 0 && e.every((s) => typeof s === 'string' && s.trim() !== '')),
        );
      if (!ok) throw new TaskError(`${where}: contains expects a non-empty string or list of strings / lists of strings`);
      return { type, expected: list as ContainsEntry[] };
    }
    case 'manual':
      if (typeof expected !== 'string' || expected.trim() === '')
        throw new TaskError(`${where}: manual expects a rubric string`);
      return { type, expected };
    default:
      throw new TaskError(`${where}: unknown check type ${JSON.stringify(type)}`);
  }
}

export function parseTask(where: string, raw: unknown): Task {
  if (!isRecord(raw)) throw new TaskError(`${where}: a task must be a mapping`);
  const { id, category, prompt, fixtures, check } = raw;
  if (typeof id !== 'string' || !/^[a-z0-9][a-z0-9-]*$/.test(id))
    throw new TaskError(`${where}: id must be lower-case letters, digits and dashes`);
  const at = `${where} (${id})`;
  if (typeof category !== 'string' || !(CATEGORIES as readonly string[]).includes(category))
    throw new TaskError(`${at}: category must be one of ${CATEGORIES.join(', ')}`);
  if (typeof prompt !== 'string' || prompt.trim() === '') throw new TaskError(`${at}: prompt is required`);
  const fx = fixtures ?? [];
  if (!Array.isArray(fx) || !fx.every((f) => typeof f === 'string'))
    throw new TaskError(`${at}: fixtures must be a list of paths`);
  for (const f of fx) {
    if (isAbsolute(f) || normalize(f).startsWith('..')) throw new TaskError(`${at}: fixture ${f} must stay inside fixtures/`);
  }
  return {
    id,
    category: category as Category,
    prompt,
    fixtures: fx,
    check: parseCheck(at, check),
  };
}

/** Loads every *.yaml / *.yml in `dir`, sorted by file name; checks ids are unique and fixtures exist. */
export function loadTasks(dir: string, fixturesDir: string): Task[] {
  const files = readdirSync(dir)
    .filter((f) => f.endsWith('.yaml') || f.endsWith('.yml'))
    .sort();
  const tasks: Task[] = [];
  const seen = new Set<string>();
  for (const file of files) {
    const doc: unknown = parse(readFileSync(join(dir, file), 'utf8'));
    const items = Array.isArray(doc) ? doc : [doc];
    items.forEach((item, i) => {
      const task = parseTask(`${file}[${String(i)}]`, item);
      if (seen.has(task.id)) throw new TaskError(`${file}: duplicate task id ${task.id}`);
      seen.add(task.id);
      for (const f of task.fixtures) {
        if (!existsSync(join(fixturesDir, f))) throw new TaskError(`${file} (${task.id}): missing fixture ${f}`);
      }
      tasks.push(task);
    });
  }
  return tasks;
}

/**
 * The text sent as the run's `input`: the prompt with {{PAGES_URL}} replaced, followed by every
 * non-page fixture inlined in order. Page fixtures (pages/...) are only reachable over HTTP.
 */
export function renderPrompt(task: Task, fixturesDir: string, pagesUrl: string): string {
  const base = pagesUrl.replace(/\/+$/, '');
  let text = task.prompt.replaceAll('{{PAGES_URL}}', base).trimEnd();
  for (const f of task.fixtures) {
    if (f.startsWith('pages/')) continue;
    const body = readFileSync(join(fixturesDir, f), 'utf8').trimEnd();
    text += `\n\n--- BEGIN ${f} ---\n${body}\n--- END ${f} ---`;
  }
  return text;
}
