import type { AddressInfo } from 'node:net';
import { Ajv2020 } from 'ajv/dist/2020.js';
import addFormatsModule from 'ajv-formats';
import type { FastifyInstance } from 'fastify';
import { afterEach, beforeEach, describe, expect, it } from 'vitest';
import { buildApp } from '../../src/app.ts';
import { loadConfig } from '../../src/config.ts';
import { openDb, type Db } from '../../src/db/db.ts';
import { eventJson, type StoredEvent } from '../../src/events/bus.ts';
import { loadContract } from '../../src/http/contract.ts';
import { buildIngress } from '../../src/messages/ingress.ts';
import { ATTACH_MAX, ATTACH_WINDOW_MS, MESSAGE_RETENTION_MS, withContext } from '../../src/messages/store.ts';
import type { PushPayload, PushProvider, PushRegistration } from '../../src/push/provider.ts';

const addFormats = addFormatsModule as unknown as (ajv: Ajv2020) => Ajv2020;
const contract = loadContract();
const ajv = addFormats(new Ajv2020({ strict: false }));
ajv.addSchema({ $id: 'c', components: contract.components });
const isPushPayload = ajv.compile({ $ref: 'c#/components/schemas/PushPayload' });
const isBotMessage = ajv.compile({ $ref: 'c#/components/schemas/BotMessage' });
const isCompanionEvent = ajv.compile({ $ref: 'c#/components/schemas/CompanionEvent' });

const T0 = Date.UTC(2026, 11, 15, 8);
const TOPIC = 'https://box.tail1234.ts.net:8443/upAbCdEf123';
const TOKEN = 'd'.repeat(40);
const BEARER = { authorization: `Bearer ${TOKEN}` };

class RecordingProvider implements PushProvider {
  sent: { reg: PushRegistration; payload: PushPayload; priority: string }[] = [];
  send(reg: PushRegistration, payload: PushPayload, priority: 'high' | 'default'): Promise<void> {
    this.sent.push({ reg, payload, priority });
    return Promise.resolve();
  }
}

describe('messages Hermes sends on its own', () => {
  let db: Db;
  let app: FastifyInstance;
  let ingress: FastifyInstance;
  let t: number;
  let provider: RecordingProvider;

  beforeEach(async () => {
    db = openDb(':memory:');
    t = T0;
    provider = new RecordingProvider();
    app = await buildApp({ config: loadConfig({ NTFY_PUBLIC_URL: 'https://box.tail1234.ts.net:8443' }), db, now: () => t, pushProvider: provider });
    await app.ready();
    ingress = await buildIngress({
      token: TOKEN,
      messages: app.core.messages,
      isBot: (id) => id === 'default',
      onMessage: app.core.onBotMessage,
      keepaliveMs: 20,
    });
    await ingress.ready();
  });
  afterEach(async () => {
    await ingress.close();
    await app.close();
    db.close();
  });

  const pair = (scopes: ('chat' | 'approve' | 'admin')[] = ['chat', 'approve', 'admin']): { id: string; auth: { authorization: string } } => {
    const { code } = app.core.devices.createPairingCode({ scopes });
    const r = app.core.devices.pair({ code, deviceName: 'phone', platform: 'android' });
    if (!r.ok) throw new Error('pair failed');
    return { id: r.deviceId, auth: { authorization: `Bearer ${r.token}` } };
  };
  const register = (auth: { authorization: string }) =>
    app.inject({ method: 'PUT', url: '/push/registration', headers: auth, payload: { provider: 'unifiedpush', endpoint: TOPIC } });
  const deliver = (body: string, headers: Record<string, string> = BEARER, topic = 'default') =>
    ingress.inject({ method: 'POST', url: `/${topic}`, headers: { 'content-type': 'text/plain', ...headers }, payload: body });
  const events = (): StoredEvent[] =>
    (db.prepare(`SELECT seq, kind, bot_id AS botId, run_id AS runId, created_at AS at, payload FROM events ORDER BY seq`).all() as (Omit<StoredEvent, 'data'> & { payload: string })[])
      .map(({ payload, ...e }) => ({ ...e, data: JSON.parse(payload) as Record<string, unknown> }));

  describe('the delivery port', () => {
    it('stores a message, answers like ntfy, publishes message.created and pushes it once to each chat device', async () => {
      const a = pair();
      const b = pair(['chat']);
      const approverOnly = pair(['approve']);
      for (const d of [a, b, approverOnly]) await register(d.auth);

      const res = await deliver('  Morning brief: 3 meetings today.\n');
      expect(res.statusCode).toBe(200);
      expect(res.json()).toEqual({ id: '1', time: Math.floor(T0 / 1000), event: 'message', topic: 'default' });

      const list = await app.inject({ method: 'GET', url: '/messages', headers: a.auth });
      expect(list.json()).toEqual([{ id: 1, botId: 'default', text: 'Morning brief: 3 meetings today.', createdAt: new Date(T0).toISOString() }]);
      expect(isBotMessage(list.json<unknown[]>()[0])).toBe(true);

      const [e] = events();
      expect(e).toMatchObject({ kind: 'message.created', botId: 'default', runId: null, data: { messageId: 1 } });
      expect(isCompanionEvent(eventJson(e as StoredEvent))).toBe(true);

      await expect.poll(() => provider.sent.length).toBe(2);
      expect(provider.sent.map((s) => s.reg.deviceId).sort()).toEqual([a.id, b.id].sort());
      for (const s of provider.sent) {
        expect(s.priority).toBe('default');
        expect(s.payload).toMatchObject({ kind: 'message', botId: 'default', messageId: 1, inboxItemId: null, preview: 'Sent you a message' });
        expect(s.payload.actions).toBeUndefined();
        expect(isPushPayload(s.payload)).toBe(true);
      }
    });

    it('refuses a missing or wrong token, an unknown bot and an empty message, and stores nothing', async () => {
      expect((await deliver('hi', {})).statusCode).toBe(401);
      expect((await deliver('hi', { authorization: `Bearer ${'x'.repeat(40)}` })).statusCode).toBe(401);
      expect((await deliver('hi', { authorization: `Basic ${Buffer.from(`u:${TOKEN}`).toString('base64')}` })).statusCode).toBe(401);
      expect((await deliver('hi', BEARER, 'research')).statusCode).toBe(404);
      expect((await deliver('hi', BEARER, '..')).statusCode).toBe(404);
      expect((await deliver('   ')).statusCode).toBe(400);
      expect(app.core.messages.listAfter(0)).toEqual([]);
      expect(events()).toEqual([]);
    });

    it('holds the subscription open with keep-alives', async () => {
      await ingress.listen({ host: '127.0.0.1', port: 0 });
      const port = (ingress.server.address() as AddressInfo).port;
      const refused = await fetch(`http://127.0.0.1:${String(port)}/default/json`);
      expect(refused.status).toBe(401);
      await refused.body?.cancel();

      const res = await fetch(`http://127.0.0.1:${String(port)}/default/json?poll=false`, { headers: BEARER });
      expect(res.status).toBe(200);
      const reader = res.body?.getReader();
      let text = '';
      while (text.split('\n').filter(Boolean).length < 3) {
        const r = await reader?.read();
        if (r === undefined || r.done) break;
        text += new TextDecoder().decode(r.value as Uint8Array);
      }
      const lines = text.split('\n').filter(Boolean).map((l) => JSON.parse(l) as { event: string; topic: string });
      expect(lines[0]).toMatchObject({ event: 'open', topic: 'default' });
      expect(lines.slice(1).every((l) => l.event === 'keepalive')).toBe(true);
      await reader?.cancel();
    });
  });

  describe('GET /messages', () => {
    it('pages after an id, oldest first, and needs the chat scope', async () => {
      const chat = pair(['chat']);
      const approver = pair(['approve']);
      for (const body of ['one', 'two', 'three']) app.core.messages.add('default', body);
      const after1 = await app.inject({ method: 'GET', url: '/messages?after=1', headers: chat.auth });
      expect(after1.json<{ text: string }[]>().map((m) => m.text)).toEqual(['two', 'three']);
      expect((await app.inject({ method: 'GET', url: '/messages', headers: approver.auth })).statusCode).toBe(403);
      expect((await app.inject({ method: 'GET', url: '/messages' })).statusCode).toBe(401);
    });

    it('prunes messages after the retention period', () => {
      app.core.messages.add('default', 'old');
      t += MESSAGE_RETENTION_MS + 1;
      app.core.messages.add('default', 'new');
      expect(app.core.messages.prune()).toBe(1);
      expect(app.core.messages.listAfter(0).map((m) => m.body)).toEqual(['new']);
    });
  });

  describe('context for the next chat turn', () => {
    it('hands over the newest unattached messages of the bot within the window, oldest first', () => {
      const store = app.core.messages;
      store.add('default', 'too old');
      t += ATTACH_WINDOW_MS + 1;
      for (let i = 1; i <= ATTACH_MAX + 1; i++) store.add('default', `m${String(i)}`);
      store.add('other', 'another bot');
      expect(store.unattached('default').map((m) => m.body)).toEqual(['m2', 'm3', 'm4']);
      const last = store.unattached('default').at(-1);
      store.markAttached('default', last?.id ?? 0);
      expect(store.unattached('default')).toEqual([]);
      expect(store.unattached('other').map((m) => m.body)).toEqual(['another bot']);
    });

    it('puts the messages before the user text, and leaves it alone without any', () => {
      const m = { id: 1, botId: 'default', body: 'Brief: rain at 4pm', createdAt: T0 };
      expect(withContext([], 'hi')).toBe('hi');
      expect(withContext([m], 'and tomorrow?')).toBe(
        `[You sent me this message on your own at ${new Date(T0).toISOString()}:]\nBrief: rain at 4pm\n\n[My reply:]\nand tomorrow?`,
      );
    });
  });
});
