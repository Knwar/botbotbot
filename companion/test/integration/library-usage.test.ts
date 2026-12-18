import { mkdirSync, mkdtempSync, rmSync, symlinkSync, writeFileSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
import type { FastifyInstance } from 'fastify';
import { afterAll, beforeAll, beforeEach, describe, expect, it } from 'vitest';
import { buildApp, makeHermesDeps, type HermesDeps } from '../../src/app.ts';
import { loadConfig } from '../../src/config.ts';
import { openDb, type Db } from '../../src/db/db.ts';
import { pairedDevice } from '../support/devices.ts';
import { createStubHermes, type StubHermes } from '../support/stub-hermes.ts';

const DASH = 'http://dash.test';
const TOKEN = 'dashboard-token-for-tests-0123456789abcdef';
const SECRET = 'whsec-abcdefghijklmnopqrstuvwxyz0123456789';
const NOW = Date.parse('2026-12-18T12:00:00Z') / 1000;

type Obj = Record<string, unknown>;

interface Call {
  method: string;
  path: string;
  origin: string;
  profile: string | null;
  query: Record<string, string>;
  body: Obj | undefined;
}

/**
 * Hermes as these routes use it: the dashboard's files, webhooks and
 * analytics routes (hermes_cli/web_routers/files.py, ops.py, analytics.py)
 * and the gateway's session routes, per profile (`/p/<bot>` on the gateway).
 */
function fakeHermes() {
  const calls: Call[] = [];
  const state = {
    webhooksOn: false,
    needsRestart: false,
    subscriptions: [] as Obj[],
    deleted: [] as string[],
    brokenAnalytics: new Set<string>(),
    sessions: {
      default: [
        { id: 's1', title: 'Charts', source: 'api_server', last_active: NOW - 60, started_at: NOW - 600, message_count: 4 },
        { id: 'w1', title: 'push on main', source: 'webhook', user_id: 'webhook:github-push', started_at: NOW - 30, last_active: NOW - 20, ended_at: null, message_count: 2, preview: 'Summarise the push' },
      ],
      research: [{ id: 'r1', title: 'Papers', source: 'api_server', last_active: NOW - 3600, started_at: NOW - 4000, message_count: 2 }],
    } as Record<string, Obj[]>,
    messages: {
      s1: [
        { role: 'user', content: 'Draw a chart and read /opt/data/outputs/input.csv', timestamp: NOW - 590 },
        { role: 'tool', tool_name: 'image_generate', content: JSON.stringify({ success: true, image_path: '/opt/data/cache/images/gen.png' }), timestamp: NOW - 500 },
        { role: 'tool', tool_name: 'read_file', content: '/opt/data/outputs/input.csv', timestamp: NOW - 480 },
        { role: 'assistant', content: 'Here it is.\nMEDIA:/opt/data/outputs/chart.png\nMEDIA:/opt/data/outputs/server.pem\nMEDIA:/opt/data/profiles/research/cache/images/r.png\nMEDIA:/etc/passwd', timestamp: NOW - 400 },
      ],
      r1: [{ role: 'assistant', content: 'Saved [the paper](/opt/data/profiles/research/downloads/paper.pdf).', timestamp: NOW - 3600 }],
      w1: [],
    } as Record<string, Obj[]>,
  };
  const answer = (input: string | URL | Request, init?: RequestInit): Response => {
    const url = new URL(typeof input === 'string' ? input : input instanceof URL ? input.href : input.url);
    const method = init?.method ?? 'GET';
    const body = typeof init?.body === 'string' ? (JSON.parse(init.body) as Obj) : undefined;
    const query = Object.fromEntries([...url.searchParams].filter(([k]) => k !== 'profile'));
    calls.push({ method, path: url.pathname, origin: url.origin, profile: url.searchParams.get('profile'), query, body });
    const json = (x: unknown, status = 200): Response => Response.json(x, { status });
    if (url.origin !== DASH) {
      // The gateway: `/p/<bot>` for the other bots.
      const m = /^(?:\/p\/([^/]+))?(\/.*)$/.exec(url.pathname);
      const bot = m?.[1] ?? 'default';
      const path = m?.[2] ?? '';
      if (path === '/api/sessions') {
        const source = url.searchParams.get('source');
        const rows = (state.sessions[bot] ?? []).filter((s) => source === null || s.source === source);
        return json({ object: 'list', data: rows });
      }
      const msgs = /^\/api\/sessions\/([^/]+)\/messages$/.exec(path);
      if (msgs !== null) return json({ object: 'list', data: [...(state.messages[msgs[1] ?? ''] ?? [])].reverse() });
      if (path === '/v1/toolsets') return json({ data: [] });
      return json({ error: 'not found' }, 404);
    }
    const prof = url.searchParams.get('profile') ?? 'default';
    const sub = /^\/api\/webhooks\/([^/]+)(\/enabled)?$/.exec(url.pathname);
    if (sub !== null && sub[1] !== 'enable') {
      const name = sub[1] ?? '';
      const found = state.subscriptions.find((s) => s.name === name);
      if (found === undefined) return json({ detail: `No subscription named '${name}'` }, 404);
      if (method === 'PUT' && sub[2] !== undefined) {
        found.enabled = body?.enabled;
        return json({ ok: true, name, enabled: body?.enabled });
      }
      if (method === 'DELETE') {
        state.subscriptions = state.subscriptions.filter((s) => s.name !== name);
        return json({ ok: true });
      }
    }
    switch (`${method} ${url.pathname}`) {
      case 'GET /api/cron/jobs':
        return json([]);
      case 'GET /api/profiles':
        return json({ profiles: [{ name: 'default' }, { name: 'research' }] });
      case 'DELETE /api/files':
        state.deleted.push(String(body?.path));
        return json({ ok: true, path: body?.path });
      case 'GET /api/webhooks':
        return json({ enabled: state.webhooksOn, base_url: 'http://localhost:8644', subscriptions: state.subscriptions });
      case 'POST /api/webhooks/enable':
        state.webhooksOn = true;
        return json({ ok: true, platform: 'webhook', enabled: true, needs_restart: state.needsRestart, restart_started: !state.needsRestart });
      case 'POST /api/webhooks': {
        if (!state.webhooksOn) return json({ detail: 'Webhook platform is not enabled.' }, 400);
        const created = {
          name: body?.name, description: body?.description ?? 'Dashboard-created subscription', events: body?.events ?? [], deliver: body?.deliver ?? 'log',
          deliver_only: body?.deliver_only === true, prompt: body?.prompt ?? '', script: '', skills: [], created_at: '2026-12-18T11:00:00Z',
          url: `http://localhost:8644/webhooks/${String(body?.name)}`, signature: body?.signature ?? 'generic', secret_set: true, enabled: true,
        };
        state.subscriptions.push(created);
        return json({ ...created, secret: SECRET });
      }
      case 'GET /api/analytics/usage':
        if (state.brokenAnalytics.has(prof)) return json({ detail: 'session store is corrupt' }, 500);
        return json(prof === 'default'
          ? {
              daily: [
                { day: '2026-12-17', input_tokens: 1000, output_tokens: 200, cache_read_tokens: 0, reasoning_tokens: 0, estimated_cost: 0.012, actual_cost: 0, sessions: 2, api_calls: 5 },
                { day: '2026-12-18', input_tokens: 500, output_tokens: 100, cache_read_tokens: 0, reasoning_tokens: 0, estimated_cost: 0.006, actual_cost: 0, sessions: 1, api_calls: 3 },
              ],
              by_model: [],
              totals: { total_input: 1500, total_output: 300, total_cache_read: 40, total_reasoning: 10, total_estimated_cost: 0.018, total_actual_cost: 0, total_sessions: 3, total_api_calls: 8 },
              period_days: Number(url.searchParams.get('days')),
            }
          : {
              daily: [{ day: '2026-12-18', input_tokens: 4000, output_tokens: 1000, cache_read_tokens: 0, reasoning_tokens: 0, estimated_cost: 0, actual_cost: 0, sessions: 1, api_calls: 2 }],
              by_model: [],
              totals: { total_input: 4000, total_output: 1000, total_cache_read: 0, total_reasoning: 0, total_estimated_cost: 0, total_actual_cost: 0, total_sessions: 1, total_api_calls: 2 },
              period_days: Number(url.searchParams.get('days')),
            });
      case 'GET /api/analytics/models':
        if (state.brokenAnalytics.has(prof)) return json({ detail: 'session store is corrupt' }, 500);
        return json({
          models: prof === 'default'
            ? [{ model: 'claude-sonnet', provider: 'anthropic', input_tokens: 1500, output_tokens: 300, estimated_cost: 0.018, actual_cost: 0, sessions: 3, api_calls: 8 }]
            : [{ model: 'qwen3', provider: 'custom', input_tokens: 4000, output_tokens: 1000, estimated_cost: 0, actual_cost: 0, sessions: 1, api_calls: 2 }],
          totals: {},
          period_days: 30,
        });
      default:
        return json({ detail: 'Not Found' }, 404);
    }
  };
  const impl = (input: string | URL | Request, init?: RequestInit): Promise<Response> => Promise.resolve(answer(input, init));
  return { fetch: impl, calls, state };
}

describe('library, webhooks and usage against a fake Hermes', () => {
  let dir: string;
  let db: Db;
  let app: FastifyInstance;
  let stub: StubHermes;
  let hermes: HermesDeps;
  let fake: ReturnType<typeof fakeHermes>;
  let admin: { authorization: string };
  let chatOnly: { authorization: string };

  const file = (rel: string, content: string | Buffer = 'x'): void => {
    const path = join(dir, rel);
    mkdirSync(join(path, '..'), { recursive: true });
    writeFileSync(path, content);
  };

  beforeAll(async () => {
    dir = mkdtempSync(join(tmpdir(), 'library-'));
    mkdirSync(join(dir, 'profiles', 'research'), { recursive: true });
    writeFileSync(join(dir, '.env'), 'API_SERVER_KEY=key-default\n');
    writeFileSync(join(dir, 'profiles', 'research', '.env'), 'API_SERVER_KEY=key-research\n');
    file('outputs/chart.png', Buffer.from([0x89, 0x50, 0x4e, 0x47]));
    file('outputs/input.csv', 'a,b');
    file('outputs/server.pem', 'secret');
    file('cache/images/gen.png', 'png');
    file('cache/images/cat.jpg', 'jpg');
    file('cache/documents/report.pdf', '%PDF');
    file('cache/documents/.hidden.txt', 'x');
    file('profiles/research/cache/images/r.png', 'png');
    file('profiles/research/downloads/paper.pdf', '%PDF');
    symlinkSync('/etc/hostname', join(dir, 'cache', 'documents', 'escape.txt'));
    stub = await createStubHermes({ version: '1.0.3', keys: { '': 'key-default', '/p/research': 'key-research' } });
    await stub.listen();
    const config = loadConfig({ HERMES_URL: stub.url, HERMES_DATA_DIR: dir, NTFY_PUBLIC_URL: 'https://bbb.tail.ts.net:8443', MIN_APP_VERSION: '0.1.0', HERMES_DASHBOARD_URL: DASH, HERMES_DASHBOARD_TOKEN: TOKEN, WEBHOOK_PUBLIC_URL: 'https://hooks.example.net' });
    hermes = makeHermesDeps(config);
    db = openDb(':memory:');
    fake = fakeHermes();
    app = await buildApp({ config, db, hermes, controlFetch: fake.fetch, collectorIntervalMs: 0 });
    await app.ready();
    admin = pairedDevice(db);
    chatOnly = pairedDevice(db, ['chat']);
  });
  afterAll(async () => {
    hermes.gate.stop();
    await app.close();
    await stub.close();
    db.close();
    rmSync(dir, { recursive: true, force: true });
  });
  beforeEach(() => {
    fake.calls.length = 0;
  });

  describe('library', () => {
    it('lists what a bot\'s chats name and what is in its media folders, inside its own home only', async () => {
      const res = await app.inject({ method: 'GET', url: '/library?bot=default', headers: chatOnly });
      expect(res.statusCode).toBe(200);
      const items = res.json<Obj[]>();
      const byName = new Map(items.map((i) => [i.name, i]));
      expect([...byName.keys()].sort()).toEqual(['cat.jpg', 'chart.png', 'gen.png', 'report.pdf']);
      expect(byName.get('chart.png')).toMatchObject({ botId: 'default', path: '/opt/data/outputs/chart.png', kind: 'image', mimeType: 'image/png', size: 4, origin: 'reply', sessionId: 's1', sessionTitle: 'Charts', tooLarge: false });
      expect(byName.get('gen.png')).toMatchObject({ origin: 'reply', sessionId: 's1' });
      expect(byName.get('report.pdf')).toMatchObject({ kind: 'document', mimeType: 'application/pdf', origin: 'folder', sessionId: null });
      // Newest first: what the chats named, by when; folder files by when they changed (now).
      expect(items[0]?.origin).toBe('folder');
      expect(res.body).not.toContain('server.pem');
      expect(res.body).not.toContain('input.csv');
      expect(res.body).not.toContain('/etc/');
      expect(res.body).not.toContain('escape.txt');
      expect(res.body).not.toContain('profiles/research');
    });

    it('lists every bot, filters by kind and date, and reads a chat again only when it changed', async () => {
      const all = await app.inject({ method: 'GET', url: '/library', headers: chatOnly });
      const items = all.json<Obj[]>();
      expect(items.filter((i) => i.botId === 'research').map((i) => i.name).sort()).toEqual(['paper.pdf', 'r.png']);
      expect(items.find((i) => i.name === 'paper.pdf')).toMatchObject({ origin: 'reply', sessionId: 'r1' });
      // The main bot's chats were read before and did not change: only the other bot's are read.
      expect(fake.calls.filter((c) => c.path.endsWith('/messages')).map((c) => c.path)).toEqual(['/p/research/api/sessions/r1/messages']);

      const docs = await app.inject({ method: 'GET', url: '/library?kind=document', headers: chatOnly });
      expect(docs.json<Obj[]>().map((i) => i.name).sort()).toEqual(['paper.pdf', 'report.pdf']);
      const recent = await app.inject({ method: 'GET', url: `/library?bot=research&since=${encodeURIComponent(new Date((NOW - 1800) * 1000).toISOString())}`, headers: chatOnly });
      expect(recent.json<Obj[]>().map((i) => i.name)).toEqual(['r.png']);
      const limited = await app.inject({ method: 'GET', url: '/library?limit=2', headers: chatOnly });
      expect(limited.json<Obj[]>()).toHaveLength(2);

      const charts = fake.state.sessions.default?.[0];
      if (charts !== undefined) charts.message_count = 5;
      fake.calls.length = 0;
      await app.inject({ method: 'GET', url: '/library?bot=default', headers: chatOnly });
      expect(fake.calls.filter((c) => c.path.endsWith('/messages')).map((c) => c.path)).toEqual(['/api/sessions/s1/messages']);

      expect((await app.inject({ method: 'GET', url: '/library?bot=nobody', headers: chatOnly })).statusCode).toBe(404);
      expect((await app.inject({ method: 'GET', url: '/library?kind=movies', headers: chatOnly })).statusCode).toBe(400);
    });

    it('serves a listed file through the media route', async () => {
      const res = await app.inject({ method: 'GET', url: `/bots/default/media?path=${encodeURIComponent('/opt/data/cache/documents/report.pdf')}`, headers: chatOnly });
      expect(res.statusCode).toBe(200);
      expect(res.headers['content-type']).toBe('application/pdf');
    });

    it('deletes a bot\'s own file through Hermes, and nothing else', async () => {
      const del = (bot: string, path: string, headers = admin) => app.inject({ method: 'DELETE', url: `/bots/${bot}/library?path=${encodeURIComponent(path)}`, headers });
      expect((await del('default', '/opt/data/cache/images/cat.jpg', chatOnly)).statusCode).toBe(403);
      expect((await del('default', '/opt/data/cache/images/cat.jpg')).statusCode).toBe(204);
      const call = fake.calls.find((c) => c.method === 'DELETE' && c.path === '/api/files');
      expect(call).toMatchObject({ origin: DASH, profile: 'default', body: { path: '/opt/data/cache/images/cat.jpg', recursive: false } });
      for (const [bot, path] of [['default', '/opt/data/.env'], ['default', '/opt/data/outputs/server.pem'], ['default', '/opt/data/profiles/research/cache/images/r.png'], ['research', '/opt/data/outputs/chart.png'], ['default', '/opt/data/outputs/../../etc/passwd'], ['default', '/opt/data/missing.png']] as const) {
        const res = await del(bot, path);
        expect(res.statusCode, path).toBe(404);
        expect(res.json(), path).toMatchObject({ code: 'media_not_found' });
      }
      expect(fake.state.deleted).toEqual(['/opt/data/cache/images/cat.jpg']);
    });
  });

  describe('webhooks', () => {
    it('turns webhooks on, then adds one whose secret comes back once', async () => {
      const off = await app.inject({ method: 'GET', url: '/webhooks', headers: chatOnly });
      expect(off.json()).toMatchObject({ enabled: false, botId: 'default', publicBaseUrl: 'https://hooks.example.net', listenerPort: 8644, subscriptions: [] });
      const early = await app.inject({ method: 'POST', url: '/webhooks', headers: admin, payload: { name: 'github-push', prompt: 'Summarise {head_commit.message}' } });
      expect(early.statusCode).toBe(409);
      expect(early.json()).toMatchObject({ code: 'webhooks_off' });

      expect((await app.inject({ method: 'POST', url: '/webhooks/enable', headers: chatOnly })).statusCode).toBe(403);
      const on = await app.inject({ method: 'POST', url: '/webhooks/enable', headers: admin });
      expect(on.json()).toEqual({ enabled: true, restartRequired: false });
      expect(fake.calls.find((c) => c.path === '/api/webhooks/enable')?.profile).toBe('default');

      const res = await app.inject({ method: 'POST', url: '/webhooks', headers: admin, payload: { name: 'GitHub Push', prompt: 'Summarise {head_commit.message}', deliver: 'ntfy', events: ['push', ' '], signature: 'github' } });
      expect(res.statusCode).toBe(201);
      expect(res.headers['cache-control']).toBe('no-store');
      expect(res.json()).toMatchObject({
        secret: SECRET,
        webhook: { name: 'github-push', prompt: 'Summarise {head_commit.message}', deliver: 'ntfy', events: ['push'], enabled: true, secretSet: true, path: '/webhooks/github-push', url: 'https://hooks.example.net/webhooks/github-push', botId: 'default', signature: 'github' },
      });
      const post = fake.calls.find((c) => c.method === 'POST' && c.path === '/api/webhooks');
      expect(post).toMatchObject({ profile: 'default', body: { name: 'github-push', deliver: 'ntfy', deliver_only: false, events: ['push'], signature: 'github' } });

      const dup = await app.inject({ method: 'POST', url: '/webhooks', headers: admin, payload: { name: 'github-push', prompt: 'x' } });
      expect(dup.json()).toMatchObject({ code: 'webhook_exists' });
      const bad = await app.inject({ method: 'POST', url: '/webhooks', headers: admin, payload: { name: '-bad name!', prompt: 'x' } });
      expect(bad.statusCode).toBe(400);
      const rawOnly = await app.inject({ method: 'POST', url: '/webhooks', headers: admin, payload: { name: 'raw', prompt: '', deliverOnly: true } });
      expect(rawOnly.statusCode).toBe(400);
    });

    it('lists webhooks with their last run and never their secret; turns one off; deletes it', async () => {
      const list = await app.inject({ method: 'GET', url: '/webhooks', headers: chatOnly });
      expect(list.statusCode).toBe(200);
      expect(list.body).not.toContain(SECRET);
      const body = list.json<{ subscriptions: Obj[]; runs: Obj[] }>();
      expect(body.subscriptions[0]).toMatchObject({ name: 'github-push', lastRunAt: new Date((NOW - 30) * 1000).toISOString() });
      expect(body.runs).toEqual([{ botId: 'default', route: 'github-push', sessionId: 'w1', title: 'push on main', startedAt: new Date((NOW - 30) * 1000).toISOString(), endedAt: null, preview: 'Summarise the push' }]);

      const off = await app.inject({ method: 'PUT', url: '/webhooks/github-push/enabled', headers: admin, payload: { enabled: false } });
      expect(off.json()).toEqual({ name: 'github-push', enabled: false });
      expect(fake.state.subscriptions[0]?.enabled).toBe(false);
      expect((await app.inject({ method: 'PUT', url: '/webhooks/nope/enabled', headers: admin, payload: { enabled: true } })).statusCode).toBe(404);

      expect((await app.inject({ method: 'DELETE', url: '/webhooks/github-push', headers: chatOnly })).statusCode).toBe(403);
      expect((await app.inject({ method: 'DELETE', url: '/webhooks/github-push', headers: admin })).statusCode).toBe(204);
      expect(fake.calls.find((c) => c.method === 'DELETE')?.profile).toBe('default');
      expect(fake.state.subscriptions).toEqual([]);
    });

    it('shows webhook runs in Activity', async () => {
      const res = await app.inject({ method: 'GET', url: '/activity', headers: chatOnly });
      expect(res.statusCode).toBe(200);
      expect(res.json<{ webhookRuns: Obj[] }>().webhookRuns).toEqual([expect.objectContaining({ botId: 'default', route: 'github-push', sessionId: 'w1' })]);
      expect(fake.calls.filter((c) => c.path.endsWith('/api/sessions')).every((c) => c.query.source === 'webhook')).toBe(true);
    });
  });

  describe('usage', () => {
    it('sums every bot, per day and per model, and marks models with no price', async () => {
      const res = await app.inject({ method: 'GET', url: '/usage?days=7', headers: chatOnly });
      expect(res.statusCode).toBe(200);
      const u = res.json<Obj>();
      expect(u).toMatchObject({
        days: 7,
        totals: { inputTokens: 5500, outputTokens: 1300, cacheReadTokens: 40, reasoningTokens: 10, costUsd: 0.018, chats: 4, modelCalls: 10 },
        daily: [
          { day: '2026-12-17', inputTokens: 1000, outputTokens: 200, costUsd: 0.012, chats: 2, modelCalls: 5 },
          { day: '2026-12-18', inputTokens: 4500, outputTokens: 1100, costUsd: 0.006, chats: 2, modelCalls: 5 },
        ],
        bots: [
          { botId: 'default', available: true, totals: { inputTokens: 1500 } },
          { botId: 'research', available: true, totals: { inputTokens: 4000, costUsd: 0 } },
        ],
        models: [
          { model: 'qwen3', provider: 'custom', botIds: ['research'], priced: false, costUsd: 0 },
          { model: 'claude-sonnet', provider: 'anthropic', botIds: ['default'], priced: true, costUsd: 0.018 },
        ],
        unpricedTokens: 5000,
      });
      expect(fake.calls.filter((c) => c.path === '/api/analytics/usage').map((c) => [c.profile, c.query.days])).toEqual([['default', '7'], ['research', '7']]);
    });

    it('reads one bot, and says when Hermes could not read a bot\'s counts', async () => {
      const one = await app.inject({ method: 'GET', url: '/usage?bot=research', headers: chatOnly });
      expect(one.json()).toMatchObject({ days: 30, totals: { inputTokens: 4000 }, bots: [{ botId: 'research' }] });
      fake.state.brokenAnalytics.add('research');
      try {
        const res = await app.inject({ method: 'GET', url: '/usage', headers: chatOnly });
        expect(res.statusCode).toBe(200);
        expect(res.json()).toMatchObject({ totals: { inputTokens: 1500 }, bots: [{ botId: 'default', available: true }, { botId: 'research', available: false }] });
      } finally {
        fake.state.brokenAnalytics.delete('research');
      }
      expect((await app.inject({ method: 'GET', url: '/usage?days=0', headers: chatOnly })).statusCode).toBe(400);
    });
  });
});
