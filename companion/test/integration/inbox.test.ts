import { createServer, type IncomingMessage, type Server, type ServerResponse } from 'node:http';
import type { AddressInfo } from 'node:net';
import { mkdtempSync, rmSync, writeFileSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
import type { FastifyInstance } from 'fastify';
import { afterAll, afterEach, beforeAll, beforeEach, describe, expect, it } from 'vitest';
import { buildApp } from '../../src/app.ts';
import { loadConfig } from '../../src/config.ts';
import { openDb, type Db } from '../../src/db/db.ts';
import { HermesGate } from '../../src/hermes/gate.ts';
import { ProfileStore } from '../../src/hermes/profiles.ts';
import { loadTested } from '../../src/hermes/tested.ts';
import { InboxService } from '../../src/inbox/service.ts';
import { RunHub } from '../../src/runs/hub.ts';
import { pairedDevice } from '../support/devices.ts';

interface Seen {
  method: string;
  path: string;
  body: string;
}

const sleep = (ms: number): Promise<void> => new Promise((r) => setTimeout(r, ms));

/** Reads an SSE response until `done(text)` or the timeout. */
async function readSse(res: Response, done: (text: string) => boolean, ms = 3000): Promise<string> {
  const reader = (res.body as ReadableStream<Uint8Array>).getReader();
  const dec = new TextDecoder();
  let text = '';
  const end = Date.now() + ms;
  let pending = reader.read();
  while (!done(text) && Date.now() < end) {
    const r = await Promise.race([pending, sleep(100).then(() => null)]);
    if (r === null) continue; // keep the same read: a new one would swallow a chunk
    if (r.done) break;
    text += dec.decode(r.value, { stream: true });
    pending = reader.read();
  }
  await reader.cancel().catch(() => undefined);
  return text;
}

describe('inbox, resolve and /events over HTTP', () => {
  let dir: string;
  let db: Db;
  let app: FastifyInstance;
  let base: string;
  let stub: Server;
  let stubUrl: string;
  let seen: Seen[];
  let stubStatus: number;
  let inbox: InboxService;
  let gate: HermesGate;
  let admin: { authorization: string };

  beforeAll(async () => {
    dir = mkdtempSync(join(tmpdir(), 'inbox-mount-'));
    stub = createServer((req: IncomingMessage, res: ServerResponse) => {
      const chunks: Buffer[] = [];
      req.on('data', (c: Buffer) => chunks.push(c));
      req.on('end', () => {
        const path = req.url ?? '';
        if (path === '/health') {
          res.writeHead(200, { 'content-type': 'application/json' });
          res.end(JSON.stringify({ status: 'ok', version: '1.0.3' }));
          return;
        }
        seen.push({ method: req.method ?? '', path, body: Buffer.concat(chunks).toString('utf8') });
        res.writeHead(stubStatus, { 'content-type': 'application/json' });
        res.end('{}');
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

  beforeEach(async () => {
    writeFileSync(join(dir, '.env'), 'API_SERVER_KEY=key-default\n');
    seen = [];
    stubStatus = 200;
    const config = loadConfig({ HERMES_URL: stubUrl, HERMES_DATA_DIR: dir, MIN_APP_VERSION: '0.1.0' });
    const profiles = new ProfileStore(dir, { minReloadIntervalMs: 0 });
    const tested = loadTested();
    gate = new HermesGate({ hermesUrl: stubUrl, tested, allowUntested: false, defaultKey: () => profiles.keyFor('default'), onOutOfRange: () => undefined });
    db = openDb(':memory:');
    inbox = new InboxService({ db, hermesUrl: stubUrl, profiles, tested });
    const runs = new RunHub({ db, hermesUrl: stubUrl, profiles, onEvent: inbox.onEvent });
    app = await buildApp({ config, db, hermes: { tested, profiles, gate }, runs, inbox });
    await app.listen({ host: '127.0.0.1', port: 0 });
    base = `http://127.0.0.1:${String((app.server.address() as AddressInfo).port)}`;
    await gate.check();
    admin = pairedDevice(db);
    db.prepare(`INSERT INTO runs (run_id, hermes_run_id, bot_id, session_id, origin, status, created_at) VALUES ('r1', 'r1', 'default', 's1', 'run', 'running', 1)`).run();
  });
  afterEach(async () => {
    gate.stop();
    await app.close();
    db.close();
  });

  const raise = (prompt = 'p1', extra: Record<string, unknown> = {}): void => {
    inbox.onEvent({ botId: 'default', runId: 'r1', origin: 'run', seq: 1, event: 'approval.request', data: JSON.stringify({ command: 'ls', prompt_id: prompt, execution_generation: 1, ...extra }) });
  };
  const api = (path: string, init: RequestInit = {}, auth = admin): Promise<Response> =>
    fetch(`${base}${path}`, { ...init, headers: { ...auth, 'content-type': 'application/json', ...(init.headers as Record<string, string> | undefined) } });

  it('lists the inbox (pending by default), as the contract InboxItem, without internals', async () => {
    raise();
    const res = await api('/inbox');
    expect(res.status).toBe(200);
    const items = (await res.json()) as Record<string, unknown>[];
    expect(items).toHaveLength(1);
    expect(items[0]).toMatchObject({ kind: 'approval', status: 'pending', answerable: true, risk: 'low', runId: 'r1', sessionId: 's1', promptId: 'p1', summary: 'ls', botId: 'default' });
    expect(items[0]).not.toHaveProperty('answerRoute');
    expect(items[0]).not.toHaveProperty('executionGeneration');
    expect(((await (await api('/inbox?status=resolved')).json()) as unknown[]).length).toBe(0);
    expect((await api('/inbox?status=bogus')).status).toBe(400);
  });

  it('needs a token with scope chat', async () => {
    expect((await fetch(`${base}/inbox`)).status).toBe(401);
  });

  it('resolve: calls Hermes on the item route, answers with the resolved item', async () => {
    raise();
    const id = ((await (await api('/inbox')).json()) as { id: string }[])[0]?.id ?? '';
    const res = await api(`/inbox/${id}/resolve`, { method: 'POST', body: JSON.stringify({ choice: 'once' }) });
    expect(res.status).toBe(200);
    expect(await res.json()).toMatchObject({ id, status: 'resolved', resolution: { choice: 'once' } });
    expect(seen).toHaveLength(1);
    expect(seen[0]).toMatchObject({ method: 'POST', path: '/v1/runs/r1/approval' });
    expect(JSON.parse(seen[0]?.body ?? '')).toEqual({ choice: 'once', request_id: 'p1', execution_generation: 1 });
    // a second press: 409 problem+json, no second call
    const again = await api(`/inbox/${id}/resolve`, { method: 'POST', body: JSON.stringify({ choice: 'deny' }) });
    expect(again.status).toBe(409);
    expect(again.headers.get('content-type')).toContain('application/problem+json');
    expect(((await again.json()) as { code: string }).code).toBe('already_resolved');
    expect(seen).toHaveLength(1);
  });

  it('resolve: Hermes 409 → 409 already_resolved and the item is superseded', async () => {
    raise();
    const id = ((await (await api('/inbox')).json()) as { id: string }[])[0]?.id ?? '';
    stubStatus = 409;
    const res = await api(`/inbox/${id}/resolve`, { method: 'POST', body: JSON.stringify({ choice: 'once' }) });
    expect(res.status).toBe(409);
    expect(inbox.store.get(id)?.status).toBe('superseded');
  });

  it('resolve: 404 for an unknown item, 400 for a bad body, 403 without approve (but dismiss of a failure works)', async () => {
    raise();
    const id = ((await (await api('/inbox')).json()) as { id: string }[])[0]?.id ?? '';
    expect((await api('/inbox/nope/resolve', { method: 'POST', body: JSON.stringify({ choice: 'once' }) })).status).toBe(404);
    expect((await api(`/inbox/${id}/resolve`, { method: 'POST', body: JSON.stringify({}) })).status).toBe(400);
    expect((await api(`/inbox/${id}/resolve`, { method: 'POST', body: JSON.stringify({ choice: 'maybe' }) })).status).toBe(400);
    expect((await api(`/inbox/${id}/resolve`, { method: 'POST', body: JSON.stringify({ choice: 'once', answer: 'x' }) })).status).toBe(400);
    const chatOnly = pairedDevice(db, ['chat']);
    const denied = await api(`/inbox/${id}/resolve`, { method: 'POST', body: JSON.stringify({ choice: 'once' }) }, chatOnly);
    expect(denied.status).toBe(403);
    expect(seen).toHaveLength(0);

    inbox.onEvent({ botId: 'default', runId: 'r1', origin: 'run', seq: 2, event: 'run.failed', data: '{"error":"boom"}' });
    const failure = ((await (await api('/inbox')).json()) as { id: string; kind: string }[]).find((i) => i.kind === 'failure');
    const dismissed = await api(`/inbox/${failure?.id ?? ''}/resolve`, { method: 'POST', body: JSON.stringify({ dismiss: true }) }, chatOnly);
    expect(dismissed.status).toBe(200);
    expect(((await dismissed.json()) as { status: string }).status).toBe('dismissed');
  });

  it('resolve: 422 for an item without an answer route', async () => {
    db.prepare(`INSERT INTO runs (run_id, bot_id, session_id, origin, status, created_at) VALUES ('chat:s1:u', 'default', 's1', 'chat', 'running', 1)`).run();
    inbox.onEvent({ botId: 'default', runId: 'chat:s1:u', origin: 'chat', seq: null, event: 'approval.request', data: '{"command":"ls","prompt_id":"q"}' });
    // chatApprovals=run (default tested.json) and no Hermes run id on the turn: nothing can answer it
    const item = ((await (await api('/inbox')).json()) as { id: string; answerable: boolean }[])[0];
    expect(item?.answerable).toBe(false);
    const res = await api(`/inbox/${item?.id ?? ''}/resolve`, { method: 'POST', body: JSON.stringify({ choice: 'once' }) });
    expect(res.status).toBe(422);
    expect(((await res.json()) as { code: string }).code).toBe('unanswerable');
    expect(seen).toHaveLength(0);
  });

  it('retry: 409 not_expired on a pending item; needs scope approve', async () => {
    raise();
    const id = ((await (await api('/inbox')).json()) as { id: string }[])[0]?.id ?? '';
    const res = await api(`/inbox/${id}/retry`, { method: 'POST', body: '{}' });
    expect(res.status).toBe(409);
    expect(((await res.json()) as { code: string }).code).toBe('not_expired');
    expect((await api(`/inbox/${id}/retry`, { method: 'POST', body: '{}' }, pairedDevice(db, ['chat']))).status).toBe(403);
  });

  describe('GET /events', () => {
    it('streams persisted events live with id: <seq>, and does not carry token deltas', async () => {
      const res = await api('/events', { headers: { accept: 'text/event-stream' } });
      expect(res.status).toBe(200);
      expect(res.headers.get('content-type')).toContain('text/event-stream');
      setTimeout(() => {
        inbox.onEvent({ botId: 'default', runId: 'r1', origin: 'run', seq: 1, event: 'message.delta', data: '{"delta":"hi"}' });
        raise();
      }, 100);
      const text = await readSse(res, (t) => t.includes('inbox.changed'));
      expect(text).toContain(': connected');
      expect(text).not.toContain('delta');
      expect(text).toMatch(/id: 1\nevent: approval\.requested\ndata: \{"seq":1,"kind":"approval\.requested","botId":"default","runId":"r1"/);
      expect(text).toMatch(/id: 2\nevent: inbox\.changed/);
    });

    it('replays after Last-Event-ID and sends reset for a pruned or unknown one', async () => {
      raise('a');
      raise('b');
      let text = await readSse(await api('/events', { headers: { 'last-event-id': '2' } }), (t) => t.includes('id: 4'));
      expect(text).toMatch(/id: 3\nevent: approval\.requested/);
      expect(text).toMatch(/id: 4\nevent: inbox\.changed/);
      expect(text).not.toMatch(/id: 2\n/);
      text = await readSse(await api('/events', { headers: { 'last-event-id': '999' } }), (t) => t.includes('reset'));
      expect(text).toMatch(/id: 4\nevent: reset\ndata: \{\}/);
    });

    it('sends a ping comment on its interval', async () => {
      const ping = makePing();
      const res = await ping.open();
      const text = await readSse(res, (t) => t.includes(': ping'), 2000);
      expect(text).toContain(': ping');
      await ping.close();
    });

    it('delivers device.revoked to the revoked device only, then closes its stream', async () => {
      const phone = pairedDevice(db, ['chat']);
      const bystander = pairedDevice(db, ['chat']);
      // devices are listed oldest first: admin, phone, bystander
      const phoneId = app.core.devices.list()[1]?.id ?? '';
      expect(phoneId).not.toBe('');
      const [mine, other] = await Promise.all([api('/events', {}, phone), api('/events', {}, bystander)]);
      const first = readSse(mine, (t) => t.includes('device.revoked'), 2500);
      const second = readSse(other, (t) => t.includes('device.revoked'), 800);
      await sleep(100);
      const del = await fetch(`${base}/devices/${phoneId}`, { method: 'DELETE', headers: admin });
      expect(del.status).toBe(204);
      const [a, b] = await Promise.all([first, second]);
      const got = [a, b].filter((t) => t.includes('device.revoked'));
      expect(got).toHaveLength(1);
      expect(got[0]).toContain(`"deviceId":"${phoneId}"`);
    });
  });

  function makePing(): { open: () => Promise<Response>; close: () => Promise<void> } {
    // A second app with a 50 ms keep-alive, on the same database.
    let second: FastifyInstance | undefined;
    return {
      open: async () => {
        const handlers = await import('../../src/inbox/handlers.ts');
        const { makeHandlers } = await import('../../src/http/handlers.ts');
        const core = app.core;
        second = await buildApp({
          config: loadConfig({ HERMES_URL: stubUrl, HERMES_DATA_DIR: dir, MIN_APP_VERSION: '0.1.0' }),
          db,
          hermes: { tested: core.tested, profiles: core.profiles, gate: core.gate },
          inbox,
          runs: new RunHub({ db, hermesUrl: stubUrl, profiles: core.profiles }),
          handlers: (c) => ({ ...makeHandlers(c), ...handlers.makeInboxHandlers({ inbox, streams: c.streams, gate: c.gate, tested: c.tested, pingMs: 50 }) }),
        });
        await second.listen({ host: '127.0.0.1', port: 0 });
        const url = `http://127.0.0.1:${String((second.server.address() as AddressInfo).port)}`;
        return fetch(`${url}/events`, { headers: admin });
      },
      close: async () => { await second?.close(); },
    };
  }
});
