import { afterEach, describe, expect, it } from 'vitest';
import { HermesClient } from '../lib/hermes.ts';
import { startStub, type Stub, type StubOptions } from './stub-hermes.ts';

let stub: Stub | undefined;
afterEach(async () => {
  await stub?.close();
  stub = undefined;
});

async function setup(reply: StubOptions['reply'], extra: Partial<StubOptions> = {}, timeoutMs = 5000) {
  stub = await startStub({ apiKey: 'k', profile: 'eval', reply, ...extra });
  const client = new HermesClient({ url: stub.url, profile: 'eval', apiKey: 'k', pollMs: 5, timeoutMs });
  return { stub, client };
}

describe('HermesClient', () => {
  it('posts input and model to the profile path, polls to completion and returns the output', async () => {
    const { stub, client } = await setup(() => ({ output: 'urgent', polls: 2 }));
    const r = await client.run('label this', 'eval-local', 'sess-1');
    expect(r).toMatchObject({ status: 'completed', output: 'urgent', error: null, approvalsDenied: 0, usage: { total_tokens: 15 } });
    expect(r.runId).toBe('run_1');
    expect(r.serverLatencyMs).toBeGreaterThanOrEqual(0);
    const post = stub.requests.find((q) => q.method === 'POST');
    expect(post).toEqual({ method: 'POST', path: '/p/eval/v1/runs', body: { input: 'label this', model: 'eval-local', session_id: 'sess-1' } });
    expect(stub.requests.filter((q) => q.method === 'GET').length).toBeGreaterThanOrEqual(3);
  });

  it('retries run creation on 429 with Retry-After', async () => {
    const { stub, client } = await setup(() => ({ output: 'ok' }), { busyFirst: 2 });
    const r = await client.run('x', 'm');
    expect(r.status).toBe('completed');
    expect(stub.requests.filter((q) => q.path === '/p/eval/v1/runs')).toHaveLength(3);
  });

  it('denies an approval request and counts it', async () => {
    const { stub, client } = await setup(() => ({ output: 'done', approval: true }));
    const r = await client.run('x', 'm');
    expect(r).toMatchObject({ status: 'completed', approvalsDenied: 1 });
    expect(stub.requests.find((q) => q.path.endsWith('/approval'))?.body).toEqual({ choice: 'deny', all: true });
  });

  it('reports a failed run with its error', async () => {
    const { client } = await setup(() => ({ fail: 'model unreachable' }));
    expect(await client.run('x', 'm')).toMatchObject({ status: 'failed', error: 'model unreachable', output: '' });
  });

  it('stops a run that exceeds the timeout', async () => {
    const { stub, client } = await setup(() => ({ hang: true }), {}, 60);
    const r = await client.run('x', 'm');
    expect(r.status).toBe('timeout');
    expect(stub.requests.some((q) => q.path === '/p/eval/v1/runs/run_1/stop')).toBe(true);
  });

  it('returns an error for a rejected request instead of throwing', async () => {
    const { client } = await setup(() => ({ output: '' }));
    const r = await client.run('', 'm');
    expect(r.status).toBe('error');
    expect(r.error).toMatch(/400.*Missing 'input'/);
  });

  it('health() explains a wrong key or a missing profile', async () => {
    stub = await startStub({ apiKey: 'k', profile: 'eval', reply: () => ({}) });
    await expect(new HermesClient({ url: stub.url, profile: 'eval', apiKey: 'nope' }).health()).rejects.toThrow(/401/);
    await expect(new HermesClient({ url: stub.url, profile: 'other', apiKey: 'k' }).health()).rejects.toThrow(/eval profile exist/);
    await expect(new HermesClient({ url: stub.url, profile: 'eval', apiKey: 'k' }).health()).resolves.toBeUndefined();
  });
});
