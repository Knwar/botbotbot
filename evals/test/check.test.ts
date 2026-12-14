import { describe, expect, it } from 'vitest';
import { extractJson, score } from '../lib/check.ts';
import type { Check } from '../lib/tasks.ts';

describe('extractJson', () => {
  it('reads a fenced block, plain JSON, or JSON inside prose', () => {
    expect(extractJson('```json\n{"a":1}\n```')).toEqual({ a: 1 });
    expect(extractJson(' {"a":1} ')).toEqual({ a: 1 });
    expect(extractJson('Sure! Here it is: {"a": 1}. Anything else?')).toEqual({ a: 1 });
    expect(extractJson('no json here')).toBeUndefined();
  });
});

describe('score', () => {
  const sched = { type: 'json_match', expected: { date: '2026-12-15', time: '15:00', timezone: 'Europe/London' } } as const;

  it('json_match: passes on a superset, case-insensitively for strings', () => {
    expect(score(sched, '{"date":"2026-12-15","time":"15:00","timezone":"europe/london","note":"x"}').passed).toBe(true);
  });

  it('json_match: fails with the path of the first mismatch', () => {
    const v = score(sched, '{"date":"2026-12-15","time":"3pm","timezone":"Europe/London"}');
    expect(v).toEqual({ passed: false, reason: '$.time: expected "15:00", got "3pm"' });
    expect(score(sched, '{"date":"2026-12-15"}').reason).toBe('$.time: missing');
    expect(score(sched, 'tomorrow at 3').reason).toMatch(/no JSON/);
  });

  it('json_match: a number may come back as a string', () => {
    expect(score({ type: 'json_match', expected: { n: 2 } }, '{"n":"2"}').passed).toBe(true);
  });

  it('regex: honours flags', () => {
    const c = { type: 'regex', expected: '^\\W*(label:\\s*)?urgent\\W*$', flags: 'i' } as const;
    expect(score(c, 'Urgent').passed).toBe(true);
    expect(score(c, 'Label: urgent.').passed).toBe(true);
    expect(score(c, 'urgent or action').passed).toBe(false);
  });

  it('contains: every entry, any option within a list, case-insensitive', () => {
    const c: Check = { type: 'contains', expected: ['Casa Lume', ['8:15', '08:15']] };
    expect(score(c, 'Flight 08:15, staying at casa lume').passed).toBe(true);
    const v = score(c, 'Staying at Casa Lume');
    expect(v.passed).toBe(false);
    expect(v.reason).toBe('missing: ["8:15","08:15"]');
  });

  it('manual: never scored automatically', () => {
    expect(score({ type: 'manual', expected: 'rubric' }, 'anything').passed).toBeNull();
  });
});
