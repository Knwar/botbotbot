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
import { loadTested, type TestedHermes } from '../../src/hermes/tested.ts';
import { InboxService } from '../../src/inbox/service.ts';
import type { PushPayload, PushProvider, PushRegistration } from '../../src/push/provider.ts';
import { RunHub } from '../../src/runs/hub.ts';

/**
 * C7 over the real inbox (C6): a new item is pushed with tokens, a press
 * resolves it through the one resolver, and the Hermes-shaped answer routes
 * go through the same resolver. Hermes is a local stub.
 */

const TOPIC = 'https://box.tail1234.ts.net:8443/upAbCdEf123';

class Recording implements PushProvider {
  sent: { reg: PushRegistration; payload: PushPayload }[] = [];
  send(reg: PushRegistration, payload: PushPayload): Promise<void> {
    this.sent.push({ reg, payload });
    return Promise.resolve();
  }
}

const SESSION_MODE: TestedHermes = {
  ...loadTested(),
  chatApprovals: 'session',
  chatApprovalPath: 'api/sessions/{sid}/approval',
  chatClarifyPath: 'api/sessions/{sid}/clarify',
};

describe('push, actions and Hermes-shaped answers over the real inbox', () => {
  let dir: string;
  let stub: Server;
  let stubUrl: string;
  let calls: { method: string; path: string; body: Record<string, unknown> }[];
  let db: Db;
  let app: FastifyInstance;
  let inbox: InboxService;
  let gate: HermesGate;
  let provider: Recording;

  beforeAll(async () => {
    dir = mkdtempSync(join(tmpdir(), 'push-inbox-'));
    writeFileSync(join(dir, '.env'), 'API_SERVER_KEY=key-default\n');
    stub = createServer((req: IncomingMessage, res: ServerResponse) => {
      const chunks: Buffer[] = [];
      req.on('data', (c: Buffer) => chunks.push(c));
      req.on('end', () => {
        const path = req.url ?? '';
        res.writeHead(200, { 'content-type': 'application/json' });
        if (path === '/health') {
          res.end(JSON.stringify({ status: 'ok', version: '1.0.3' }));
          return;
        }
        const text = Buffer.concat(chunks).toString('utf8');
        calls.push({ method: req.method ?? '', path, body: text === '' ? {} : (JSON.parse(text) as Record<string, unknown>) });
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

  const start = async (tested: TestedHermes): Promise<void> => {
    calls = [];
    provider = new Recording();
    const config = loadConfig({ HERMES_URL: stubUrl, HERMES_DATA_DIR: dir, MIN_APP_VERSION: '0.1.0', NTFY_PUBLIC_URL: 'https://box.tail1234.ts.net:8443' });
    const profiles = new ProfileStore(dir, { minReloadIntervalMs: 0 });
    gate = new HermesGate({ hermesUrl: stubUrl, tested, allowUntested: false, defaultKey: () => profiles.keyFor('default'), onOutOfRange: () => undefined });
    db = openDb(':memory:');
    inbox = new InboxService({ db, hermesUrl: stubUrl, profiles, tested });
    const runs = new RunHub({ db, hermesUrl: stubUrl, profiles, onEvent: inbox.onEvent });
    app = await buildApp({ config, db, hermes: { tested, profiles, gate }, runs, inbox, pushProvider: provider });
    await app.ready();
    await gate.check();
    db.prepare(`INSERT INTO runs (run_id, hermes_run_id, bot_id, session_id, origin, status, created_at) VALUES ('r1', 'r1', 'default', 's1', 'run', 'running', 1)`).run();
  };
  afterEach(async () => {
    gate.stop();
    await app.close();
    db.close();
  });

  const pair = (scopes: ('chat' | 'approve' | 'admin')[] = ['chat', 'approve', 'admin']): { id: string; auth: { authorization: string } } => {
    const { code } = app.core.devices.createPairingCode({ scopes });
    const r = app.core.devices.pair({ code, deviceName: 'phone', platform: 'android' });
    if (!r.ok) throw new Error('pair failed');
    return { id: r.deviceId, auth: { authorization: `Bearer ${r.token}` } };
  };
  const registered = async (): Promise<{ id: string; auth: { authorization: string } }> => {
    const p = pair();
    const res = await app.inject({ method: 'PUT', url: '/push/registration', headers: p.auth, payload: { provider: 'unifiedpush', endpoint: TOPIC } });
    expect(res.statusCode).toBe(204);
    return p;
  };
  const raise = (prompt = 'p1', command = 'rm -rf /srv/secret'): void => {
    inbox.onEvent({ botId: 'default', runId: 'r1', origin: 'run', seq: 1, event: 'approval.request', data: JSON.stringify({ command, prompt_id: prompt, execution_generation: 1 }) });
  };
  const waitFor = async (cond: () => boolean): Promise<void> => {
    const end = Date.now() + 2000;
    while (!cond() && Date.now() < end) await new Promise((r) => setTimeout(r, 10));
    expect(cond()).toBe(true);
  };
  const tokenFor = (choice: string): string => {
    const a = provider.sent[0]?.payload.actions?.find((x) => x.choice === choice);
    if (a === undefined) throw new Error(`no ${choice} action pushed`);
    return a.token;
  };
  const press = (token: string) => app.inject({ method: 'POST', url: `/actions/${token}` });

  describe('a new approval is pushed and a button press resolves it', () => {
    beforeEach(async () => { await start(loadTested()); });

    it('Allow once: audit row, item resolved, sibling burned, second press → already_resolved', async () => {
      const phone = await registered();
      raise();
      await waitFor(() => provider.sent.length === 1);

      const payload = provider.sent[0]?.payload;
      expect(payload).toMatchObject({ kind: 'approval', preview: 'Needs your approval' });
      expect(JSON.stringify(payload)).not.toContain('rm -rf');
      const item = app.core.inbox.store.list('pending')[0];
      expect(item?.id).toBe(payload?.inboxItemId);

      const allow = await press(tokenFor('once'));
      expect(allow.statusCode).toBe(200);
      expect(allow.json()).toMatchObject({ outcome: 'applied' });
      expect(calls).toEqual([{ method: 'POST', path: '/v1/runs/r1/approval', body: { choice: 'once', request_id: 'p1', execution_generation: 1 } }]);

      const after = inbox.store.get(item?.id ?? '');
      expect(after).toMatchObject({ status: 'resolved', resolvedByDevice: phone.id, resolution: { choice: 'once' } });
      const audit = db.prepare(`SELECT device_id, action, target FROM audit_log WHERE action = 'approval.resolved'`).all();
      expect(audit).toEqual([{ device_id: phone.id, action: 'approval.resolved', target: item?.id }]);

      // the sibling button, and the same button again: stated outcome, no second call to Hermes
      const deny = await press(tokenFor('deny'));
      expect(deny.statusCode).toBe(200);
      expect(deny.json()).toMatchObject({ outcome: 'already_resolved' });
      expect((await press(tokenFor('once'))).json()).toMatchObject({ outcome: 'already_resolved' });
      expect(calls).toHaveLength(1);
      expect(db.prepare(`SELECT COUNT(*) AS n FROM audit_log WHERE action = 'approval.resolved'`).get()).toEqual({ n: 1 });
    });

    it('Deny goes through the resolver as deny', async () => {
      await registered();
      raise();
      await waitFor(() => provider.sent.length === 1);
      expect((await press(tokenFor('deny'))).json()).toMatchObject({ outcome: 'applied' });
      expect(calls[0]?.body).toMatchObject({ choice: 'deny' });
    });

    it('an item answered in the app first: the notification button says already_resolved', async () => {
      const phone = await registered();
      raise();
      await waitFor(() => provider.sent.length === 1);
      const id = provider.sent[0]?.payload.inboxItemId ?? '';
      const res = await app.inject({ method: 'POST', url: `/inbox/${id}/resolve`, headers: phone.auth, payload: { choice: 'deny' } });
      expect(res.statusCode).toBe(200);
      expect((await press(tokenFor('once'))).json()).toMatchObject({ outcome: 'already_resolved' });
      expect(calls).toHaveLength(1);
    });

    it('an unanswerable chat item is not pushed', async () => {
      await registered();
      db.prepare(`INSERT INTO runs (run_id, bot_id, session_id, origin, status, created_at) VALUES ('chat:s1:u', 'default', 's1', 'chat', 'running', 1)`).run();
      inbox.onEvent({ botId: 'default', runId: 'chat:s1:u', origin: 'chat', seq: null, event: 'approval.request', data: '{"command":"ls","prompt_id":"q"}' });
      await new Promise((r) => setTimeout(r, 50));
      expect(inbox.store.list('pending')[0]?.status).toBe('unanswerable');
      expect(provider.sent).toHaveLength(0);
    });
  });

  describe('Hermes-shaped answers go through the resolver (run routes)', () => {
    beforeEach(async () => { await start(loadTested()); });

    it('answers an approval by (run, prompt_id): audited, a second answer is 409', async () => {
      const { id, auth } = pair();
      raise();
      const url = '/bots/default/hermes/v1/runs/r1/approval';
      const res = await app.inject({ method: 'POST', url, headers: auth, payload: { choice: 'once', prompt_id: 'p1' } });
      expect(res.statusCode).toBe(200);
      expect(res.json()).toMatchObject({ ok: true, status: 'resolved' });
      expect(calls).toEqual([{ method: 'POST', path: '/v1/runs/r1/approval', body: { choice: 'once', request_id: 'p1', execution_generation: 1 } }]);
      expect(db.prepare(`SELECT device_id FROM audit_log WHERE action = 'approval.resolved'`).all()).toEqual([{ device_id: id }]);

      const again = await app.inject({ method: 'POST', url, headers: auth, payload: { choice: 'deny', prompt_id: 'p1' } });
      expect(again.statusCode).toBe(409);
      expect(again.json()).toMatchObject({ code: 'already_resolved' });
      expect(calls).toHaveLength(1);
    });

    it('answers a clarify with an answer; rejects an approval-shaped body', async () => {
      const { auth } = pair();
      inbox.onEvent({ botId: 'default', runId: 'r1', origin: 'run', seq: 1, event: 'clarify.request', data: JSON.stringify({ question: 'Which one?', prompt_id: 'c1' }) });
      const url = '/bots/default/hermes/v1/runs/r1/clarify';
      const bad = await app.inject({ method: 'POST', url, headers: auth, payload: { choice: 'once', prompt_id: 'c1' } });
      expect(bad.statusCode).toBe(400);
      const res = await app.inject({ method: 'POST', url, headers: auth, payload: { answer: 'the first', prompt_id: 'c1' } });
      expect(res.statusCode).toBe(200);
      expect(calls[0]).toMatchObject({ path: '/v1/runs/r1/clarify', body: { answer: 'the first', request_id: 'c1' } });
    });

    it('404 inbox_item_not_found (with Retry-After) when the item does not exist yet', async () => {
      const { auth } = pair();
      const res = await app.inject({ method: 'POST', url: '/bots/default/hermes/v1/runs/r1/approval', headers: auth, payload: { choice: 'once', prompt_id: 'nope' } });
      expect(res.statusCode).toBe(404);
      expect(res.json()).toMatchObject({ code: 'inbox_item_not_found' });
      expect(res.headers['retry-after']).toBe('1');
      expect(calls).toHaveLength(0);
    });

    it('needs scope approve; a body without prompt_id is 400', async () => {
      raise();
      const chatOnly = pair(['chat']);
      const denied = await app.inject({ method: 'POST', url: '/bots/default/hermes/v1/runs/r1/approval', headers: chatOnly.auth, payload: { choice: 'once', prompt_id: 'p1' } });
      expect(denied.statusCode).toBe(403);
      const { auth } = pair();
      const bad = await app.inject({ method: 'POST', url: '/bots/default/hermes/v1/runs/r1/approval', headers: auth, payload: { choice: 'once' } });
      expect(bad.statusCode).toBe(400);
      expect(calls).toHaveLength(0);
    });

    it('the session routes are 404 route_not_available when Hermes answers chat approvals on runs', async () => {
      const { auth } = pair();
      const res = await app.inject({ method: 'POST', url: '/bots/default/hermes/api/sessions/s1/approval', headers: auth, payload: { choice: 'once', prompt_id: 'p1' } });
      expect(res.statusCode).toBe(404);
      expect(res.json()).toMatchObject({ code: 'route_not_available' });
    });
  });

  describe('Hermes-shaped answers on the session routes (chatApprovals = session)', () => {
    beforeEach(async () => { await start(SESSION_MODE); });

    it('finds the chat item by (session, prompt_id) and answers on the recorded path', async () => {
      const { auth } = pair();
      db.prepare(`INSERT INTO runs (run_id, bot_id, session_id, origin, status, created_at) VALUES ('chat:s9:u', 'default', 's9', 'chat', 'running', 1)`).run();
      inbox.onEvent({ botId: 'default', runId: 'chat:s9:u', origin: 'chat', seq: null, event: 'approval.request', data: '{"command":"ls","prompt_id":"q1"}' });
      const url = '/bots/default/hermes/api/sessions/s9/approval';
      const miss = await app.inject({ method: 'POST', url: '/bots/default/hermes/api/sessions/other/approval', headers: auth, payload: { choice: 'once', prompt_id: 'q1' } });
      expect(miss.statusCode).toBe(404);
      expect(miss.json()).toMatchObject({ code: 'inbox_item_not_found' });
      const res = await app.inject({ method: 'POST', url, headers: auth, payload: { choice: 'deny', prompt_id: 'q1' } });
      expect(res.statusCode).toBe(200);
      expect(calls).toEqual([{ method: 'POST', path: '/api/sessions/s9/approval', body: { choice: 'deny', request_id: 'q1' } }]);
    });
  });
});
