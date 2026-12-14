import { describe, expect, it } from 'vitest';
import { comparisonTable, markdownTable, median, summarise, type AttemptResult, type RunFile, type TaskResult } from '../lib/report.ts';

const attempt = (over: Partial<AttemptResult>): AttemptResult => ({
  attempt: 1,
  status: 'completed',
  runId: 'r',
  passed: true,
  reason: '',
  latencyMs: 1000,
  serverLatencyMs: null,
  approvalsDenied: 0,
  output: '',
  error: null,
  usage: null,
  ...over,
});

describe('median', () => {
  it('handles empty, odd and even lists', () => {
    expect(median([])).toBeNull();
    expect(median([3, 1, 2])).toBe(2);
    expect(median([4, 1, 3, 2])).toBe(3); // (2 + 3) / 2 rounded
  });
});

describe('summarise', () => {
  const tasks: TaskResult[] = [
    { id: 'a', category: 'triage', check: 'regex', attempts: [attempt({ latencyMs: 100 }), attempt({ passed: false, latencyMs: 300 }), attempt({ status: 'timeout', passed: false, latencyMs: 9000 })] },
    { id: 'b', category: 'summarise', check: 'manual', attempts: [attempt({ passed: null, latencyMs: 500, approvalsDenied: 1 })] },
  ];
  const s = summarise(tasks);

  it('counts errors and timeouts as failures, but not in the latency median', () => {
    expect(s.triage).toEqual({
      tasks: 1,
      attempts: 3,
      scored: 3,
      passed: 1,
      passRate: 1 / 3,
      manual: 0,
      errors: 1,
      medianLatencyMs: 200,
      approvalsDenied: 0,
    });
  });

  it('leaves manual attempts out of the pass rate', () => {
    expect(s.summarise.passRate).toBeNull();
    expect(s.summarise.manual).toBe(1);
    expect(s.all.scored).toBe(3);
    expect(s.all.approvalsDenied).toBe(1);
    expect(s.search.tasks).toBe(0);
  });

  it('renders the Markdown table and the comparison', () => {
    const run: RunFile = {
      schema: 1,
      date: '2026-12-14',
      startedAt: '',
      finishedAt: '',
      provider: 'local',
      model: 'eval-local',
      hermes: { url: 'http://h', profile: 'eval' },
      repeats: 3,
      pagesUrl: 'http://p',
      summary: s,
      tasks,
    };
    const md = markdownTable(run);
    expect(md).toContain('| triage | 1 | 33% | 1 / 3 | 0 | 1 | 0.2 s |');
    expect(md).toContain('| summarise | 1 | – | 0 / 0 | 1 | 0 | 0.5 s |');
    expect(md).toContain('1 approval request(s) were denied');
    const cmp = comparisonTable([run, { ...run, provider: 'fallback' }]);
    expect(cmp.split('\n')[0]).toBe('| Category | local pass | local median | fallback pass | fallback median |');

    const localOnly = comparisonTable([run], ['fallback']).split('\n');
    expect(localOnly[0]).toBe('| Category | local pass | local median | fallback |');
    expect(localOnly[1]).toBe('|---|---:|---:|---|');
    expect(localOnly[2]).toBe('| triage | 33% | 0.2 s | not configured |');
    expect(localOnly.join('\n')).toContain('fallback: not configured (set EVAL_FALLBACK_BASE_URL and EVAL_FALLBACK_MODEL');
  });
});
