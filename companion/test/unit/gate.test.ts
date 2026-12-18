import { afterEach, describe, expect, it, vi } from 'vitest';
import { HermesGate, probeHermesVersion, type HermesGateOptions } from '../../src/hermes/gate.ts';
import { HttpProblem } from '../../src/http/errors.ts';
import type { TestedHermes } from '../../src/hermes/tested.ts';
import { createStubHermes, type StubHermes } from '../support/stub-hermes.ts';

const tested: TestedHermes = { provisional: true, min: '1.0.0', max: '1.2.0', chatApprovals: 'run', runsHonourSessionId: false };

describe('probeHermesVersion (stub Hermes)', () => {
  let stub: StubHermes;
  afterEach(async () => { await stub.close(); });

  it('reads the version from /health without a key', async () => {
    stub = await createStubHermes({ version: '1.1.0' });
    await stub.listen();
    expect(await probeHermesVersion(stub.url, null)).toEqual({ reachable: true, version: '1.1.0', from: '/health' });
    expect(stub.seen).toEqual(['GET /health']);
  });

  it('falls back to /v1/capabilities with the default key', async () => {
    stub = await createStubHermes({ version: 'v1.2.0', versionOn: 'capabilities' });
    await stub.listen();
    expect(await probeHermesVersion(stub.url, 'key-default')).toMatchObject({ reachable: true, version: 'v1.2.0', from: '/v1/capabilities' });
    expect(stub.seen).toEqual(['GET /health', 'GET /v1/capabilities auth']);
  });

  it('is reachable without a version when no route reports one', async () => {
    stub = await createStubHermes({ version: null });
    await stub.listen();
    const p = await probeHermesVersion(stub.url, 'wrong');
    expect(p).toMatchObject({ reachable: true, version: null });
    expect(p.error).toMatch(/\/health: no version field; \/v1\/capabilities: HTTP 401/);
  });

  it('is unreachable when nothing listens', async () => {
    stub = await createStubHermes();
    const p = await probeHermesVersion(stub.url, null, { timeoutMs: 1000 });
    expect(p).toMatchObject({ reachable: false, version: null });
    expect(p.error).toMatch(/ECONNREFUSED|connect/);
  });
});

describe('HermesGate', () => {
  let stub: StubHermes;
  let gate: HermesGate | undefined;
  afterEach(async () => {
    gate?.stop();
    await stub.close();
    vi.useRealTimers();
  });

  function makeGate(over: Partial<HermesGateOptions> = {}): { gate: HermesGate } {
    const g = new HermesGate({
      hermesUrl: stub.url,
      tested,
      allowUntested: false,
      defaultKey: () => 'key-default',
      retryMs: 20,
      probeMs: 20,
      timeoutMs: 500,
      ...over,
    });
    gate = g;
    return { gate: g };
  }

  it('starts with Hermes down, answers 503 hermes_unavailable, then passes once Hermes is up', async () => {
    stub = await createStubHermes({ version: '1.1.0' });
    const { gate: g } = makeGate();
    g.start();
    await new Promise((r) => setTimeout(r, 60));
    expect(g.status()).toMatchObject({ reachable: false, checked: false, version: null });
    let thrown: unknown;
    try { g.assertReady(); } catch (err) { thrown = err; }
    expect(thrown).toBeInstanceOf(HttpProblem);
    expect(thrown).toMatchObject({ status: 503, code: 'hermes_unavailable', retryAfter: 10 });

    await stub.listen();
    await vi.waitFor(() => { expect(g.status().checked).toBe(true); }, { timeout: 2000 });
    expect(g.status()).toMatchObject({ reachable: true, checked: true, version: '1.1.0', inRange: true });
    expect(() => { g.assertReady(); }).not.toThrow();

    // Afterwards only reachability is tracked; the check stays passed.
    await stub.close();
    await vi.waitFor(() => { expect(g.status().reachable).toBe(false); }, { timeout: 2000 });
    expect(g.status().checked).toBe(true);
  });

  it('retries every 10 s by default', async () => {
    stub = await createStubHermes();
    const timeouts = vi.spyOn(globalThis, 'setTimeout');
    const { gate: g } = makeGate({ retryMs: undefined, probeMs: undefined });
    g.start();
    await vi.waitFor(() => { expect(timeouts.mock.calls.some(([, ms]) => ms === 10_000)).toBe(true); });
    timeouts.mockClear();
    // Once passed, it only probes reachability, every 30 s.
    await stub.listen();
    await g.check();
    g.stop();
    g.start();
    await vi.waitFor(() => { expect(timeouts.mock.calls.some(([, ms]) => ms === 30_000)).toBe(true); });
    timeouts.mockRestore();
  });

  it('runs against a Hermes newer than tested.json, marked untested', async () => {
    stub = await createStubHermes({ version: '1.3.0' });
    await stub.listen();
    const { gate: g } = makeGate();
    await g.check();
    expect(g.status()).toMatchObject({ checked: true, version: '1.3.0', inRange: false, standing: 'newer', unsupported: false });
    expect(() => { g.assertReady(); }).not.toThrow();
  });

  it('refuses a Hermes older than supportedMin with 503 hermes_unsupported, without stopping', async () => {
    stub = await createStubHermes({ version: '0.9.0' });
    await stub.listen();
    const { gate: g } = makeGate();
    await g.check();
    expect(g.status()).toMatchObject({ checked: false, version: '0.9.0', standing: 'older', unsupported: true });
    expect(() => { g.assertReady(); }).toThrow(expect.objectContaining({ status: 503, code: 'hermes_unsupported' }) as Error);
  });

  it('between supportedMin and min it runs as untested', async () => {
    stub = await createStubHermes({ version: '1.0.1' });
    await stub.listen();
    const { gate: g } = makeGate({ tested: { ...tested, min: '1.0.2', supportedMin: '1.0.0' } });
    await g.check();
    expect(g.status()).toMatchObject({ checked: true, standing: 'untested_older' });
  });

  it('with COMPANION_ALLOW_UNTESTED_HERMES=1, an older Hermes runs too', async () => {
    stub = await createStubHermes({ version: '0.9.0' });
    await stub.listen();
    const { gate: g } = makeGate({ allowUntested: true });
    await g.check();
    expect(g.status()).toMatchObject({ checked: true, version: '0.9.0', inRange: false, standing: 'older' });
  });

  it('picks up an upgrade of a Hermes that was too old', async () => {
    stub = await createStubHermes({ version: '0.9.0' });
    await stub.listen();
    const { gate: g } = makeGate();
    await g.check();
    expect(g.status().unsupported).toBe(true);
    stub.state.version = '1.1.0';
    await g.check();
    expect(g.status()).toMatchObject({ checked: true, unsupported: false, version: '1.1.0', standing: 'tested' });
  });

  it('keeps retrying when Hermes reports no version (unless untested is allowed)', async () => {
    stub = await createStubHermes({ version: null });
    await stub.listen();
    const strict = makeGate();
    await strict.gate.check();
    expect(strict.gate.status()).toMatchObject({ reachable: true, checked: false });
    strict.gate.stop();
    const lax = makeGate({ allowUntested: true });
    await lax.gate.check();
    expect(lax.gate.status()).toMatchObject({ checked: true, version: 'unknown', inRange: false });
  });
});
