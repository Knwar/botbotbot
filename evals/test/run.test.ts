// End to end against the stub: run.ts main() writes results/<date>-<provider>.{json,md} per provider.
import { existsSync, mkdtempSync, readFileSync, rmSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
import { afterAll, beforeAll, describe, expect, it } from 'vitest';
import type { RunFile } from '../lib/report.ts';
import { isoDate } from '../lib/runner.ts';
import { main, parseProviders } from '../run.ts';
import { oracleReply, startStub, type Stub } from './stub-hermes.ts';

const PAGES_PORT = 18099;
const pagesUrl = `http://127.0.0.1:${String(PAGES_PORT)}`;
let stub: Stub;
let dir: string;
const logs: string[] = [];

beforeAll(async () => {
  stub = await startStub({
    apiKey: 'secret',
    profile: 'eval',
    reply: oracleReply({ pagesUrl, wrongModels: ['eval-local'], fetchPages: true }),
  });
  dir = mkdtempSync(join(tmpdir(), 'evals-'));
});
afterAll(async () => {
  await stub.close();
  rmSync(dir, { recursive: true, force: true });
});

describe('run.ts', () => {
  it('runs every task 3 times per provider and writes JSON + Markdown', async () => {
    const code = await main(
      ['--hermes-url', stub.url, '--provider', 'local=eval-local,fallback=eval-fallback', '--pages-port', String(PAGES_PORT), '--poll-ms', '2', '--results', dir],
      { HERMES_API_KEY: 'secret' },
      (s) => logs.push(s),
    );
    expect(code).toBe(0);
    const date = isoDate(new Date());

    const local = JSON.parse(readFileSync(join(dir, `${date}-local.json`), 'utf8')) as RunFile;
    const fallback = JSON.parse(readFileSync(join(dir, `${date}-fallback.json`), 'utf8')) as RunFile;
    expect(local.tasks).toHaveLength(40);
    expect(local.tasks.every((t) => t.attempts.length === 3)).toBe(true);
    expect(stub.requests.filter((q) => q.method === 'POST' && q.path === '/p/eval/v1/runs')).toHaveLength(240);

    // The oracle answers everything for the fallback; manual summarise-08 is left out of the rate.
    expect(fallback.summary.all.passRate).toBe(1);
    expect(fallback.summary.summarise).toMatchObject({ tasks: 8, scored: 21, manual: 3 });
    expect(local.summary.all.passRate).toBeLessThan(1);
    for (const c of ['triage', 'scheduling', 'search', 'summarise', 'all'] as const) {
      expect(local.summary[c].medianLatencyMs).toBeGreaterThanOrEqual(0);
    }

    const md = readFileSync(join(dir, `${date}-local.md`), 'utf8');
    expect(md).toContain('| Category | Tasks | Pass rate | Passed / scored | Manual | Errors | Median latency |');
    expect(md).toMatch(/\| triage \| 12 \| \d+% \|/);
    expect(existsSync(join(dir, `${date}-summary.md`))).toBe(true);

    // Search tasks reached the local static server.
    expect(logs.join('\n')).not.toContain('never fetched a page');
    // The API key never lands in the results.
    expect(readFileSync(join(dir, `${date}-local.json`), 'utf8')).not.toContain('secret');
  }, 60_000);

  it('stops early with a clear message when the key is missing or Hermes is unusable', async () => {
    const out: string[] = [];
    expect(await main(['--hermes-url', stub.url, '--results', dir], {}, (s) => out.push(s))).toBe(2);
    expect(out.join()).toMatch(/HERMES_API_KEY is not set/);
    expect(await main(['--hermes-url', stub.url, '--results', dir], { HERMES_API_KEY: 'wrong' }, (s) => out.push(s))).toBe(2);
    expect(out.join()).toMatch(/401/);
  });

  it('parses providers', () => {
    expect(parseProviders(['local=eval-local, fallback=eval-fallback'])).toEqual([
      { name: 'local', model: 'eval-local' },
      { name: 'fallback', model: 'eval-fallback' },
    ]);
    expect(() => parseProviders(['local'])).toThrow(/NAME=ALIAS/);
    expect(() => parseProviders(['../x=y'])).toThrow(/NAME=ALIAS/);
  });
});
