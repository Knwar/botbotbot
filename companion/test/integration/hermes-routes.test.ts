import { mkdirSync, mkdtempSync, rmSync, writeFileSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
import { Ajv2020 } from 'ajv/dist/2020.js';
import type { FastifyInstance } from 'fastify';
import { afterAll, beforeAll, describe, expect, it, vi } from 'vitest';
import { buildApp, makeHermesDeps, type HermesDeps } from '../../src/app.ts';
import { loadConfig } from '../../src/config.ts';
import { openDb, type Db } from '../../src/db/db.ts';
import { loadContract } from '../../src/http/contract.ts';
import { COMPANION_VERSION } from '../../src/version.ts';
import { pairedDevice } from '../support/devices.ts';
import { createStubHermes, type StubHermes } from '../support/stub-hermes.ts';

const schemas = (loadContract().components as { schemas: Record<string, object> }).schemas;
const ajv = new Ajv2020({ strict: false });
for (const [name, s] of Object.entries(schemas)) ajv.addSchema(s, `#/components/schemas/${name}`);
const valid = (name: string, v: unknown): boolean => {
  const fn = ajv.compile(schemas[name] ?? {});
  return fn(v);
};

describe('/health, /capabilities and /bots against a stub Hermes', () => {
  let dir: string;
  let db: Db;
  let app: FastifyInstance;
  let stub: StubHermes;
  let hermes: HermesDeps;
  let auth: { authorization: string };

  beforeAll(async () => {
    dir = mkdtempSync(join(tmpdir(), 'hermes-mount-'));
    mkdirSync(join(dir, 'profiles', 'research'), { recursive: true });
    mkdirSync(join(dir, 'profiles', 'old-helper'), { recursive: true });
    writeFileSync(join(dir, '.env'), 'API_SERVER_KEY=key-default\n');
    writeFileSync(join(dir, 'profiles', 'research', '.env'), 'API_SERVER_KEY=key-research\n');
    writeFileSync(join(dir, 'profiles', 'old-helper', '.env'), 'API_SERVER_KEY=key-old\n');
    writeFileSync(join(dir, 'config.yaml'), 'approvals:\n  timeout: 900\n');

    // Hermes is down at boot: the stub has a port but does not listen yet.
    stub = await createStubHermes({ version: '1.0.3', keys: { '': 'key-default', '/p/research': 'key-research' } });
    const config = loadConfig({ HERMES_URL: stub.url, HERMES_DATA_DIR: dir, NTFY_PUBLIC_URL: 'https://bbb.tail.ts.net:8443', MIN_APP_VERSION: '0.1.0' });
    hermes = makeHermesDeps(config);
    db = openDb(':memory:');
    db.prepare("INSERT INTO bots (id, display_name, color, avatar, hidden) VALUES ('research', 'Researcher', '#123456', 'https://x/a.png', 0), ('old-helper', NULL, NULL, NULL, 1), ('gone', 'Gone', NULL, NULL, 0)").run();
    app = await buildApp({ config, db, hermes });
    await app.ready();
    auth = pairedDevice(db);
  });
  afterAll(async () => {
    hermes.gate.stop();
    await app.close();
    await stub.close();
    db.close();
    rmSync(dir, { recursive: true, force: true });
  });

  it('starts with Hermes down: /health degraded, /capabilities 503 hermes_unavailable, /healthz still ok', async () => {
    await hermes.gate.check();
    const health = await app.inject({ method: 'GET', url: '/health' });
    expect(health.statusCode).toBe(200);
    expect(health.json()).toEqual({ status: 'degraded', companionVersion: COMPANION_VERSION, hermesReachable: false, hermesVersionChecked: false });
    expect(valid('ServiceStatus', health.json())).toBe(true);

    const caps = await app.inject({ method: 'GET', url: '/capabilities', headers: auth });
    expect(caps.statusCode).toBe(503);
    expect(caps.headers['retry-after']).toBe('10');
    expect(caps.headers['content-type']).toBe('application/problem+json; charset=utf-8');
    expect(caps.json()).toMatchObject({ code: 'hermes_unavailable', retryAfter: 10 });

    expect((await app.inject({ method: 'GET', url: '/healthz' })).statusCode).toBe(200);
  });

  it('refuses /capabilities and /bots without a device token', async () => {
    for (const url of ['/capabilities', '/bots']) {
      expect((await app.inject({ method: 'GET', url })).statusCode).toBe(401);
    }
  });

  it('serves /bots while Hermes is down: profiles merged with the bots table', async () => {
    const res = await app.inject({ method: 'GET', url: '/bots', headers: auth });
    expect(res.statusCode).toBe(200);
    expect(res.json()).toEqual([
      { id: 'default', displayName: 'Hermes', color: '#E6D04A', avatar: null, profile: 'default', role: null, hidden: false, appearance: { avatar: { kind: 'generated', seed: 'default' }, background: { kind: 'none' }, chats: [] } },
      { id: 'research', displayName: 'Researcher', color: '#123456', avatar: 'https://x/a.png', profile: 'research', role: null, hidden: false, appearance: { avatar: { kind: 'generated', seed: 'research' }, background: { kind: 'none' }, chats: [] } },
    ]);
  });

  it('once the version check passes: /health ok and /capabilities with chatTransport', async () => {
    hermes.gate.start();
    await stub.listen();
    await vi.waitFor(async () => { expect((await hermes.gate.check()).checked).toBe(true); }, { timeout: 3000 });

    const health = await app.inject({ method: 'GET', url: '/health' });
    expect(health.json()).toMatchObject({ status: 'ok', hermesReachable: true, hermesVersionChecked: true });

    const caps = await app.inject({ method: 'GET', url: '/capabilities', headers: auth });
    expect(caps.statusCode).toBe(200);
    expect(caps.headers['cache-control']).toBe('no-store');
    const body: unknown = caps.json();
    expect(valid('Capabilities', body)).toBe(true);
    expect(body).toEqual({
      apiVersion: 1,
      companionVersion: COMPANION_VERSION,
      minAppVersion: '0.1.0',
      hermes: { version: '1.0.3', testedRange: { min: '1.0.3', max: '1.0.3', provisional: true }, inRange: true, standing: 'tested' },
      features: { runs: true, approvals: true, clarify: true, chatTransport: 'chat_stream', push: ['unifiedpush'], ntfyUrl: 'https://bbb.tail.ts.net:8443', hermes: [] },
    });
  });

  it('reports degraded when a profile key cannot be read', async () => {
    writeFileSync(join(dir, 'profiles', 'research', '.env'), 'NOTHING=1\n');
    hermes.profiles.reload('test');
    expect((await app.inject({ method: 'GET', url: '/health' })).json()).toMatchObject({ status: 'degraded', hermesReachable: true, hermesVersionChecked: true });
    writeFileSync(join(dir, 'profiles', 'research', '.env'), 'API_SERVER_KEY=key-research\n');
    hermes.profiles.reload('test');
    expect((await app.inject({ method: 'GET', url: '/health' })).json()).toMatchObject({ status: 'ok' });
  });
});
