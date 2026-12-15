import { Ajv2020 } from 'ajv/dist/2020.js';
import addFormatsModule from 'ajv-formats';
import type { FastifyInstance } from 'fastify';
import { afterEach, beforeEach, describe, expect, it } from 'vitest';
import { buildApp } from '../../src/app.ts';
import { loadConfig } from '../../src/config.ts';
import { openDb, type Db } from '../../src/db/db.ts';
import { loadContract } from '../../src/http/contract.ts';
import { HttpProblem } from '../../src/http/errors.ts';
import type { ActionResolver, ResolveOutcome } from '../../src/push/actions.ts';
import { PushError, UnifiedPushProvider, type PushPayload, type PushProvider, type PushRegistration } from '../../src/push/provider.ts';
import { sha256 } from '../../src/auth/secrets.ts';
import type { PolicyEvent } from '../../src/policy/decide.ts';

const addFormats = addFormatsModule as unknown as (ajv: Ajv2020) => Ajv2020;
const contract = loadContract();
const ajv = addFormats(new Ajv2020({ strict: false }));
ajv.addSchema({ $id: 'c', components: contract.components });
const isPushPayload = ajv.compile({ $ref: 'c#/components/schemas/PushPayload' });
const isProblem = ajv.compile({ $ref: 'c#/components/schemas/Problem' });

const T0 = Date.UTC(2026, 11, 14, 12);
const TOPIC = 'https://box.tail1234.ts.net:8443/upAbCdEf123';

class RecordingProvider implements PushProvider {
  sent: { reg: PushRegistration; payload: PushPayload; priority: string }[] = [];
  fail = false;
  send(reg: PushRegistration, payload: PushPayload, priority: 'high' | 'default'): Promise<void> {
    if (this.fail) return Promise.reject(new PushError('unreachable', 'down'));
    this.sent.push({ reg, payload, priority });
    return Promise.resolve();
  }
}

class FakeResolver implements ActionResolver {
  calls: { inboxItemId: string; choice: string; deviceId: string }[] = [];
  outcome: ResolveOutcome = 'applied';
  failWith: Error | null = null;
  resolveAction(req: { inboxItemId: string; choice: 'once' | 'deny'; deviceId: string }): Promise<ResolveOutcome> {
    this.calls.push(req);
    return this.failWith === null ? Promise.resolve(this.outcome) : Promise.reject(this.failWith);
  }
}

describe('push and action tokens over HTTP', () => {
  let db: Db;
  let app: FastifyInstance;
  let t: number;
  let provider: RecordingProvider;
  let resolver: FakeResolver;

  beforeEach(async () => {
    db = openDb(':memory:');
    t = T0;
    provider = new RecordingProvider();
    resolver = new FakeResolver();
    app = await buildApp({
      config: loadConfig({ NTFY_PUBLIC_URL: 'https://box.tail1234.ts.net:8443' }),
      db,
      now: () => t,
      pushProvider: provider,
      actionResolver: resolver,
    });
    await app.ready();
  });
  afterEach(async () => {
    await app.close();
    db.close();
  });

  const pair = (scopes: ('chat' | 'approve' | 'admin')[] = ['chat', 'approve', 'admin']): { id: string; auth: { authorization: string } } => {
    const { code } = app.core.devices.createPairingCode({ scopes });
    const r = app.core.devices.pair({ code, deviceName: 'phone', platform: 'android' });
    if (!r.ok) throw new Error('pair failed');
    return { id: r.deviceId, auth: { authorization: `Bearer ${r.token}` } };
  };
  const register = (auth: { authorization: string }, payload: object = { provider: 'unifiedpush', endpoint: TOPIC }) =>
    app.inject({ method: 'PUT', url: '/push/registration', headers: auth, payload });
  const addItem = (id: string, kind = 'approval', expiresAt: number | null = t + 30 * 60_000): void => {
    db.prepare(
      `INSERT INTO inbox_items (id, bot_id, run_id, kind, prompt_id, summary, payload, status, created_at, expires_at)
       VALUES (?, 'default', 'run-1', ?, 'p-' || ?, 'rm -rf /srv/secret', '{}', 'pending', ?, ?)`,
    ).run(id, kind, id, t, expiresAt);
  };
  const event = (over: Partial<PolicyEvent> = {}): PolicyEvent => ({
    kind: 'approval.requested',
    inboxItemId: 'item-1',
    botId: 'default',
    runId: 'run-1',
    answerable: true,
    expiresAt: t + 30 * 60_000,
    ...over,
  });
  const press = (token: string, remoteAddress?: string) =>
    app.inject({ method: 'POST', url: `/actions/${token}`, ...(remoteAddress === undefined ? {} : { remoteAddress }) });
  const sentOne = (): RecordingProvider['sent'][number] => {
    const s = provider.sent[0];
    if (s === undefined) throw new Error('nothing was pushed');
    return s;
  };
  const sentPayload = (): PushPayload => sentOne().payload;
  const tokenFor = (p: PushPayload, choice: string): string => {
    const a = p.actions?.find((x) => x.choice === choice);
    if (a === undefined) throw new Error(`no ${choice} action`);
    return a.token;
  };

  describe('registration', () => {
    it('stores a topic on the configured ntfy host, and removes it with provider none', async () => {
      const { id, auth } = pair();
      expect((await register(auth)).statusCode).toBe(204);
      expect(app.core.push.registrationOf(id)?.endpoint).toBe(TOPIC);
      expect((await register(auth, { provider: 'none' })).statusCode).toBe(204);
      expect(app.core.push.registrationOf(id)).toBeNull();
    });

    it('accepts the ntfy app\'s ?up=1 endpoint form', async () => {
      const { id, auth } = pair();
      expect((await register(auth, { provider: 'unifiedpush', endpoint: `${TOPIC}?up=1` })).statusCode).toBe(204);
      expect(app.core.push.registrationOf(id)?.endpoint).toBe(`${TOPIC}?up=1`);
    });

    it.each([
      ['another host', 'https://evil.example/upAbCdEf123'],
      ['an internal address', 'http://169.254.169.254/upAbCdEf123'],
      ['a different port', 'https://box.tail1234.ts.net:9999/upAbCdEf123'],
      ['not a topic path', 'https://box.tail1234.ts.net:8443/v1/health'],
      ['a query', `${TOPIC}?x=1`],
      ['up=1 with more', `${TOPIC}?up=1&x=1`],
    ])('refuses %s (SSRF guard)', async (_n, endpoint) => {
      const { auth } = pair();
      const res = await register(auth, { provider: 'unifiedpush', endpoint });
      expect(res.statusCode).toBe(400);
      expect(res.json<{ code: string }>().code).toBe('invalid_endpoint');
    });

    it('refuses bad webpush keys and a missing endpoint', async () => {
      const { auth } = pair();
      const bad = await register(auth, { provider: 'unifiedpush', endpoint: TOPIC, webpushKeys: { p256dh: 'AAAA', auth: 'AAAA' } });
      expect(bad.json<{ code: string }>().code).toBe('invalid_webpush_keys');
      expect((await register(auth, { provider: 'unifiedpush' })).statusCode).toBe(400);
    });
  });

  describe('push test and ack', () => {
    it('sends a test push (no actions, generic preview) and records the ack once', async () => {
      const { id, auth } = pair();
      expect((await app.inject({ method: 'POST', url: '/push/test', headers: auth })).statusCode).toBe(409);
      await register(auth);
      const res = await app.inject({ method: 'POST', url: '/push/test', headers: auth });
      expect(res.statusCode).toBe(202);
      const { msgId } = res.json<{ msgId: string }>();
      expect(provider.sent[0]?.payload).toMatchObject({ kind: 'test', msgId, preview: 'Test notification' });
      expect(provider.sent[0]?.payload.actions).toBeUndefined();

      t += 800;
      const ack = (): Promise<{ statusCode: number }> => app.inject({ method: 'POST', url: '/push/ack', headers: auth, payload: { msgId } });
      expect((await ack()).statusCode).toBe(204);
      t += 5000;
      expect((await ack()).statusCode).toBe(204);
      const row = db.prepare('SELECT sent_at, acked_at, device_id FROM push_log WHERE msg_id = ?').get(msgId) as { sent_at: number; acked_at: number; device_id: string };
      expect(row).toEqual({ sent_at: T0, acked_at: T0 + 800, device_id: id });
    });

    it("cannot ack another device's push", async () => {
      const a = pair();
      const b = pair();
      await register(a.auth);
      const { msgId } = (await app.inject({ method: 'POST', url: '/push/test', headers: a.auth })).json<{ msgId: string }>();
      await app.inject({ method: 'POST', url: '/push/ack', headers: b.auth, payload: { msgId } });
      expect(db.prepare('SELECT acked_at FROM push_log WHERE msg_id = ?').get(msgId)).toEqual({ acked_at: null });
    });

    it('answers 502 push_failed when ntfy cannot be reached, and leaves no log row', async () => {
      const { auth } = pair();
      await register(auth);
      provider.fail = true;
      const res = await app.inject({ method: 'POST', url: '/push/test', headers: auth });
      expect(res.statusCode).toBe(502);
      expect(res.json<{ code: string }>().code).toBe('push_failed');
      expect(db.prepare('SELECT count(*) AS n FROM push_log').get()).toEqual({ n: 0 });
    });
  });

  describe('notify: the policy applied to real devices', () => {
    it('pushes an approval to approve-scope devices with registrations, at high priority, with two actions', async () => {
      const phone = pair();
      const chatOnly = pair(['chat']);
      pair(); // no registration
      await register(phone.auth);
      await register(chatOnly.auth);
      addItem('item-1');
      const intents = await app.core.push.notify(event());
      expect(intents.map((i) => i.deviceId)).toEqual([phone.id]);
      expect(provider.sent).toHaveLength(1);
      const { payload, priority } = sentOne();
      expect(priority).toBe('high');
      expect(isPushPayload(payload), JSON.stringify(isPushPayload.errors)).toBe(true);
      expect(payload.actions?.map((a) => [a.label, a.choice])).toEqual([['Allow once', 'once'], ['Deny', 'deny']]);
    });

    it('lock-screen payload carries no details of the request', async () => {
      const phone = pair();
      await register(phone.auth);
      addItem('item-1');
      await app.core.push.notify(event());
      const wire = JSON.stringify(provider.sent[0]?.payload);
      expect(provider.sent[0]?.payload.preview).toBe('Needs your approval');
      expect(wire).not.toContain('rm -rf');
      expect(wire).not.toContain('secret');
      expect(Buffer.byteLength(wire)).toBeLessThanOrEqual(3072);
      // Only these keys exist on an approval payload.
      expect(Object.keys(sentPayload()).sort()).toEqual(
        ['actions', 'botId', 'expiresAt', 'inboxItemId', 'kind', 'msgId', 'preview', 'runId', 'v'],
      );
    });

    it('a clarify push carries no actions and issues no tokens; a failure goes at default priority', async () => {
      const phone = pair();
      await register(phone.auth);
      addItem('c-1', 'clarify');
      addItem('f-1', 'failure', null);
      await app.core.push.notify(event({ kind: 'clarify.requested', inboxItemId: 'c-1' }));
      await app.core.push.notify(event({ kind: 'run.failed', inboxItemId: 'f-1', expiresAt: null }));
      const [c, f] = provider.sent;
      expect(c?.payload.actions).toBeUndefined();
      expect(c?.priority).toBe('high');
      expect(f?.payload.kind).toBe('failure');
      expect(f?.payload.actions).toBeUndefined();
      expect(f?.priority).toBe('default');
      expect(db.prepare('SELECT count(*) AS n FROM action_tokens').get()).toEqual({ n: 0 });
    });

    it('never pushes an unanswerable item', async () => {
      const phone = pair();
      await register(phone.auth);
      addItem('item-1');
      expect(await app.core.push.notify(event({ answerable: false }))).toEqual([]);
      expect(provider.sent).toEqual([]);
    });

    it('one push per item per device: a repeat event sends nothing, even racing', async () => {
      const phone = pair();
      await register(phone.auth);
      addItem('item-1');
      await Promise.all([app.core.push.notify(event()), app.core.push.notify(event())]);
      await app.core.push.notify(event());
      expect(provider.sent).toHaveLength(1);
    });

    it('a push that failed to send may be sent again', async () => {
      const phone = pair();
      await register(phone.auth);
      addItem('item-1');
      provider.fail = true;
      await app.core.push.notify(event());
      provider.fail = false;
      await app.core.push.notify(event());
      expect(provider.sent).toHaveLength(1);
    });

    it('a revoked device gets nothing', async () => {
      const phone = pair();
      await register(phone.auth);
      addItem('item-1');
      app.core.devices.revoke(phone.id, null);
      await app.core.push.notify(event());
      expect(provider.sent).toEqual([]);
    });
  });

  describe('action tokens', () => {
    const setup = async (): Promise<{ phone: ReturnType<typeof pair>; once: string; deny: string }> => {
      const phone = pair();
      await register(phone.auth);
      addItem('item-1');
      await app.core.push.notify(event());
      const p = sentPayload();
      return { phone, once: tokenFor(p, 'once'), deny: tokenFor(p, 'deny') };
    };

    it('stores only hashes; tokens are 32 random bytes and differ', async () => {
      const { once, deny } = await setup();
      expect(once).toMatch(/^[A-Za-z0-9_-]{43}$/);
      expect(once).not.toBe(deny);
      const rows = db.prepare('SELECT token_hash, choice FROM action_tokens ORDER BY choice').all() as { token_hash: Buffer; choice: string }[];
      expect(rows.map((r) => r.choice)).toEqual(['deny', 'once']);
      expect(rows.some((r) => r.token_hash.equals(sha256(once)))).toBe(true);
      expect(JSON.stringify(db.prepare('SELECT * FROM action_tokens').all())).not.toContain(once);
    });

    it('is valid until the earlier of the item expiry and 15 minutes', async () => {
      await setup();
      const exp = db.prepare('SELECT DISTINCT expires_at FROM action_tokens').all();
      expect(exp).toEqual([{ expires_at: T0 + 15 * 60_000 }]);

      addItem('item-2', 'approval', t + 4 * 60_000);
      await app.core.push.notify(event({ inboxItemId: 'item-2', expiresAt: t + 4 * 60_000, runId: 'run-2' }));
      // The first device was already pushed item-1 only; item-2 is new.
      const two = db.prepare("SELECT DISTINCT expires_at FROM action_tokens WHERE inbox_item_id = 'item-2'").all();
      expect(two).toEqual([{ expires_at: T0 + 4 * 60_000 }]);
    });

    it('Allow once applies once, with the token\'s choice and device, and returns applied', async () => {
      const { phone, once } = await setup();
      const res = await press(once);
      expect(res.statusCode).toBe(200);
      expect(res.json()).toEqual({ outcome: 'applied' });
      expect(res.headers['cache-control']).toBe('no-store');
      expect(resolver.calls).toEqual([{ inboxItemId: 'item-1', choice: 'once', deviceId: phone.id }]);
    });

    it('is single use: a second press returns already_resolved without reaching the resolver', async () => {
      const { once } = await setup();
      await press(once);
      const again = await press(once);
      expect(again.json()).toEqual({ outcome: 'already_resolved' });
      expect(resolver.calls).toHaveLength(1);
    });

    it('invalidates the sibling: after Allow once, Deny does nothing (and the other way round)', async () => {
      const { once, deny } = await setup();
      await press(once);
      const res = await press(deny);
      expect(res.json()).toEqual({ outcome: 'already_resolved' });
      expect(resolver.calls.map((c) => c.choice)).toEqual(['once']);

      db.prepare('DELETE FROM action_tokens').run();
      provider.sent = [];
      db.prepare('DELETE FROM push_log').run();
      await app.core.push.notify(event());
      const p = sentPayload();
      await press(tokenFor(p, 'deny'));
      expect((await press(tokenFor(p, 'once'))).json()).toEqual({ outcome: 'already_resolved' });
      expect(resolver.calls.map((c) => c.choice)).toEqual(['once', 'deny']);
    });

    it('two presses at the same time reach the resolver once', async () => {
      const { once, deny } = await setup();
      const [a, b] = await Promise.all([press(once), press(deny)]);
      expect([a.json<{ outcome: string }>().outcome, b.json<{ outcome: string }>().outcome].sort()).toEqual(['already_resolved', 'applied']);
      expect(resolver.calls).toHaveLength(1);
    });

    it('the choice is the token\'s: a request cannot name another, and "always" cannot be reached', async () => {
      const { once } = await setup();
      for (const payload of [{ choice: 'always' }, { choice: 'deny' }]) {
        const res = await app.inject({ method: 'POST', url: `/actions/${once}`, payload });
        expect(res.statusCode).toBe(400);
      }
      expect(resolver.calls).toEqual([]);
      // Nothing stores "always": the table only allows once and deny.
      expect(() =>
        db.prepare("INSERT INTO action_tokens (token_hash, device_id, inbox_item_id, choice, expires_at) VALUES (?, 'x', 'item-1', 'always', 1)").run(sha256('z')),
      ).toThrow();
      // The tokens were not spent by the refused requests.
      expect((await press(once)).json()).toEqual({ outcome: 'applied' });
    });

    it('an expired token is rejected with outcome expired and does not reach the resolver', async () => {
      const { once, deny } = await setup();
      t += 15 * 60_000;
      expect((await press(once)).json()).toEqual({ outcome: 'expired' });
      expect((await press(deny)).json()).toEqual({ outcome: 'expired' });
      expect(resolver.calls).toEqual([]);
    });

    it('a token dies with the item expiry when that is sooner', async () => {
      const phone = pair();
      await register(phone.auth);
      addItem('item-1', 'approval', t + 60_000);
      await app.core.push.notify(event({ expiresAt: t + 60_000 }));
      const once = tokenFor(sentPayload(), 'once');
      t += 61_000;
      expect((await press(once)).json()).toEqual({ outcome: 'expired' });
    });

    it('an unknown or malformed token is 404 / 400; a token of a revoked device is 404', async () => {
      const { phone, once } = await setup();
      const unknown = await press('A'.repeat(43));
      expect(unknown.statusCode).toBe(404);
      expect(isProblem(unknown.json())).toBe(true);
      expect(unknown.json<{ code: string }>().code).toBe('action_token_invalid');
      expect((await press('short')).statusCode).toBe(400);
      app.core.devices.revoke(phone.id, null);
      expect((await press(once)).statusCode).toBe(404);
      expect(resolver.calls).toEqual([]);
    });

    it('answered elsewhere: the resolver says already_resolved or expired and the answer is passed on', async () => {
      const { once } = await setup();
      resolver.outcome = 'already_resolved';
      expect((await press(once)).json()).toEqual({ outcome: 'already_resolved' });
      // Every token of the item is spent now.
      expect(db.prepare('SELECT count(*) AS n FROM action_tokens WHERE used_at IS NULL').get()).toEqual({ n: 0 });
    });

    it('an unanswerable item is 422', async () => {
      const { once } = await setup();
      resolver.outcome = 'unanswerable';
      const res = await press(once);
      expect(res.statusCode).toBe(422);
      expect(res.json<{ code: string }>().code).toBe('unanswerable');
    });

    it('a resolver failure is passed on (503), nothing is queued, and the buttons work again', async () => {
      const { once, deny } = await setup();
      resolver.failWith = new HttpProblem(503, 'hermes_busy', 'busy', { retryAfter: 2 });
      const res = await press(once);
      expect(res.statusCode).toBe(503);
      expect(res.headers['retry-after']).toBe('2');
      resolver.failWith = null;
      expect((await press(deny)).json()).toEqual({ outcome: 'applied' });
      expect(resolver.calls.map((c) => c.choice)).toEqual(['once', 'deny']);
    });

    it('with no test resolver the presses go to the real inbox resolver (an item with no answer route: 422 unanswerable)', async () => {
      const lone = await buildApp({ config: loadConfig({ NTFY_PUBLIC_URL: 'https://box.tail1234.ts.net:8443' }), db, now: () => t, pushProvider: provider });
      await lone.ready();
      const { once } = await setup();
      const res = await lone.inject({ method: 'POST', url: `/actions/${once}` });
      expect(res.statusCode).toBe(422);
      expect(res.json<{ code: string }>().code).toBe('unanswerable');
      await lone.close();
    });

    it('is limited to 30 presses a minute per client address', async () => {
      let last = 0;
      for (let i = 0; i < 31; i++) last = (await press('B'.repeat(43))).statusCode;
      expect(last).toBe(429);
    });

    it('revoking a device deletes its tokens and registration', async () => {
      const { phone, once } = await setup();
      app.core.devices.revoke(phone.id, null);
      expect(db.prepare('SELECT count(*) AS n FROM action_tokens').get()).toEqual({ n: 0 });
      expect(app.core.push.registrationOf(phone.id)).toBeNull();
      expect((await press(once)).statusCode).toBe(404);
    });
  });
});

describe('UnifiedPushProvider', () => {
  const reg: PushRegistration = { deviceId: 'd', provider: 'unifiedpush', endpoint: TOPIC, webpushKeys: null };
  const payload: PushPayload = {
    v: 1, msgId: 'm1', kind: 'approval', botId: 'default', inboxItemId: 'i', runId: 'r', expiresAt: null, preview: 'Needs your approval',
  };

  it('posts the JSON to the internal ntfy URL with the companion user, never to the public host', async () => {
    const calls: { url: string; init: RequestInit }[] = [];
    const p = new UnifiedPushProvider({
      ntfyUrl: 'http://ntfy:80',
      password: 'pw',
      fetch: ((url: URL, init: RequestInit) => {
        calls.push({ url: String(url), init });
        return Promise.resolve(new Response('{}', { status: 200 }));
      }) as unknown as typeof fetch,
    });
    await p.send(reg, payload, 'high');
    expect(calls[0]?.url).toBe('http://ntfy/upAbCdEf123');
    const headers = calls[0]?.init.headers as Record<string, string>;
    expect(headers.priority).toBe('high');
    expect(headers.authorization).toBe(`Basic ${Buffer.from('companion:pw').toString('base64')}`);
    expect(JSON.parse(Buffer.from(calls[0]?.init.body as Uint8Array).toString())).toEqual(payload);
  });

  it('encrypts when webpush keys are registered', async () => {
    const calls: { init: RequestInit }[] = [];
    const p = new UnifiedPushProvider({
      ntfyUrl: 'http://ntfy:80',
      password: null,
      fetch: ((_u: URL, init: RequestInit) => {
        calls.push({ init });
        return Promise.resolve(new Response('', { status: 200 }));
      }) as unknown as typeof fetch,
    });
    const keys = { p256dh: 'BCVxsr7N_eNgVRqvHtD0zTZsEc6-VV-JvLexhqUzORcxaOzi6-AYWXvTBHm4bjyPjs7Vd8pZGH6SRpkNtoIAiw4', auth: 'BTBZMqHH6r4Tts7J_aSIgg' };
    await p.send({ ...reg, webpushKeys: keys }, payload, 'default');
    expect((calls[0]?.init.headers as Record<string, string>)['content-encoding']).toBe('aes128gcm');
    expect(Buffer.from(calls[0]?.init.body as Uint8Array).toString()).not.toContain('Needs your approval');
  });

  it('maps a refusal and an outage to PushError', async () => {
    const mk = (f: () => Promise<Response>): UnifiedPushProvider => new UnifiedPushProvider({ ntfyUrl: 'http://ntfy', password: null, fetch: f });
    await expect(mk(() => Promise.resolve(new Response('', { status: 403 }))).send(reg, payload, 'default')).rejects.toMatchObject({ reason: 'rejected' });
    await expect(mk(() => Promise.resolve(new Response('', { status: 502 }))).send(reg, payload, 'default')).rejects.toMatchObject({ reason: 'unreachable' });
    await expect(mk(() => Promise.reject(new Error('ECONNREFUSED'))).send(reg, payload, 'default')).rejects.toMatchObject({ reason: 'unreachable' });
  });

  it('refuses a payload over 3 KB and a registration that is not a topic', async () => {
    const p = new UnifiedPushProvider({ ntfyUrl: 'http://ntfy', password: null, fetch: () => Promise.resolve(new Response()) });
    await expect(p.send(reg, { ...payload, botId: 'x'.repeat(3100) }, 'default')).rejects.toMatchObject({ reason: 'too_large' });
    await expect(p.send({ ...reg, endpoint: 'http://ntfy/v1/health' }, payload, 'default')).rejects.toMatchObject({ reason: 'rejected' });
  });
});
