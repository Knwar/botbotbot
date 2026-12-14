import { readdirSync, readFileSync } from 'node:fs';
import { join } from 'node:path';
import { parse } from 'yaml';
import { describe, expect, it } from 'vitest';
import { loadTasks, parseTask, renderPrompt, TaskError, type Task } from '../lib/tasks.ts';

const ROOT = join(import.meta.dirname, '..');
const FIXTURES = join(ROOT, 'fixtures');
const tasks: Task[] = loadTasks(join(ROOT, 'tasks'), FIXTURES);

describe('the task set', () => {
  it('has 40 tasks: 12 triage, 10 scheduling, 10 search, 8 summarise', () => {
    const count = (c: string): number => tasks.filter((t) => t.category === c).length;
    expect(tasks).toHaveLength(40);
    expect({ triage: count('triage'), scheduling: count('scheduling'), search: count('search'), summarise: count('summarise') }).toEqual({
      triage: 12,
      scheduling: 10,
      search: 10,
      summarise: 8,
    });
  });

  it('uses only the spec format keys {id, category, prompt, fixtures, check: {type, expected}}', () => {
    for (const file of readdirSync(join(ROOT, 'tasks')).filter((f) => f.endsWith('.yaml'))) {
      const docs = parse(readFileSync(join(ROOT, 'tasks', file), 'utf8')) as Record<string, unknown>[];
      for (const d of docs) {
        expect(Object.keys(d).sort()).toEqual(['category', 'check', 'fixtures', 'id', 'prompt']);
        const extra = Object.keys(d['check'] as object).filter((k) => !['type', 'expected', 'flags'].includes(k));
        expect(extra).toEqual([]);
      }
    }
  });

  it('gives triage tasks three of each label', () => {
    const labels = tasks
      .filter((t) => t.category === 'triage')
      .map((t) => (t.check.type === 'regex' ? /\)\?(\w+)/.exec(t.check.expected)?.[1] : null));
    for (const l of ['urgent', 'action', 'fyi', 'spam']) expect(labels.filter((x) => x === l)).toHaveLength(3);
  });

  it('points search tasks at the served pages and inlines other fixtures', () => {
    for (const t of tasks) {
      const text = renderPrompt(t, FIXTURES, 'http://pages:8099/');
      if (t.category === 'search') {
        expect(text).toContain('http://pages:8099/index.html');
        expect(text).not.toContain('{{PAGES_URL}}');
        expect(text).not.toContain('--- BEGIN');
        expect(t.fixtures.every((f) => f.startsWith('pages/'))).toBe(true);
      } else {
        for (const f of t.fixtures) expect(text).toContain(`--- BEGIN ${f} ---`);
      }
    }
  });
});

describe('parseTask', () => {
  const ok = { id: 'x-1', category: 'triage', prompt: 'p', fixtures: [], check: { type: 'contains', expected: 'a' } };

  it('accepts a valid task and normalises a single contains string to a list', () => {
    expect(parseTask('f', ok).check).toEqual({ type: 'contains', expected: ['a'] });
  });

  it.each([
    [{ ...ok, id: 'Bad Id' }, /id must be/],
    [{ ...ok, category: 'chat' }, /category/],
    [{ ...ok, prompt: '' }, /prompt/],
    [{ ...ok, fixtures: ['../secret'] }, /inside fixtures/],
    [{ ...ok, check: { type: 'regex', expected: '(' } }, /invalid regex/],
    [{ ...ok, check: { type: 'json_match', expected: 'x' } }, /mapping/],
    [{ ...ok, check: { type: 'fuzzy', expected: 'x' } }, /unknown check type/],
    [{ ...ok, check: { type: 'manual', expected: '' } }, /rubric/],
  ])('rejects %j', (raw, msg) => {
    expect(() => parseTask('f', raw)).toThrow(TaskError);
    expect(() => parseTask('f', raw)).toThrow(msg);
  });
});
