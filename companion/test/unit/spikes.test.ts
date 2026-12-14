// Unit tests of the S1 and S8 spike scripts (companion/spikes/) against a stub
// Hermes (support/stub-hermes.ts) driving the real fake model. The stub has a
// "fixed" and a "buggy" (pre-#98728, no S8 extras) mode, so each check is shown
// to tell the two apart. The real answers come from CI (deploy/test/run-spikes.sh).
import { existsSync, mkdtempSync, readFileSync } from 'node:fs';
import type { AddressInfo } from 'node:net';
import type { Server } from 'node:http';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
import { fileURLToPath } from 'node:url';
import { afterAll, beforeAll, describe, expect, it } from 'vitest';
import { createFakeModel } from '../contract/fake-model/fake-model.ts';
import { createStubHermes, type StubMode } from './support/stub-hermes.ts';
import { yamlNumber, type Finding, type SpikeEnv } from '../../spikes/lib/hermes.ts';
import { parseSseChunk } from '../../spikes/lib/sse.ts';
import { fillTemplate, runS1, sessionCandidates } from '../../spikes/s1/spike.ts';
import { runS8 } from '../../spikes/s8/spike.ts';

const KEY = 'stub-key';
const CONFIG = `approvals:
  mode: manual
  timeout: 1 # seconds
  deny:
    - 'mkfs*'
agent:
  clarify_timeout: 1
gateway:
  multiplex_profiles: true
  api_server:
    max_concurrent_runs: 3
`;
const S1_OPTS = { requestWaitMs: 8000, slackMs: 8000, quiet: true };
const S8_DELAYS = { slowShortMs: 1500, settleMs: 1000 };

const listen = (server: Server): Promise<string> =>
  new Promise((resolve) => {
    server.listen(0, '127.0.0.1', () => {
      resolve(`http://127.0.0.1:${String((server.address() as AddressInfo).port)}`);
    });
  });
const close = (server: Server): Promise<void> =>
  new Promise((resolve) => {
    server.closeAllConnections();
    server.close(() => {
      resolve();
    });
  });

const byId = (findings: Finding[]) => Object.fromEntries(findings.map((f) => [f.id, f.answer]));

describe('spike helpers', () => {
  it('parses both SSE framings Hermes uses, and skips keepalives', () => {
    const text =
      ': keepalive\n\n' +
      'data: {"event": "run.completed", "run_id": "r1"}\n\n' +
      'id: 7\nevent: approval.request\r\ndata: {"prompt_id": "p"}\n\n' +
      'event: done\ndata: {}\n\npartial';
    const { events, rest } = parseSseChunk(text, 0, 5);
    expect(events.map((e) => [e.name, e.id])).toEqual([
      ['run.completed', null],
      ['approval.request', '7'],
      ['done', null],
    ]);
    expect(events[1]?.data).toEqual({ prompt_id: 'p' });
    expect(rest).toBe('partial');
  });

  it('reads nested numbers from the Hermes config', () => {
    expect(yamlNumber(CONFIG, ['approvals', 'timeout'])).toBe(1);
    expect(yamlNumber(CONFIG, ['gateway', 'api_server', 'max_concurrent_runs'])).toBe(3);
    expect(yamlNumber(CONFIG, ['agent', 'clarify_timeout'])).toBe(1);
    expect(yamlNumber(CONFIG, ['timeout'])).toBeNull();
    const repo = readFileSync(fileURLToPath(new URL('../../../deploy/hermes/config.yaml', import.meta.url)), 'utf8');
    expect(yamlNumber(repo, ['approvals', 'timeout'])).toBe(900);
    expect(yamlNumber(repo, ['gateway', 'api_server', 'max_concurrent_runs'])).toBe(4);
  });

  it('fills answer-route templates and lists session candidates', () => {
    expect(fillTemplate('/api/sessions/{session_id}/approval/{prompt_id}', { sid: 's', promptId: 'p' })).toBe('api/sessions/s/approval/p');
    expect(fillTemplate('v1/runs/{run_id}/clarify', { rid: 'r' })).toBe('v1/runs/r/clarify');
    const caps = { endpoints: { a: { method: 'POST', path: '/api/sessions/{session_id}/approve' }, b: { method: 'POST', path: '/v1/runs/{run_id}/approval' } } };
    expect(sessionCandidates(caps, 'approval')[0]).toBe('api/sessions/{session_id}/approve');
    expect(sessionCandidates(null, 'clarify')).toContain('api/sessions/{session_id}/clarify');
  });
});

describe.each(['fixed', 'buggy'] as StubMode[])('spikes against a %s stub Hermes', (mode) => {
  const fake = createFakeModel({
    scenariosDir: fileURLToPath(new URL('../contract/fake-model/scenarios/', import.meta.url)),
    maxDelayMs: 1500,
  });
  let stub: ReturnType<typeof createStubHermes>;
  let env: SpikeEnv;

  beforeAll(async () => {
    const fakeModelUrl = await listen(fake.server);
    stub = createStubHermes({ mode, key: KEY, fakeModelUrl, approvalTimeoutMs: 1000, clarifyTimeoutMs: 1000, maxConcurrentRuns: 3 });
    const hermesUrl = await listen(stub.server);
    const outDir = process.env.SPIKE_TEST_OUT ? mkdtempSync(join(process.env.SPIKE_TEST_OUT, `${mode}-`)) : mkdtempSync(join(tmpdir(), `spikes-${mode}-`));
    env = { hermesUrl, apiKey: KEY, fakeModelUrl, configText: CONFIG, outDir, imageRef: `stub:${mode}` };
  });
  afterAll(async () => {
    await close(stub.server);
    await close(fake.server);
  });

  it('S1 fixed mode passes only when approvals surface, resume and time out', async () => {
    const r = await runS1(env, { mode: 'fixed', ...S1_OPTS });
    const a = byId(r.recorder.findings);
    if (mode === 'fixed') {
      expect(r.pass).toBe(true);
      expect(a).toMatchObject({ a1: 'yes', a2: 'yes', a3: 'yes', a4: 'yes', a5: 'yes', b1: 'yes', b2: 'yes', b3: 'yes', b4: 'yes', b9: 'yes' });
      expect(r.tested).toEqual({ chatApprovals: 'run' });
      expect(r.recorder.facts.runApprovalRequest).toMatchObject({ name: 'approval.request', ids: { execution_generation: 1 } });
    } else {
      expect(r.pass).toBe(false);
      expect(a).toMatchObject({ a1: 'no', b1: 'no', b2: 'no', b9: 'no' });
      expect(r.tested).toEqual({ chatApprovals: 'none' });
    }
    const dir = join(env.outDir, 's1');
    expect(existsSync(join(dir, 'results.md'))).toBe(true);
    const sse = readFileSync(join(dir, 'fixtures', 'chat-stream-approval.sse'), 'utf8');
    expect(sse).toContain('event: run.started');
    const results = JSON.parse(readFileSync(join(dir, 'results.json'), 'utf8')) as { eventNames: Record<string, string[]> };
    expect(results.eventNames['v1/runs events']).toContain('run.completed');
  }, 90_000);

  it('S1 bug mode passes only on the pre-#98728 behaviour', async () => {
    const r = await runS1({ ...env, outDir: join(env.outDir, 'prefix') }, { mode: 'bug', ...S1_OPTS });
    expect(r.pass).toBe(mode === 'buggy');
    expect(byId(r.recorder.findings)['a-bug']).toBe(mode === 'buggy' ? 'yes' : 'no');
  }, 60_000);

  it('S8 answers every question, across a gateway restart', async () => {
    const before = await runS8(env, { phase: 'before', quiet: true, delays: S8_DELAYS });
    expect(before.needsRestart).toBe(true);
    expect(existsSync(join(env.outDir, 's8', 'needs-restart'))).toBe(true);
    stub.restart();
    const after = await runS8(env, { phase: 'after', quiet: true, delays: S8_DELAYS });
    const a = byId(after.recorder.findings);
    expect(Object.keys(a).sort()).toEqual(['q1', 'q2', 'q3', 'q4', 'q5', 'q6', 'q7', 'q8', 'q9']);
    expect(after.pass).toBe(true);
    expect(a).toMatchObject({ q1: 'yes', q6: 'yes', q7: 'yes', q9: 'yes' });
    if (mode === 'fixed') {
      expect(a).toMatchObject({ q2: 'yes', q3: 'yes', q4: 'yes', q5: 'yes', q8: 'yes' });
      expect(after.runsHonourSessionId).toBe(true);
    } else {
      expect(a).toMatchObject({ q2: 'no', q3: 'no', q4: 'no', q5: 'no', q8: 'no' });
      expect(after.recorder.facts.runsHonourBodySessionId).toBe(true);
      expect(after.runsHonourSessionId).toBe(false);
    }
    const md = readFileSync(join(env.outDir, 's8', 'results.md'), 'utf8');
    expect(md).toContain('| q9 |');
  }, 120_000);
});
