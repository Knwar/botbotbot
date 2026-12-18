import { createServer, type IncomingMessage, type Server, type ServerResponse } from 'node:http';
import type { AddressInfo } from 'node:net';
import { mkdirSync, mkdtempSync, rmSync, writeFileSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
import type { FastifyInstance } from 'fastify';
import { afterAll, afterEach, beforeAll, beforeEach, describe, expect, it } from 'vitest';
import { buildApp, type HermesDeps } from '../../src/app.ts';
import { loadConfig } from '../../src/config.ts';
import { openDb, type Db } from '../../src/db/db.ts';
import { HermesGate } from '../../src/hermes/gate.ts';
import { ProfileStore } from '../../src/hermes/profiles.ts';
import { loadTested, type TestedHermes } from '../../src/hermes/tested.ts';
import { RunHub, type HubEvent } from '../../src/runs/hub.ts';
import { pairedDevice } from '../support/devices.ts';

/** A scriptable Hermes: each test sets `onRequest` for the path it exercises. */
interface Seen {
  method: string;
  path: string;
  headers: IncomingMessage['headers'];
  body: string;
}
type Handler = (req: IncomingMessage, res: ServerResponse, seen: Seen) => void;

const sleep = (ms: number): Promise<void> => new Promise((r) => setTimeout(r, ms));

async function until(cond: () => boolean, ms = 3000): Promise<void> {
  const end = Date.now() + ms;
  while (!cond()) {
    if (Date.now() > end) throw new Error('condition not met in time');
    await sleep(10);
  }
}

describe('Hermes proxy against a stub Hermes', () => {
  let dir: string;
  let db: Db;
  let app: FastifyInstance;
  let base: string;
  let stub: Server;
  let stubUrl: string;
  let seen: Seen[];
  let handler: Handler;
  let events: HubEvent[];
  let hub: RunHub;
  let hermes: HermesDeps;
  let profiles: ProfileStore;
  let auth: { authorization: string };

  const json = (res: ServerResponse, status: number, body: unknown, headers: Record<string, string> = {}): void => {
    const s = JSON.stringify(body);
    res.writeHead(status, { 'content-type': 'application/json', 'content-length': Buffer.byteLength(s), ...headers });
    res.end(s);
  };

  async function start(tested?: Partial<TestedHermes>): Promise<void> {
    const config = loadConfig({ HERMES_URL: stubUrl, HERMES_DATA_DIR: dir, MIN_APP_VERSION: '0.1.0' });
    profiles = new ProfileStore(dir, { minReloadIntervalMs: 0 });
    const t = { ...loadTested(), ...tested };
    const gate = new HermesGate({ hermesUrl: stubUrl, tested: t, allowUntested: false, defaultKey: () => profiles.keyFor('default'), onOutOfRange: () => undefined });
    hermes = { tested: t, profiles, gate };
    db = openDb(':memory:');
    events = [];
    hub = new RunHub({ db, hermesUrl: stubUrl, profiles, onEvent: (e) => { events.push(e); }, backoffMinMs: 20, backoffMaxMs: 50 });
    app = await buildApp({ config, db, hermes, runs: hub, chatHeadWaitMs: 150 });
    await app.listen({ host: '127.0.0.1', port: 0 });
    base = `http://127.0.0.1:${String((app.server.address() as AddressInfo).port)}`;
    await gate.check();
    auth = pairedDevice(db);
  }

  beforeAll(async () => {
    dir = mkdtempSync(join(tmpdir(), 'proxy-mount-'));
    mkdirSync(join(dir, 'profiles', 'research'), { recursive: true });
    stub = createServer((req, res) => {
      const chunks: Buffer[] = [];
      req.on('data', (c: Buffer) => chunks.push(c));
      req.on('end', () => {
        const s: Seen = { method: req.method ?? '', path: req.url ?? '', headers: req.headers, body: Buffer.concat(chunks).toString('utf8') };
        if (s.path === '/health') {
          json(res, 200, { status: 'ok', version: '1.0.3' });
          return;
        }
        seen.push(s);
        handler(req, res, s);
      });
    });
    await new Promise<void>((r) => stub.listen(0, '127.0.0.1', r));
    stubUrl = `http://127.0.0.1:${String((stub.address() as AddressInfo).port)}`;
  });
  afterAll(async () => {
    stub.closeAllConnections();
    await new Promise((r) => stub.close(r));
    rmSync(dir, { recursive: true, force: true });
  });

  beforeEach(() => {
    writeFileSync(join(dir, '.env'), 'API_SERVER_KEY=key-default\n');
    writeFileSync(join(dir, 'profiles', 'research', '.env'), 'API_SERVER_KEY=key-research\n');
    seen = [];
    handler = (_req, res) => { json(res, 404, { error: 'unscripted' }); };
  });
  afterEach(async () => {
    hermes.gate.stop();
    await app.close();
    db.close();
  });

  const get = (path: string, headers: Record<string, string> = {}): Promise<Response> => fetch(`${base}${path}`, { headers: { ...auth, ...headers } });
  const post = (path: string, body: unknown, headers: Record<string, string> = {}): Promise<Response> =>
    fetch(`${base}${path}`, { method: 'POST', headers: { ...auth, 'content-type': 'application/json', ...headers }, body: JSON.stringify(body) });

  describe('key injection and the allowlist', () => {
    beforeEach(async () => { await start(); });

    it('uses the root key for default and /p/<name> with the profile key for another bot; drops the client credentials', async () => {
      handler = (_req, res) => { json(res, 200, { object: 'list', data: [] }); };
      expect((await get('/bots/default/hermes/v1/models', { cookie: 'a=b' })).status).toBe(200);
      expect((await get('/bots/research/hermes/v1/models')).status).toBe(200);
      expect(seen.map((s) => [s.path, s.headers.authorization])).toEqual([
        ['/v1/models', 'Bearer key-default'],
        ['/p/research/v1/models', 'Bearer key-research'],
      ]);
      expect(seen[0]?.headers.cookie).toBeUndefined();
      expect(seen[0]?.headers['x-correlation-id']).toBeTruthy();
    });

    it('answers 404 for a path or method that is not allowlisted, and for an unknown bot', async () => {
      handler = (_req, res) => { json(res, 200, {}); };
      expect((await get('/bots/default/hermes/v1/chat/completions')).status).toBe(404);
      // Routines may list, pause and resume jobs; creating, editing, running or deleting one is not allowlisted.
      expect((await post('/bots/default/hermes/api/jobs', { schedule: '1m', prompt: 'x' })).status).toBe(404);
      expect((await post('/bots/default/hermes/api/jobs/job1/run', {})).status).toBe(404);
      expect((await fetch(`${base}/bots/default/hermes/api/jobs/job1`, { method: 'DELETE', headers: auth })).status).toBe(404);
      expect((await fetch(`${base}/bots/default/hermes/api/sessions/s1/fork`, { method: 'POST', headers: auth })).status).toBe(404);
      expect((await post('/bots/default/hermes/api/sessions/s1', { title: 'x' })).status).toBe(404);
      const unknown = await get('/bots/nobody/hermes/v1/models');
      expect(unknown.status).toBe(404);
      expect(((await unknown.json()) as { code: string }).code).toBe('bot_not_found');
      expect(seen).toHaveLength(0);
    });

    it('is 502 hermes_unavailable when Hermes drops the connection', async () => {
      handler = (req) => { req.socket.destroy(); };
      const res = await get('/bots/default/hermes/v1/models');
      expect(res.status).toBe(502);
      expect(((await res.json()) as { code: string }).code).toBe('hermes_unavailable');
    });

    it('needs a device token', async () => {
      expect((await fetch(`${base}/bots/default/hermes/v1/models`)).status).toBe(401);
    });

    it('re-reads the keys on a Hermes 401 and retries once with the new key; a key that stays refused is 502', async () => {
      handler = (req, res) => {
        if (req.headers.authorization === 'Bearer key-rotated') json(res, 200, { ok: true });
        else json(res, 401, { error: 'unauthorized' });
      };
      writeFileSync(join(dir, '.env'), 'API_SERVER_KEY=key-rotated\n');
      const ok = await get('/bots/default/hermes/v1/models');
      expect(ok.status).toBe(200);
      expect(seen.map((s) => s.headers.authorization)).toEqual(['Bearer key-default', 'Bearer key-rotated']);

      const stuck = await get('/bots/research/hermes/v1/models');
      expect(stuck.status).toBe(502);
      expect(((await stuck.json()) as { code: string }).code).toBe('hermes_key_rejected');
    });
  });

  describe('scheduled jobs (Routines)', () => {
    beforeEach(async () => { await start(); });

    it('lists, pauses and resumes through /api/jobs with the bot key, query kept', async () => {
      handler = (_req, res, s) => {
        if (s.path.startsWith('/api/jobs?')) json(res, 200, { jobs: [{ id: 'job1', name: 'Morning brief', state: 'scheduled' }] });
        else json(res, 200, { job: { id: 'job1', state: s.path.endsWith('/pause') ? 'paused' : 'scheduled' } });
      };
      const list = await get('/bots/default/hermes/api/jobs?include_disabled=true');
      expect(list.status).toBe(200);
      expect(await list.json()).toEqual({ jobs: [{ id: 'job1', name: 'Morning brief', state: 'scheduled' }] });
      const paused = await post('/bots/research/hermes/api/jobs/job1/pause', {});
      expect(await paused.json()).toEqual({ job: { id: 'job1', state: 'paused' } });
      expect((await post('/bots/default/hermes/api/jobs/job1/resume', {})).status).toBe(200);
      expect(seen.map((s) => [s.method, s.path, s.headers.authorization])).toEqual([
        ['GET', '/api/jobs?include_disabled=true', 'Bearer key-default'],
        ['POST', '/p/research/api/jobs/job1/pause', 'Bearer key-research'],
        ['POST', '/api/jobs/job1/resume', 'Bearer key-default'],
      ]);
    });

    it('relays Hermes errors and refuses a malformed job id before Hermes', async () => {
      handler = (_req, res) => { json(res, 500, { error: 'Cannot activate terminal cron job' }); };
      expect((await post('/bots/default/hermes/api/jobs/done1/resume', {})).status).toBe(500);
      expect((await post('/bots/default/hermes/api/jobs/a.b/pause', {})).status).toBe(400);
      expect((await get('/bots/default/hermes/api/jobs/job1')).status).toBe(404);
      expect(seen.map((s) => s.path)).toEqual(['/api/jobs/done1/resume']);
    });
  });

  describe('managing sessions', () => {
    beforeEach(async () => { await start(); });

    const patch = (path: string, body: unknown): Promise<Response> =>
      fetch(`${base}${path}`, { method: 'PATCH', headers: { ...auth, 'content-type': 'application/json' }, body: JSON.stringify(body) });
    const del = (path: string): Promise<Response> => fetch(`${base}${path}`, { method: 'DELETE', headers: auth });

    it('PATCHes title, pinned and archived through to Hermes with the bot key; refuses other fields', async () => {
      handler = (_req, res, s) => { json(res, 200, { object: 'hermes.session', session: { id: 's1', ...(JSON.parse(s.body) as object) } }); };
      const res = await patch('/bots/research/hermes/api/sessions/s1', { title: 'Trip', pinned: true });
      expect(res.status).toBe(200);
      expect(await res.json()).toEqual({ object: 'hermes.session', session: { id: 's1', title: 'Trip', pinned: true } });
      expect((await patch('/bots/default/hermes/api/sessions/s1', { archived: false })).status).toBe(200);
      expect(seen.map((s): unknown[] => [s.method, s.path, s.headers.authorization, JSON.parse(s.body) as unknown])).toEqual([
        ['PATCH', '/p/research/api/sessions/s1', 'Bearer key-research', { title: 'Trip', pinned: true }],
        ['PATCH', '/api/sessions/s1', 'Bearer key-default', { archived: false }],
      ]);
      expect((await patch('/bots/default/hermes/api/sessions/s1', { system_prompt: 'x' })).status).toBe(400);
      expect((await patch('/bots/default/hermes/api/sessions/s1', {})).status).toBe(400);
      expect((await patch('/bots/default/hermes/api/sessions/s1', { pinned: 'yes' })).status).toBe(400);
      expect(seen).toHaveLength(2);
    });

    it('DELETEs a session and dismisses its open inbox items; relays 409 while a turn is running', async () => {
      const ins = db.prepare(`INSERT INTO runs (run_id, bot_id, session_id, origin, status, created_at) VALUES (?, 'default', ?, 'chat', 'completed', 1)`);
      ins.run('r_s1', 's1');
      ins.run('r_s2', 's2');
      const item = db.prepare(
        `INSERT INTO inbox_items (id, bot_id, run_id, kind, prompt_id, summary, payload, status, created_at) VALUES (?, 'default', ?, 'approval', 'p', 'ok?', '{}', 'pending', 1)`,
      );
      item.run('i1', 'r_s1');
      item.run('i2', 'r_s2');

      handler = (_req, res) => { json(res, 409, { error: { message: 'busy', code: 'session_active_turn' } }); };
      const busy = await del('/bots/default/hermes/api/sessions/s1');
      expect(busy.status).toBe(409);
      expect(await busy.json()).toEqual({ error: { message: 'busy', code: 'session_active_turn' } });
      expect((db.prepare(`SELECT status FROM inbox_items WHERE id = 'i1'`).get() as { status: string }).status).toBe('pending');

      handler = (_req, res) => { json(res, 200, { object: 'hermes.session.deleted', id: 's1', deleted: true }); };
      const ok = await del('/bots/default/hermes/api/sessions/s1');
      expect(ok.status).toBe(200);
      expect(await ok.json()).toEqual({ object: 'hermes.session.deleted', id: 's1', deleted: true });
      expect(db.prepare(`SELECT id, status FROM inbox_items ORDER BY id`).all()).toEqual([
        { id: 'i1', status: 'dismissed' },
        { id: 'i2', status: 'pending' },
      ]);
      expect(seen.map((s) => [s.method, s.path])).toEqual([['DELETE', '/api/sessions/s1'], ['DELETE', '/api/sessions/s1']]);
      const changed = db.prepare(`SELECT kind, payload AS data FROM events WHERE kind = 'inbox.changed'`).all() as { kind: string; data: string }[];
      expect(changed).toHaveLength(1);
      expect(JSON.parse(changed[0]?.data ?? '{}')).toMatchObject({ sessionId: 's1' });
    });
  });

  describe('stop and steer', () => {
    beforeEach(async () => { await start(); });

    it('sends a chat turn\'s local key to Hermes as its Hermes run ID; 409 run_not_started before Hermes named one', async () => {
      const ins = db.prepare(`INSERT INTO runs (run_id, hermes_run_id, bot_id, session_id, origin, status, created_at) VALUES (?, ?, 'default', 's1', 'chat', 'running', 1)`);
      ins.run('chat:s1:u1', 'run_abc');
      ins.run('chat:s1:u2', null);
      handler = (_req, res) => { json(res, 200, { run_id: 'run_abc', status: 'stopping' }); };
      const stop = await post(`/bots/default/hermes/v1/runs/${encodeURIComponent('chat:s1:u1')}/stop`, {});
      expect(stop.status).toBe(200);
      expect(await stop.json()).toEqual({ run_id: 'run_abc', status: 'stopping' });
      handler = (_req, res) => { json(res, 200, { object: 'hermes.run.steer', run_id: 'run_abc', accepted: true }); };
      expect((await post('/bots/default/hermes/v1/runs/run_abc/steer', { input: 'shorter please' })).status).toBe(200);
      const early = await post(`/bots/default/hermes/v1/runs/${encodeURIComponent('chat:s1:u2')}/stop`, {});
      expect(early.status).toBe(409);
      expect(((await early.json()) as { code: string }).code).toBe('run_not_started');
      expect(seen.map((s) => [s.path, s.body])).toEqual([
        ['/v1/runs/run_abc/stop', '{}'],
        ['/v1/runs/run_abc/steer', '{"input":"shorter please"}'],
      ]);
    });

    it('relays Hermes refusing a steer (409)', async () => {
      handler = (_req, res) => { json(res, 409, { error: { message: 'not running', code: 'steer_not_accepted' } }); };
      const res = await post('/bots/default/hermes/v1/runs/run_x/steer', { input: 'x' });
      expect(res.status).toBe(409);
    });
  });

  describe('runs', () => {
    beforeEach(async () => { await start(); });

    it('de-duplicates POST v1/runs on Idempotency-Key: the same run, Hermes called once', async () => {
      handler = (req, res) => {
        if (req.method === 'POST' && req.url === '/v1/runs') json(res, 202, { run_id: 'run_1', status: 'started' });
        else if (req.url?.endsWith('/events') === true) res.writeHead(200, { 'content-type': 'text/event-stream' }).flushHeaders();
        else json(res, 404, {});
      };
      const h = { 'idempotency-key': 'key-abc', 'x-hermes-session-id': 'sess-1' };
      const first = await post('/bots/default/hermes/v1/runs', { input: 'hi' }, h);
      expect(first.status).toBe(202);
      expect(((await first.json()) as { run_id: string }).run_id).toBe('run_1');
      const second = await post('/bots/default/hermes/v1/runs', { input: 'hi' }, h);
      expect(second.status).toBe(202);
      expect(second.headers.get('idempotent-replayed')).toBe('true');
      expect(((await second.json()) as { run_id: string }).run_id).toBe('run_1');

      expect(seen.filter((s) => s.method === 'POST')).toHaveLength(1);
      expect(seen.find((s) => s.method === 'POST')?.headers['idempotency-key']).toBe('key-abc');
      const row = db.prepare(`SELECT run_id, session_id, origin, idempotency_key FROM runs`).all();
      expect(row).toEqual([{ run_id: 'run_1', session_id: 'sess-1', origin: 'run', idempotency_key: 'key-abc' }]);
    });

    it('sends a chat\'s own model and effort with a run in that chat; what the request says wins', async () => {
      handler = (req, res) => {
        if (req.method === 'POST' && req.url === '/v1/runs') json(res, 202, { run_id: `run_${String(seen.length)}`, status: 'started' });
        else if (req.url?.endsWith('/events') === true) res.writeHead(200, { 'content-type': 'text/event-stream' }).flushHeaders();
        else json(res, 404, {});
      };
      db.prepare(`INSERT INTO chat_settings (bot_id, session_id, provider, model, reasoning_effort, locked, updated_at) VALUES ('default', 'sess-m', 'openrouter', 'deep/model', 'high', 1, 0)`).run();
      await (await post('/bots/default/hermes/v1/runs', { input: 'hi' }, { 'x-hermes-session-id': 'sess-m' })).text();
      await (await post('/bots/default/hermes/v1/runs', { input: 'hi', model: 'other/model' }, { 'x-hermes-session-id': 'sess-m' })).text();
      await (await post('/bots/default/hermes/v1/runs', { input: 'hi' }, { 'x-hermes-session-id': 'sess-other' })).text();
      const bodies = seen.filter((s) => s.method === 'POST').map((s) => JSON.parse(s.body) as Record<string, unknown>);
      expect(bodies[0]).toEqual({ input: 'hi', model: 'deep/model', provider: 'openrouter', model_options: { reasoning_effort: 'high' } });
      expect(bodies[1]).toEqual({ input: 'hi', model: 'other/model', model_options: { reasoning_effort: 'high' } });
      expect(bodies[2]).toEqual({ input: 'hi' });
    });

    it('de-duplicates concurrent requests with the same key', async () => {
      let n = 0;
      handler = (req, res) => {
        if (req.method === 'POST' && req.url === '/v1/runs') {
          n++;
          setTimeout(() => { json(res, 202, { run_id: `run_${String(n)}` }); }, 100);
        } else if (req.url?.endsWith('/events') === true) res.writeHead(200, { 'content-type': 'text/event-stream' }).flushHeaders();
        else json(res, 404, {});
      };
      const h = { 'idempotency-key': 'key-race' };
      const rs = await Promise.all([post('/bots/default/hermes/v1/runs', {}, h), post('/bots/default/hermes/v1/runs', {}, h)]);
      const ids = await Promise.all(rs.map(async (r) => ((await r.json()) as { run_id: string }).run_id));
      expect(ids).toEqual(['run_1', 'run_1']);
      expect(n).toBe(1);
    });

    it('rejects a key used for another bot with 409', async () => {
      handler = (req, res) => {
        if (req.method === 'POST') json(res, 202, { run_id: 'run_x' });
        else res.writeHead(200, { 'content-type': 'text/event-stream' }).flushHeaders();
      };
      const h = { 'idempotency-key': 'shared' };
      expect((await post('/bots/default/hermes/v1/runs', {}, h)).status).toBe(202);
      const other = await post('/bots/research/hermes/v1/runs', {}, h);
      expect(other.status).toBe(409);
      expect(((await other.json()) as { code: string }).code).toBe('idempotency_key_conflict');
    });

    it('passes Hermes 429 and 503 through with Retry-After, and records no run', async () => {
      handler = (_req, res) => { json(res, 429, { error: 'max_concurrent_runs' }, { 'retry-after': '7' }); };
      const busy = await post('/bots/default/hermes/v1/runs', { input: 'x' });
      expect(busy.status).toBe(429);
      expect(busy.headers.get('retry-after')).toBe('7');
      expect(await busy.json()).toEqual({ error: 'max_concurrent_runs' });
      handler = (_req, res) => { json(res, 503, { error: 'draining' }, { 'retry-after': '12' }); };
      const down = await get('/bots/default/hermes/v1/models');
      expect(down.status).toBe(503);
      expect(down.headers.get('retry-after')).toBe('12');
      expect(db.prepare(`SELECT count(*) AS n FROM runs`).get()).toEqual({ n: 0 });
    });

    it('serves run events from the RunHub, 404 for a run it does not know', async () => {
      handler = (req, res) => {
        if (req.method === 'POST') json(res, 202, { run_id: 'run_ev' });
        else if (req.url?.endsWith('/events') === true) {
          res.writeHead(200, { 'content-type': 'text/event-stream' });
          res.write('id: u1\nevent: tool.started\ndata: {"run_id":"run_ev"}\n\n');
          res.write('id: u2\nevent: run.completed\ndata: {"run_id":"run_ev"}\n\n');
          res.end();
        } else json(res, 404, {});
      };
      await post('/bots/default/hermes/v1/runs', {});
      await until(() => events.some((e) => e.event === 'run.completed'));
      const res = await get('/bots/default/hermes/v1/runs/run_ev/events');
      expect(res.status).toBe(200);
      expect(res.headers.get('x-accel-buffering')).toBe('no');
      const text = await res.text();
      expect(text).toContain('id: 1\nevent: tool.started');
      expect(text).toContain('id: 2\nevent: run.completed');
      expect((await get('/bots/default/hermes/v1/runs/nope/events')).status).toBe(404);
    });
  });

  describe('chat stream', () => {
    beforeEach(async () => { await start(); });

    const chatPath = '/bots/default/hermes/api/sessions/sess-1/chat/stream';
    const sse = (event: string, data: unknown): string => `event: ${event}\ndata: ${JSON.stringify(data)}\n\n`;
    const row = (): { status: string; origin: string; run_id: string; hermes_run_id: string | null } | undefined =>
      db.prepare(`SELECT status, origin, run_id, hermes_run_id FROM runs`).get() as never;

    it('hands messages the bot sent on its own to Hermes with the next turn, once', async () => {
      handler = (_req, res) => {
        res.writeHead(200, { 'content-type': 'text/event-stream' });
        res.end(sse('run.completed', { run_id: 'hr_ctx' }));
      };
      const brief = app.core.messages.add('default', 'Brief: rain at 4pm');
      app.core.messages.add('research', 'not this bot');
      await (await post(chatPath, { message: 'move my run?' })).text();
      await (await post(chatPath, { message: 'thanks' })).text();
      const sent = seen.map((s) => (JSON.parse(s.body) as { message: string }).message);
      expect(sent[0]).toBe(`[You sent me this message on your own at ${new Date(brief.createdAt).toISOString()}:]\nBrief: rain at 4pm\n\n[My reply:]\nmove my run?`);
      expect(sent[1]).toBe('thanks');
    });

    it('sends the chat\'s reasoning effort with each turn, not its model (that is the session\'s lock in Hermes)', async () => {
      handler = (_req, res) => {
        res.writeHead(200, { 'content-type': 'text/event-stream' });
        res.end(sse('run.completed', { run_id: 'hr_eff' }));
      };
      db.prepare(`INSERT INTO chat_settings (bot_id, session_id, provider, model, reasoning_effort, locked, updated_at) VALUES ('default', 'sess-1', 'openrouter', 'deep/model', 'none', 1, 0)`).run();
      await (await post(chatPath, { message: 'think less' })).text();
      expect(JSON.parse(seen.at(-1)?.body ?? '{}')).toEqual({ message: 'think less', model_options: { reasoning_effort: 'none' } });
    });

    it('passes a message with images (text and image_url parts, over 1 MB) and puts the context in its text part', async () => {
      handler = (_req, res) => {
        res.writeHead(200, { 'content-type': 'text/event-stream' });
        res.end(sse('run.completed', { run_id: 'hr_img' }));
      };
      const image = { type: 'image_url', image_url: { url: `data:image/jpeg;base64,${'A'.repeat(2_000_000)}` } };
      const res = await post(chatPath, { message: [{ type: 'text', text: 'what is this?' }, image] });
      expect(res.status).toBe(200);
      await res.text();
      app.core.messages.add('default', 'Brief');
      await (await post(chatPath, { message: [image] })).text();
      const sent = seen.filter((x) => x.path.endsWith('/chat/stream')).map((x) => (JSON.parse(x.body) as { message: { type: string; text?: string }[] }).message);
      expect(sent[0]?.[0]).toEqual({ type: 'text', text: 'what is this?' });
      expect(sent[0]?.[1]).toEqual(image);
      // An image-only message gets a text part in front for the context.
      expect(sent[1]?.[0]?.type).toBe('text');
      expect(sent[1]?.[0]?.text).toContain('Brief\n\n[My reply:]\n');
      expect(sent[1]?.[1]).toEqual(image);
    });

    it('refuses a content part Hermes would refuse (a file part) before calling it', async () => {
      handler = (_req, res) => { json(res, 500, {}); };
      const before = seen.length;
      const res = await post(chatPath, { message: [{ type: 'file', file: { file_data: 'x' } }] });
      expect(res.status).toBe(400);
      expect(seen.length).toBe(before);
    });

    it('keeps the messages for the next turn when Hermes refuses this one', async () => {
      handler = (_req, res) => { json(res, 503, { error: 'busy' }); };
      app.core.messages.add('default', 'Brief');
      await (await post(chatPath, { message: 'hi' })).text();
      expect(app.core.messages.unattached('default').map((m) => m.body)).toEqual(['Brief']);
    });

    it('relays the first chunk before the upstream ends, with X-Companion-Run-Id', async () => {
      let release!: () => void;
      const gate = new Promise<void>((r) => { release = r; });
      let upstreamEnded = false;
      handler = (_req, res) => {
        res.writeHead(200, { 'content-type': 'text/event-stream' });
        res.write(sse('run.started', { run_id: 'hr_1' }));
        void gate.then(() => {
          res.write(sse('run.completed', { run_id: 'hr_1' }));
          upstreamEnded = true;
          res.end();
        });
      };
      const res = await post(chatPath, { message: 'hello' });
      expect(res.status).toBe(200);
      expect(res.headers.get('content-type')).toContain('text/event-stream');
      expect(res.headers.get('x-accel-buffering')).toBe('no');
      expect(res.headers.get('x-companion-run-id')).toBe('hr_1');
      const reader = res.body?.getReader();
      const first = await reader?.read();
      expect(new TextDecoder().decode(first?.value as Uint8Array)).toContain('event: run.started');
      expect(upstreamEnded).toBe(false);
      release();
      let rest = '';
      for (;;) {
        const r = await reader?.read();
        if (r === undefined || r.done) break;
        rest += new TextDecoder().decode(r.value as Uint8Array);
      }
      expect(rest).toContain('run.completed');
      await until(() => row()?.status === 'completed');
      expect(row()).toMatchObject({ origin: 'chat', run_id: 'hr_1', hermes_run_id: 'hr_1' });
    });

    it('uses the local key chat:<sid>:<uuid> when the stream has no run id, and keeps draining after the phone leaves', async () => {
      let finish!: () => void;
      const gate = new Promise<void>((r) => { finish = r; });
      handler = (_req, res) => {
        res.writeHead(200, { 'content-type': 'text/event-stream' });
        res.write(sse('message.delta', { text: 'a' }));
        void gate.then(() => {
          res.write(sse('run.completed', {}));
          res.end();
        });
      };
      const ac = new AbortController();
      const res = await fetch(`${base}${chatPath}`, { method: 'POST', headers: { ...auth, 'content-type': 'application/json' }, body: '{"message":"x"}', signal: ac.signal });
      const id = res.headers.get('x-companion-run-id') ?? '';
      expect(id).toMatch(/^chat:sess-1:[0-9a-f-]{36}$/);
      await res.body?.getReader().read();
      ac.abort();
      await sleep(50);
      expect(row()?.status).toBe('running');
      finish();
      await until(() => row()?.status === 'completed');
      expect(row()?.hermes_run_id).toBeNull();
      expect(events.map((e) => e.event)).toEqual(['message.delta', 'run.completed']);
      expect(events.every((e) => e.runId === id && e.origin === 'chat')).toBe(true);
    });

    it('sends headers after the wait when the first event is slow', async () => {
      handler = (_req, res) => {
        res.writeHead(200, { 'content-type': 'text/event-stream' });
        res.write(': keepalive\n\n');
        setTimeout(() => { res.write(sse('run.completed', {})); res.end(); }, 400);
      };
      const t0 = Date.now();
      const res = await post(chatPath, { message: 'x' });
      expect(Date.now() - t0).toBeLessThan(380);
      expect(res.headers.get('x-companion-run-id')).toMatch(/^chat:/);
      await res.text();
    });

    it('ends a stopped turn as stopped, not failed (run.cancelled)', async () => {
      handler = (_req, res) => {
        res.writeHead(200, { 'content-type': 'text/event-stream' });
        res.write(sse('run.started', { run_id: 'hr_stop' }));
        res.write(sse('assistant.delta', { delta: 'par' }));
        res.write(sse('assistant.completed', { content: 'par', interrupted: true, completed: false }));
        res.write(sse('run.cancelled', { run_id: 'hr_stop', interrupted: true }));
        res.write(sse('done', {}));
        res.end();
      };
      await (await post(chatPath, { message: 'x' })).text();
      await until(() => row()?.status === 'stopped');
      expect(events.some((e) => e.event === 'run.failed')).toBe(false);
      expect(events.map((e) => e.event)).toContain('run.cancelled');
    });

    it('fails the turn on an error event (reason error)', async () => {
      handler = (_req, res) => {
        res.writeHead(200, { 'content-type': 'text/event-stream' });
        res.write(sse('message.delta', { text: 'a' }));
        res.write(sse('error', { message: 'boom' }));
        res.end();
      };
      await (await post(chatPath, { message: 'x' })).text();
      await until(() => row()?.status === 'failed');
      const failed = events.find((e) => e.event === 'run.failed');
      expect(JSON.parse(failed?.data ?? '{}')).toMatchObject({ status: 'failed', reason: 'error', error: { message: 'boom' } });
      expect(events.map((e) => e.event)).toEqual(['message.delta', 'error', 'run.failed']);
    });

    it("fails the turn on Hermes's run.failed (a turn that ended unfinished), without its transcript", async () => {
      handler = (_req, res) => {
        res.writeHead(200, { 'content-type': 'text/event-stream' });
        res.write(sse('run.started', { run_id: 'hr_f' }));
        res.write(sse('assistant.completed', { content: 'half', partial: true }));
        res.write(sse('run.failed', { run_id: 'hr_f', completed: false, partial: true, turn_exit_reason: 'max_iterations', messages: [{ role: 'user', content: 'x' }], usage: { total_tokens: 3 } }));
        res.write(sse('done', {}));
        res.end();
      };
      await (await post(chatPath, { message: 'x' })).text();
      await until(() => row()?.status === 'failed');
      const failed = events.filter((e) => e.event === 'run.failed');
      expect(failed).toHaveLength(1);
      const data = JSON.parse(failed[0]?.data ?? '{}') as { reason: string; error: Record<string, unknown> };
      expect(data).toMatchObject({ status: 'failed', reason: 'error', error: { turn_exit_reason: 'max_iterations', partial: true } });
      expect(data.error.messages).toBeUndefined();
      expect(data.error.usage).toBeUndefined();
    });

    it('fails the turn on a non-2xx status (reason http_500) and relays that status', async () => {
      handler = (_req, res) => { json(res, 500, { error: 'internal' }); };
      const res = await post(chatPath, { message: 'x' });
      expect(res.status).toBe(500);
      expect(res.headers.get('x-companion-run-id')).toMatch(/^chat:sess-1:/);
      await res.text();
      expect(row()?.status).toBe('failed');
      expect(JSON.parse(events.find((e) => e.event === 'run.failed')?.data ?? '{}')).toMatchObject({ reason: 'http_500' });
    });

    it('fails the turn when the stream ends without run.completed (reason stream_ended)', async () => {
      handler = (_req, res) => {
        res.writeHead(200, { 'content-type': 'text/event-stream' });
        res.write(sse('message.delta', { text: 'a' }));
        res.end();
      };
      await (await post(chatPath, { message: 'x' })).text();
      await until(() => row()?.status === 'failed');
      expect(JSON.parse(events.find((e) => e.event === 'run.failed')?.data ?? '{}')).toMatchObject({ reason: 'stream_ended' });
    });

    it('fails the turn when Hermes drops the connection mid-stream', async () => {
      handler = (_req, res) => {
        res.writeHead(200, { 'content-type': 'text/event-stream' });
        res.write(sse('message.delta', { text: 'a' }));
        setTimeout(() => { res.destroy(); }, 50);
      };
      await (await post(chatPath, { message: 'x' })).text().catch(() => '');
      await until(() => row()?.status === 'failed');
      expect(JSON.parse(events.find((e) => e.event === 'run.failed')?.data ?? '{}')).toMatchObject({ reason: 'stream_ended' });
    });
  });

  describe('chat stream under chatTransport=runs', () => {
    beforeEach(async () => { await start({ chatApprovals: 'none', runsHonourSessionId: true }); });

    it('is refused with 409 use_runs and never reaches Hermes', async () => {
      handler = (_req, res) => { json(res, 200, {}); };
      const res = await post('/bots/default/hermes/api/sessions/s1/chat/stream', { message: 'x' });
      expect(res.status).toBe(409);
      expect(((await res.json()) as { code: string }).code).toBe('use_runs');
      expect(seen).toHaveLength(0);
      expect(db.prepare(`SELECT count(*) AS n FROM runs`).get()).toEqual({ n: 0 });
    });
  });
});
