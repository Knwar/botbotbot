import { mkdirSync, mkdtempSync, rmSync, symlinkSync, writeFileSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
import type { FastifyInstance } from 'fastify';
import { afterAll, beforeAll, describe, expect, it } from 'vitest';
import { buildApp, makeHermesDeps, type HermesDeps } from '../../src/app.ts';
import { loadConfig } from '../../src/config.ts';
import { SECRET_PLACEHOLDER } from '../../src/control/secrets.ts';
import { SILENT_SUFFIX } from '../../src/control/tasks.ts';
import { openDb, type Db } from '../../src/db/db.ts';
import { pairedDevice } from '../support/devices.ts';
import { createStubHermes, type StubHermes } from '../support/stub-hermes.ts';

const DASH = 'http://dash.test';
const TOKEN = 'dashboard-token-for-tests-0123456789abcdef';

interface Call {
  method: string;
  path: string;
  profile: string | null;
  body: unknown;
}

/** Hermes's dashboard API, as far as these routes use it. */
interface DashState {
  yaml: string;
  jobs: Record<string, unknown>[];
  models: Record<string, { provider: string; model: string }>;
}

function fakeDashboard(): { fetch: typeof fetch; calls: Call[]; state: DashState } {
  const calls: Call[] = [];
  const state: DashState = {
    yaml: 'model:\n  provider: custom\n  api_key: sk-abcdefghijklmnopqrstu\n',
    jobs: [],
    models: { default: { provider: 'anthropic', model: 'claude-sonnet' }, research: { provider: '', model: '' } },
  };
  const impl = (input: string | URL | Request, init?: RequestInit): Promise<Response> => Promise.resolve(answer(input, init));
  const answer = (input: string | URL | Request, init?: RequestInit): Response => {
    const url = new URL(typeof input === 'string' ? input : input instanceof URL ? input.href : input.url);
    const method = init?.method ?? 'GET';
    const body: unknown = typeof init?.body === 'string' ? JSON.parse(init.body) : undefined;
    calls.push({ method, path: url.pathname, profile: url.searchParams.get('profile'), body });
    if (url.origin !== DASH) return Response.json({ data: [] });
    if (new Headers(init?.headers).get('authorization') !== `Bearer ${TOKEN}`) return Response.json({ detail: 'no' }, { status: 401 });
    const route = `${method} ${url.pathname}`;
    if (method === 'POST' && /^\/api\/cron\/jobs\/[^/]+\/cancel$/.test(url.pathname)) {
      return Response.json({ cancelled: url.pathname.includes('b1'), job_id: 'x' });
    }
    const modelPut = /^\/api\/profiles\/([^/]+)\/model$/.exec(url.pathname);
    if (method === 'PUT' && modelPut !== null) {
      state.models[decodeURIComponent(modelPut[1] ?? '')] = body as { provider: string; model: string };
      return Response.json({ ok: true });
    }
    switch (route) {
      case 'GET /api/profiles':
        return Response.json({ profiles: Object.entries(state.models).map(([name, m]) => ({ name, ...m, description: '' })) });
      case 'GET /api/config':
        return Response.json({});
      case 'GET /api/status':
        return Response.json({ version: '1.0.3', overall: 'ok', gateway_running: true, gateway_state: 'running', active_sessions: 1, gateway_platforms: { api_server: { state: 'connected' } }, memory: { pressure: 'ok' }, disk: { pressure: 'ok' } });
      case 'GET /api/cron/jobs':
        return Response.json(state.jobs);
      case 'POST /api/cron/jobs': {
        const b = body as Record<string, unknown>;
        const job = { id: `00000000000${String(state.jobs.length + 1)}`, profile: url.searchParams.get('profile'), name: b.name, prompt: b.prompt, schedule: { kind: 'interval', minutes: 120, display: 'every 120m' }, enabled: true, state: 'scheduled', next_run_at: '2026-12-18T16:00:00+00:00', repeat: { times: null, completed: 0 } };
        state.jobs.push(job);
        return Response.json(job);
      }
      case 'GET /api/config/raw':
        return Response.json({ yaml: state.yaml, path: '/opt/data/config.yaml' });
      case 'PUT /api/config/raw':
        state.yaml = (body as { yaml_text: string }).yaml_text;
        return Response.json({ ok: true });
      case 'GET /api/config/issues':
        return Response.json({ issues: [] });
      case 'GET /api/profiles/sessions':
        if (url.searchParams.get('archived') !== 'only' || url.searchParams.get('source') !== 'api_server') return Response.json({ sessions: [] });
        return Response.json({
          sessions: [
            { id: 'arch-1', title: 'Old plan', last_active: 1765000000, archived: true, pinned: false },
            // A pinned live chat back-filled into the archived view: not archived.
            { id: 'live-1', title: 'Pinned', last_active: 1765000100, archived: false, pinned: true },
          ],
          total: 1,
        });
      default:
        return Response.json({ detail: 'Not Found' }, { status: 404 });
    }
  };
  return { fetch: impl, calls, state };
}

function makeDataDir(): string {
  const dir = mkdtempSync(join(tmpdir(), 'control-routes-'));
  mkdirSync(join(dir, 'profiles', 'research'), { recursive: true });
  writeFileSync(join(dir, '.env'), 'API_SERVER_KEY=key-default\n');
  writeFileSync(join(dir, 'profiles', 'research', '.env'), 'API_SERVER_KEY=key-research\n');
  writeFileSync(join(dir, 'config.yaml'), 'approvals:\n  timeout: 900\n');
  return dir;
}

describe('management routes against a fake Hermes dashboard', () => {
  let dir: string;
  let db: Db;
  let app: FastifyInstance;
  let stub: StubHermes;
  let hermes: HermesDeps;
  let auth: { authorization: string };
  let dash: ReturnType<typeof fakeDashboard>;

  beforeAll(async () => {
    dir = makeDataDir();
    stub = await createStubHermes({ version: '1.0.3', keys: { '': 'key-default', '/p/research': 'key-research' } });
    await stub.listen();
    const config = loadConfig({ HERMES_URL: stub.url, HERMES_DATA_DIR: dir, NTFY_PUBLIC_URL: 'https://bbb.tail.ts.net:8443', MIN_APP_VERSION: '0.1.0', HERMES_DASHBOARD_URL: DASH, HERMES_DASHBOARD_TOKEN: TOKEN, MACHINE_NAME: 'mac-mini' });
    hermes = makeHermesDeps(config);
    db = openDb(':memory:');
    dash = fakeDashboard();
    app = await buildApp({ config, db, hermes, controlFetch: dash.fetch, collectorIntervalMs: 0 });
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

  it('POST /bots/{id}/tasks/{jid}/stop cancels the live run through the dashboard', async () => {
    const res = await app.inject({ method: 'POST', url: '/bots/research/tasks/0000000000b1/stop', headers: auth });
    expect(res.statusCode).toBe(200);
    expect(res.json()).toEqual({ stopped: true });
    expect(dash.calls.at(-1)).toMatchObject({ method: 'POST', path: '/api/cron/jobs/0000000000b1/cancel', profile: 'research' });
    const idle = await app.inject({ method: 'POST', url: '/bots/default/tasks/0000000000a1/stop', headers: auth });
    expect(idle.json()).toEqual({ stopped: false });
  });

  it('GET /bots/{id}/sessions/archived lists the archived chats from the dashboard, for that profile only', async () => {
    const res = await app.inject({ method: 'GET', url: '/bots/research/sessions/archived', headers: auth });
    expect(res.statusCode).toBe(200);
    expect(res.json()).toEqual({ sessions: [{ id: 'arch-1', title: 'Old plan', lastActive: new Date(1765000000 * 1000).toISOString() }] });
    expect(dash.calls.at(-1)).toMatchObject({ method: 'GET', path: '/api/profiles/sessions', profile: 'research' });
    expect((await app.inject({ method: 'GET', url: '/bots/nobody/sessions/archived', headers: auth })).statusCode).toBe(404);
  });

  it('PATCH /bots/{id}/setup pins a model, and an empty model puts the bot back on the default', async () => {
    const pin = await app.inject({ method: 'PATCH', url: '/bots/research/setup', headers: auth, payload: { model: 'small/model', modelProvider: 'openrouter' } });
    expect(pin.statusCode).toBe(200);
    expect(dash.state.models.research).toEqual({ provider: 'openrouter', model: 'small/model' });
    expect(pin.json()).toMatchObject({ model: { provider: 'openrouter', model: 'small/model', followsDefault: false } });

    const back = await app.inject({ method: 'PATCH', url: '/bots/research/setup', headers: auth, payload: { model: '' } });
    expect(back.statusCode).toBe(200);
    expect(dash.state.models.research).toEqual({ provider: 'anthropic', model: 'claude-sonnet' });
    expect(back.json()).toMatchObject({ model: { model: 'claude-sonnet', followsDefault: true } });
  });

  it('PATCH /bots/{id}/setup refuses "same as Hermes" when Hermes has no default model', async () => {
    const saved = dash.state.models.default;
    dash.state.models.default = { provider: '', model: '' };
    try {
      const res = await app.inject({ method: 'PATCH', url: '/bots/research/setup', headers: auth, payload: { model: null } });
      expect(res.statusCode).toBe(409);
      expect(res.json()).toMatchObject({ code: 'no_default_model' });
    } finally {
      dash.state.models.default = saved ?? { provider: '', model: '' };
    }
  });

  it('GET /machine describes the machine', async () => {
    const res = await app.inject({ method: 'GET', url: '/machine', headers: auth });
    expect(res.statusCode).toBe(200);
    expect(res.json()).toMatchObject({ name: 'mac-mini', hermesVersion: '1.0.3', gateway: { running: true, activeSessions: 1 }, scheduler: { enabled: true, jobs: 0 }, bots: 2 });
  });

  it('POST /bots/{id}/tasks keeps the app\'s prompt and asks Hermes for [SILENT] on "only on changes"', async () => {
    const res = await app.inject({ method: 'POST', url: '/bots/research/tasks', headers: auth, payload: { name: 'Release watch', prompt: 'Check releases.', schedule: 'every 2h', notify: 'changes', reportTo: 'chat' } });
    expect(res.statusCode).toBe(201);
    expect(res.json()).toMatchObject({ id: '000000000001', botId: 'research', prompt: 'Check releases.', notify: 'changes', reportTo: 'chat', runCount: 0 });
    const sent = dash.calls.find((c) => c.method === 'POST' && c.path === '/api/cron/jobs');
    expect(sent?.profile).toBe('research');
    expect((sent?.body as { prompt: string }).prompt).toBe(`Check releases.${SILENT_SUFFIX}`);

    const list = await app.inject({ method: 'GET', url: '/tasks', headers: auth });
    expect(list.statusCode).toBe(200);
    expect(list.json()).toEqual([expect.objectContaining({ id: '000000000001', name: 'Release watch', prompt: 'Check releases.' })]);
  });

  it('refuses a task for a bot that does not exist', async () => {
    const res = await app.inject({ method: 'POST', url: '/bots/nobody/tasks', headers: auth, payload: { name: 'x', prompt: 'x', schedule: 'every 2h' } });
    expect(res.statusCode).toBe(404);
  });

  it('GET /config-file masks secrets; PUT puts them back and keeps a masked revision', async () => {
    const res = await app.inject({ method: 'GET', url: '/config-file', headers: auth });
    expect(res.statusCode).toBe(200);
    const { yaml } = res.json<{ yaml: string }>();
    expect(yaml).toContain(SECRET_PLACEHOLDER);
    expect(yaml).not.toContain('sk-abcdefghijklmnopqrstu');

    const put = await app.inject({ method: 'PUT', url: '/config-file', headers: auth, payload: { yaml: yaml.replace('custom', 'openrouter') } });
    expect(put.statusCode).toBe(200);
    expect(put.json()).toMatchObject({ issues: [], restarted: false });
    expect(dash.state.yaml).toContain('provider: openrouter');
    expect(dash.state.yaml).toContain('sk-abcdefghijklmnopqrstu');

    const revisions = await app.inject({ method: 'GET', url: '/config-file/revisions', headers: auth });
    expect(revisions.json()).toHaveLength(1);
    const stored = db.prepare('SELECT yaml FROM config_revisions').all() as { yaml: string }[];
    expect(stored.every((r) => !r.yaml.includes('sk-abcdefghijklmnopqrstu'))).toBe(true);
  });

  it('GET /bots/{id}/media serves files in the Hermes data dir and nothing else', async () => {
    mkdirSync(join(dir, 'outputs'), { recursive: true });
    mkdirSync(join(dir, '.ssh'), { recursive: true });
    writeFileSync(join(dir, 'outputs', 'chart.png'), Buffer.from([0x89, 0x50, 0x4e, 0x47]));
    writeFileSync(join(dir, 'outputs', 'notes.md'), '# Notes');
    writeFileSync(join(dir, '.ssh', 'id_ed25519'), 'secret');
    symlinkSync('/etc/hostname', join(dir, 'outputs', 'escape.txt'));
    const chatOnly = pairedDevice(db, ['chat']);
    const get = (botId: string, path: string) => app.inject({ method: 'GET', url: `/bots/${botId}/media?path=${encodeURIComponent(path)}`, headers: chatOnly });

    const png = await get('research', '/opt/data/outputs/chart.png');
    expect(png.statusCode).toBe(200);
    expect(png.headers['content-type']).toBe('image/png');
    expect(png.headers['content-disposition']).toContain('chart.png');
    expect(png.rawPayload).toEqual(Buffer.from([0x89, 0x50, 0x4e, 0x47]));
    expect((await get('research', '/opt/data/outputs/notes.md')).headers['content-type']).toBe('text/markdown; charset=utf-8');

    for (const path of ['/opt/data/.env', '/opt/data/config.yaml', '/opt/data/.ssh/id_ed25519', '/opt/data/outputs/escape.txt', '/opt/data/../etc/passwd', '/etc/passwd', '/opt/data/outputs/missing.png', 'outputs/chart.png', '/opt/data']) {
      const res = await get('research', path);
      expect(res.statusCode, path).toBe(404);
      expect(res.json(), path).toMatchObject({ code: 'media_not_found' });
    }
    expect((await get('nobody', '/opt/data/outputs/chart.png')).statusCode).toBe(404);
  });

  it('needs the admin scope', async () => {
    const chatOnly = pairedDevice(db, ['chat']);
    const res = await app.inject({ method: 'GET', url: '/config-file', headers: chatOnly });
    expect(res.statusCode).toBe(403);
  });
});

describe('management routes without the dashboard', () => {
  it('answer 503 dashboard_not_configured', async () => {
    const dir = makeDataDir();
    const stub = await createStubHermes({ version: '1.0.3', keys: { '': 'key-default', '/p/research': 'key-research' } });
    await stub.listen();
    const config = loadConfig({ HERMES_URL: stub.url, HERMES_DATA_DIR: dir, NTFY_PUBLIC_URL: 'https://bbb.tail.ts.net:8443', MIN_APP_VERSION: '0.1.0' });
    const hermes = makeHermesDeps(config);
    const db = openDb(':memory:');
    const app = await buildApp({ config, db, hermes, collectorIntervalMs: 0 });
    try {
      await app.ready();
      const res = await app.inject({ method: 'GET', url: '/machine', headers: pairedDevice(db) });
      expect(res.statusCode).toBe(503);
      expect(res.json()).toMatchObject({ code: 'dashboard_not_configured' });
    } finally {
      hermes.gate.stop();
      await app.close();
      await stub.close();
      db.close();
      rmSync(dir, { recursive: true, force: true });
    }
  });
});
