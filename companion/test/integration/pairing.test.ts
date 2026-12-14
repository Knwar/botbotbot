import { Ajv2020 } from 'ajv/dist/2020.js';
import addFormatsModule from 'ajv-formats';
import type { FastifyInstance, FastifyReply, FastifyRequest } from 'fastify';
import { afterEach, beforeEach, describe, expect, it } from 'vitest';
import { buildApp, type AppCore } from '../../src/app.ts';
import { deviceOf } from '../../src/auth/hook.ts';
import { runCli } from '../../src/cli.ts';
import { loadConfig } from '../../src/config.ts';
import { openDb, type Db } from '../../src/db/db.ts';
import { loadContract, type OpenApiDoc } from '../../src/http/contract.ts';
import { makeHandlers } from '../../src/http/handlers.ts';
import { COMPANION_VERSION } from '../../src/version.ts';

const addFormats = addFormatsModule as unknown as (ajv: Ajv2020) => Ajv2020;
const contract = loadContract();
const ajv = addFormats(new Ajv2020({ strict: false }));
ajv.addSchema({ $id: 'c', components: contract.components });
const schema = (name: string): ReturnType<typeof ajv.compile> => ajv.compile({ $ref: `c#/components/schemas/${name}` });
const isPairResponse = schema('PairResponse');
const isDevice = schema('Device');
const isProblem = schema('Problem');

type Res = { statusCode: number; headers: Record<string, unknown>; json: () => unknown };

function expectProblem(res: Res, status: number, code: string): void {
  expect(res.statusCode, JSON.stringify(res.json())).toBe(status);
  const body = res.json() as { code: string };
  expect(isProblem(body)).toBe(true);
  expect(body.code).toBe(code);
}

/**
 * The real contract plus routes needing each scope and an SSE stream, so
 * scope enforcement and stream closing are tested through the same hook
 * the real routes use.
 */
function testContract(): OpenApiDoc {
  const doc = structuredClone(contract);
  const ok = { '200': { description: 'ok', content: { 'application/json': { schema: { type: 'object' } } } } };
  for (const scope of ['chat', 'approve', 'admin', 'any']) {
    doc.paths = { ...doc.paths, [`/test/${scope}`]: { get: { operationId: `test_${scope}`, 'x-scope': scope, responses: ok } } };
  }
  doc.paths = {
    ...doc.paths,
    '/test/stream': { get: { operationId: 'test_stream', 'x-scope': 'chat', responses: { '200': { description: 'SSE' } } } },
  };
  return doc;
}

function testHandlers(core: AppCore): ReturnType<typeof makeHandlers> {
  const ok = (): Promise<object> => Promise.resolve({});
  return {
    ...makeHandlers(core),
    test_chat: ok,
    test_approve: ok,
    test_admin: ok,
    test_any: ok,
    // A minimal SSE route registered like /events will be (card C4).
    test_stream: async (req: FastifyRequest, reply: FastifyReply) => {
      const device = deviceOf(req);
      reply.hijack();
      reply.raw.writeHead(200, { 'content-type': 'text/event-stream', 'cache-control': 'no-store' });
      reply.raw.write(': open\n\n');
      const done = core.streams.open(device.id, () => reply.raw.end());
      reply.raw.on('close', done);
    },
  };
}

describe('pairing and devices over HTTP', () => {
  let db: Db;
  let app: FastifyInstance;
  let t: number;

  beforeEach(async () => {
    db = openDb(':memory:');
    t = Date.UTC(2026, 11, 14, 12);
    app = await buildApp({
      config: loadConfig({ TRUST_PROXY: '10.9.0.2' }),
      db,
      now: () => t,
      contract: testContract(),
      handlers: testHandlers,
    });
    await app.ready();
  });
  afterEach(async () => {
    await app.close();
    db.close();
  });

  const code = (scopes?: ('chat' | 'approve' | 'admin')[]): string =>
    app.core.devices.createPairingCode(scopes === undefined ? {} : { scopes }).code;
  const pair = (c: string, client = '100.64.0.1'): Promise<Res> =>
    app.inject({
      method: 'POST',
      url: '/pair',
      remoteAddress: '10.9.0.2',
      headers: { 'x-forwarded-for': client },
      payload: { code: c, deviceName: 'Pixel 9', platform: 'android' },
    });
  const paired = async (scopes?: ('chat' | 'approve' | 'admin')[]): Promise<{ deviceId: string; token: string }> => {
    const res = await pair(code(scopes));
    expect(res.statusCode).toBe(201);
    return res.json() as { deviceId: string; token: string };
  };
  const get = (url: string, token?: string): Promise<Res> =>
    app.inject({ method: 'GET', url, headers: token === undefined ? {} : { authorization: `Bearer ${token}` } });

  it('pair → call → revoke → 401', async () => {
    const admin = await paired();
    const phone = await pair(code());
    expect(phone.statusCode).toBe(201);
    expect(phone.headers['cache-control']).toBe('no-store');
    const body = phone.json() as { deviceId: string; token: string; scopes: string[]; companionVersion: string };
    expect(isPairResponse(body), JSON.stringify(isPairResponse.errors)).toBe(true);
    expect(body.scopes).toEqual(['chat', 'approve', 'admin']);
    expect(body.companionVersion).toBe(COMPANION_VERSION);

    const list = await get('/devices', body.token);
    expect(list.statusCode).toBe(200);
    const devices = list.json() as Record<string, unknown>[];
    expect(devices.map((d) => d.id)).toEqual([admin.deviceId, body.deviceId]);
    for (const d of devices) expect(isDevice(d), JSON.stringify(isDevice.errors)).toBe(true);
    expect(JSON.stringify(devices)).not.toMatch(/hash|bbb_/);

    const del = await app.inject({ method: 'DELETE', url: `/devices/${body.deviceId}`, headers: { authorization: `Bearer ${admin.token}` } });
    expect(del.statusCode).toBe(204);

    const after = await get('/devices', body.token);
    expectProblem(after, 401, 'device_revoked');
    expect(after.headers['www-authenticate']).toBe('Bearer error="invalid_token"');
    const listed = (await get('/devices', admin.token)).json() as { id: string; revokedAt: string | null }[];
    expect(listed.find((d) => d.id === body.deviceId)?.revokedAt).toBe(new Date(t).toISOString());
  });

  it('refuses missing, malformed and unknown tokens with 401', async () => {
    const none = await get('/devices');
    expectProblem(none, 401, 'unauthorized');
    expect(none.headers['www-authenticate']).toBe('Bearer');
    expectProblem(await get('/devices', 'nope'), 401, 'unauthorized');
    expectProblem(await get('/devices', `bbb_${'A'.repeat(43)}`), 401, 'unauthorized');
    // Public routes need nothing.
    expect((await get('/healthz')).statusCode).toBe(200);
  });

  it('a pairing code works once and expires', async () => {
    const c = code();
    expect((await pair(c)).statusCode).toBe(201);
    expectProblem(await pair(c), 409, 'pairing_code_used');
    const late = code();
    t += 10 * 60_000;
    expectProblem(await pair(late), 410, 'pairing_code_expired');
    expectProblem(await pair('A'.repeat(26)), 401, 'pairing_code_invalid');
  });

  it('validates the pairing body against the contract', async () => {
    const res = await app.inject({ method: 'POST', url: '/pair', payload: { code: code(), deviceName: '', platform: 'android' } });
    expectProblem(res, 400, 'validation_failed');
  });

  it.each([
    [['chat'], { chat: 200, approve: 403, admin: 403, any: 200 }],
    [['approve'], { chat: 403, approve: 200, admin: 403, any: 200 }],
    [['admin'], { chat: 403, approve: 403, admin: 200, any: 200 }],
    [['chat', 'approve'], { chat: 200, approve: 200, admin: 403, any: 200 }],
  ] as const)('enforces x-scope for a device with %o', async (scopes, expected) => {
    const d = await paired([...scopes]);
    for (const [route, status] of Object.entries(expected)) {
      const res = await get(`/test/${route}`, d.token);
      expect(res.statusCode, route).toBe(status);
      if (status === 403) expectProblem(res, 403, 'insufficient_scope');
    }
    // The real admin routes, too.
    const list = await get('/devices', d.token);
    expect(list.statusCode).toBe(scopes.includes('admin' as never) ? 200 : 403);
    const del = await app.inject({ method: 'DELETE', url: `/devices/${d.deviceId}`, headers: { authorization: `Bearer ${d.token}` } });
    expect(del.statusCode).toBe(scopes.includes('admin' as never) ? 204 : 403);
  });

  it('DELETE of an unknown device is 404; revoking twice is 204', async () => {
    const admin = await paired();
    const other = await paired(['chat']);
    const auth = { authorization: `Bearer ${admin.token}` };
    expectProblem(await app.inject({ method: 'DELETE', url: '/devices/dev_nope', headers: auth }), 404, 'device_not_found');
    expect((await app.inject({ method: 'DELETE', url: `/devices/${other.deviceId}`, headers: auth })).statusCode).toBe(204);
    expect((await app.inject({ method: 'DELETE', url: `/devices/${other.deviceId}`, headers: auth })).statusCode).toBe(204);
  });

  it('rotation: the old token works for 60 s, then 401', async () => {
    const d = await paired(['chat']);
    const rot = await app.inject({ method: 'POST', url: '/devices/self/rotate', headers: { authorization: `Bearer ${d.token}` } });
    expect(rot.statusCode).toBe(200);
    expect(rot.headers['cache-control']).toBe('no-store');
    const { token } = rot.json<{ token: string }>();
    expect(token).toMatch(/^bbb_[A-Za-z0-9_-]{43}$/);
    expect(token).not.toBe(d.token);

    t += 59_000;
    expect((await get('/test/chat', d.token)).statusCode).toBe(200);
    expect((await get('/test/chat', token)).statusCode).toBe(200);
    t += 1_000;
    expectProblem(await get('/test/chat', d.token), 401, 'unauthorized');
    expect((await get('/test/chat', token)).statusCode).toBe(200);
  });

  it('rate-limits POST /pair per forwarded client, not one global bucket', async () => {
    for (let i = 0; i < 5; i++) expectProblem(await pair('A'.repeat(26), '100.64.0.1'), 401, 'pairing_code_invalid');
    const limited = await pair(code(), '100.64.0.1');
    expectProblem(limited, 429, 'rate_limited');
    expect(limited.headers['retry-after']).toBe('60');
    expect((limited.json() as { retryAfter: number }).retryAfter).toBe(60);
    // Another client behind the same sidecar has its own bucket.
    expect((await pair(code(), '100.64.0.2')).statusCode).toBe(201);
    // The window ends.
    t += 60_000;
    expect((await pair(code(), '100.64.0.1')).statusCode).toBe(201);
  });

  it('ignores X-Forwarded-For from anyone but the trusted front', async () => {
    const direct = (xff: string): Promise<Res> =>
      app.inject({
        method: 'POST',
        url: '/pair',
        remoteAddress: '172.20.0.9',
        headers: { 'x-forwarded-for': xff },
        payload: { code: 'A'.repeat(26), deviceName: 'x', platform: 'android' },
      });
    // Rotating a spoofed header does not buy fresh buckets: all key on 172.20.0.9.
    for (let i = 0; i < 5; i++) expect((await direct(`100.64.1.${String(i)}`)).statusCode).toBe(401);
    expectProblem(await direct('100.64.1.99'), 429, 'rate_limited');
    // Behind the front, only the address it appended counts (hop 0).
    for (let i = 0; i < 5; i++) await pair('A'.repeat(26), `1.2.3.${String(i)}, 100.64.0.5`);
    expectProblem(await pair('A'.repeat(26), '9.9.9.9, 100.64.0.5'), 429, 'rate_limited');
  });

  it('rate-limits each device at 300 requests a minute', async () => {
    const a = await paired(['chat']);
    const b = await paired(['chat']);
    for (let i = 0; i < 300; i++) expect((await get('/test/chat', a.token)).statusCode).toBe(200);
    const res = await get('/test/chat', a.token);
    expectProblem(res, 429, 'rate_limited');
    expect(res.headers['retry-after']).toBe('60');
    expect((await get('/test/chat', b.token)).statusCode).toBe(200);
  });

  it('audits pairing, revoking and rotating', async () => {
    const admin = await paired();
    const d = await paired(['chat']);
    await app.inject({ method: 'POST', url: '/devices/self/rotate', headers: { authorization: `Bearer ${d.token}` } });
    await app.inject({ method: 'DELETE', url: `/devices/${d.deviceId}`, headers: { authorization: `Bearer ${admin.token}` } });
    const rows = db.prepare('SELECT action, device_id AS actor, target FROM audit_log WHERE action LIKE ? ORDER BY id').all('device.%');
    expect(rows).toEqual([
      { action: 'device.paired', actor: admin.deviceId, target: admin.deviceId },
      { action: 'device.paired', actor: d.deviceId, target: d.deviceId },
      { action: 'device.rotated', actor: d.deviceId, target: d.deviceId },
      { action: 'device.revoked', actor: admin.deviceId, target: d.deviceId },
    ]);
  });
});

describe('revocation closes SSE streams', () => {
  let db: Db;
  let app: FastifyInstance;
  let base: string;

  beforeEach(async () => {
    db = openDb(':memory:');
    app = await buildApp({ config: loadConfig({}), db, contract: testContract(), handlers: testHandlers });
    await app.listen({ host: '127.0.0.1', port: 0 });
    const addr = app.server.address();
    base = `http://127.0.0.1:${String(typeof addr === 'object' && addr !== null ? addr.port : 0)}`;
  });
  afterEach(async () => {
    await app.close();
    db.close();
  });

  async function pairDevice(): Promise<{ deviceId: string; token: string }> {
    const { code } = app.core.devices.createPairingCode();
    const res = await fetch(`${base}/pair`, {
      method: 'POST',
      headers: { 'content-type': 'application/json' },
      body: JSON.stringify({ code, deviceName: 'p', platform: 'android' }),
    });
    return (await res.json()) as { deviceId: string; token: string };
  }

  /** Opens the stream and resolves `ended` when the server closes it. */
  async function openStream(token: string): Promise<{ ended: Promise<string> }> {
    const res = await fetch(`${base}/test/stream`, { headers: { authorization: `Bearer ${token}` } });
    expect(res.status).toBe(200);
    const reader = res.body?.getReader();
    if (reader === undefined) throw new Error('no body');
    const first = await reader.read();
    expect(new TextDecoder().decode(first.value as Uint8Array)).toBe(': open\n\n');
    const ended = (async () => {
      for (;;) {
        const { done } = await reader.read();
        if (done) return 'ended';
      }
    })();
    return { ended };
  }

  const timeout = (ms: number): Promise<string> => new Promise((r) => setTimeout(() => { r('still open'); }, ms));

  it('DELETE /devices/{id} closes the device’s streams at once, and only its own', async () => {
    const admin = await pairDevice();
    const phone = await pairDevice();
    const s1 = await openStream(phone.token);
    const s2 = await openStream(phone.token);
    const other = await openStream(admin.token);
    expect(app.core.streams.count(phone.deviceId)).toBe(2);

    const del = await fetch(`${base}/devices/${phone.deviceId}`, { method: 'DELETE', headers: { authorization: `Bearer ${admin.token}` } });
    expect(del.status).toBe(204);
    expect(await Promise.race([s1.ended, timeout(1000)])).toBe('ended');
    expect(await Promise.race([s2.ended, timeout(1000)])).toBe('ended');
    expect(await Promise.race([other.ended, timeout(200)])).toBe('still open');
    expect(app.core.streams.count(phone.deviceId)).toBe(0);

    const again = await fetch(`${base}/test/stream`, { headers: { authorization: `Bearer ${phone.token}` } });
    expect(again.status).toBe(401);
    expect(((await again.json()) as { code: string }).code).toBe('device_revoked');
  });

  it('`companion revoke` (another process, same DB) closes them within the watch interval', async () => {
    const phone = await pairDevice();
    const s = await openStream(phone.token);
    const out: string[] = [];
    const code = await runCli(['revoke', phone.deviceId], { config: loadConfig({}), db }, { out: (x) => out.push(x), err: (x) => out.push(x) });
    expect(code).toBe(0);
    expect(out.join('')).toBe(`Revoked ${phone.deviceId}.\n`);
    expect(await Promise.race([s.ended, timeout(3500)])).toBe('ended');
  });
});
