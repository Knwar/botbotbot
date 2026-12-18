import { mkdirSync, mkdtempSync, rmSync, writeFileSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
import type { FastifyInstance } from 'fastify';
import { afterAll, beforeAll, beforeEach, describe, expect, it } from 'vitest';
import { buildApp, makeHermesDeps, type HermesDeps } from '../../src/app.ts';
import { loadConfig } from '../../src/config.ts';
import { openDb, type Db } from '../../src/db/db.ts';
import type { PushPayload, PushProvider, PushRegistration } from '../../src/push/provider.ts';
import { createStubHermes, type StubHermes } from '../support/stub-hermes.ts';

const DASH = 'http://dash.test';
const TOKEN = 'dashboard-token-for-tests-0123456789abcdef';
const TOPIC = 'https://bbb.tail.ts.net:8443/upAbCdEf123';
const SECRET = '123456789:AAEhBOweik6ad9r_secretsecretsecret';

class Recording implements PushProvider {
  sent: PushPayload[] = [];
  send(_reg: PushRegistration, payload: PushPayload): Promise<void> {
    this.sent.push(payload);
    return Promise.resolve();
  }
}

interface Call {
  method: string;
  path: string;
  profile: string | null;
  body: Record<string, unknown> | undefined;
}

/** Hermes's messaging and pairing routes (hermes_cli/web_routers/messaging.py, ops.py), as far as the companion uses them. */
function fakeDashboard() {
  const calls: Call[] = [];
  const state = {
    telegramToken: SECRET as string | null,
    allowed: '111,222',
    enabled: true,
    live: { applied: true, state: 'connected' } as Record<string, unknown>,
    pending: [] as Record<string, unknown>[],
    approved: [] as Record<string, unknown>[],
    telegramStatus: 'waiting',
    whatsappStatus: 'waiting',
  };
  const platforms = (): Record<string, unknown>[] => [
    {
      id: 'telegram', name: 'Telegram', description: 'Telegram bot', docs_url: 'https://docs.test/telegram',
      enabled: state.enabled, configured: state.telegramToken !== null, gateway_running: true, state: state.enabled ? 'connected' : 'disabled',
      error_code: null, error_message: null,
      env_vars: [
        { key: 'TELEGRAM_BOT_TOKEN', required: true, is_set: state.telegramToken !== null, redacted_value: '«redacted:1234...cret»', value: null, prompt: 'Bot token', description: 'From @BotFather', help: '', url: null, is_password: true, is_list: false, advanced: false },
        { key: 'TELEGRAM_ALLOWED_USERS', required: false, is_set: state.allowed !== '', redacted_value: '«redacted:111,222»', value: state.allowed, prompt: 'Allowed users', description: '', help: '', url: null, is_password: false, is_list: true, advanced: false },
      ],
    },
    { id: 'api_server', name: 'API server', description: '', docs_url: '', enabled: true, configured: true, gateway_running: true, state: 'connected', env_vars: [{ key: 'API_SERVER_KEY', is_set: true, redacted_value: 'x', is_password: true }] },
    { id: 'whatsapp', name: 'WhatsApp', description: '', docs_url: '', enabled: false, configured: false, gateway_running: true, state: 'disabled', env_vars: [], whatsapp_setup: { mode: '', allowed_users_set: false, home_channel_set: false } },
  ];
  const fetchImpl = (input: string | URL | Request, init?: RequestInit): Promise<Response> => {
    const url = new URL(typeof input === 'string' ? input : input instanceof URL ? input.href : input.url);
    const method = init?.method ?? 'GET';
    const body = typeof init?.body === 'string' ? (JSON.parse(init.body) as Record<string, unknown>) : undefined;
    calls.push({ method, path: url.pathname, profile: url.searchParams.get('profile'), body });
    const route = `${method} ${url.pathname}`;
    const json = (x: unknown, status = 200): Promise<Response> => Promise.resolve(Response.json(x, { status }));
    switch (route) {
      case 'GET /api/messaging/platforms':
        return json({ signature: 'x', env_path: '/opt/data/.env', gateway_start_command: 'hermes gateway start', platforms: platforms(), available: [{ name: 'irc', title: 'IRC', badge: 'official', summary: 'Chat on IRC', disclosure: '', blocked: '', install_command: 'hermes plugins install irc', blocked_reason: '' }] });
      case 'PUT /api/messaging/platforms/telegram': {
        const b = body ?? {};
        if (typeof b.enabled === 'boolean') state.enabled = b.enabled;
        for (const k of (b.clear_env as string[] | undefined) ?? []) {
          if (k === 'TELEGRAM_BOT_TOKEN') state.telegramToken = null;
          if (k === 'TELEGRAM_ALLOWED_USERS') state.allowed = '';
        }
        const env = (b.env as Record<string, string> | undefined) ?? {};
        if (env.TELEGRAM_BOT_TOKEN !== undefined) state.telegramToken = env.TELEGRAM_BOT_TOKEN;
        if (env.TELEGRAM_ALLOWED_USERS !== undefined) state.allowed = env.TELEGRAM_ALLOWED_USERS;
        return json({ ok: true, platform: 'telegram', hot_served: false, live: state.live });
      }
      case 'POST /api/messaging/platforms/telegram/test':
        return json({ ok: true, state: 'connected', message: 'Connected. 2 users allowlisted via TELEGRAM_ALLOWED_USERS.', auth_posture: 'allowlist' });
      case 'POST /api/messaging/catalog/irc/install':
        return json({ ok: true, plugin_name: 'irc', platforms: ['irc'], warnings: [] });
      case 'POST /api/messaging/telegram/onboarding/start':
        return json({ pairing_id: 'tg-pair-1', suggested_username: 'scout_bot', deep_link: 'https://t.me/newbot/abc', qr_payload: 'https://t.me/newbot/abc', expires_at: '2026-12-18T12:10:00Z' });
      case 'GET /api/messaging/telegram/onboarding/tg-pair-1':
        if (state.telegramStatus === 'expired') return json({ detail: 'Telegram setup is no longer available.' }, 410);
        return json(state.telegramStatus === 'ready' ? { status: 'ready', bot_username: 'scout_bot', owner_user_id: '42', expires_at: 'x' } : { status: 'waiting', expires_at: 'x' });
      case 'POST /api/messaging/telegram/onboarding/tg-pair-1/apply':
        return json({ ok: true, platform: 'telegram', bot_username: 'scout_bot', needs_restart: false, restart_started: true });
      case 'POST /api/messaging/whatsapp/onboarding/start':
        return json({ pairing_id: 'wa-1', status: 'waiting', qr_payload: '2@abc,def', expires_at: 'x', mode: 'bot', allowed_users: '', account_id: null, account_name: null, account_phone: null, error: null });
      case 'GET /api/messaging/whatsapp/onboarding/wa-1':
        return json({ pairing_id: 'wa-1', status: state.whatsappStatus, qr_payload: null, expires_at: 'x', mode: 'bot', allowed_users: '', account_id: '15551234@s.whatsapp.net', account_name: 'Scout', account_phone: '15551234', error: null });
      case 'POST /api/messaging/whatsapp/onboarding/wa-1/apply':
        return json({ ok: true, platform: 'whatsapp', needs_restart: true, restart_started: false });
      case 'DELETE /api/messaging/whatsapp/onboarding/wa-1':
        return json({ ok: true });
      case 'GET /api/pairing':
        return json({ pending: url.searchParams.get('profile') === 'research' ? state.pending : [], approved: url.searchParams.get('profile') === 'research' ? state.approved : [] });
      case 'POST /api/pairing/approve': {
        const i = state.pending.findIndex((p) => p.request_id === body?.request_id);
        if (i < 0) return json({ detail: 'Pairing request or code not found' }, 404);
        const [p] = state.pending.splice(i, 1);
        state.approved.push({ platform: p?.platform, user_id: p?.user_id, user_name: p?.user_name, approved_at: 1_700_000_000 });
        return json({ ok: true, user: { user_id: p?.user_id } });
      }
      case 'POST /api/pairing/revoke':
        state.approved = state.approved.filter((u) => u.user_id !== body?.user_id);
        return json({ ok: true });
      default:
        return json({ detail: 'Not Found' }, 404);
    }
  };
  return { fetch: fetchImpl, calls, state };
}

describe('messaging platforms and DM pairing against a fake Hermes dashboard', () => {
  let dir: string;
  let db: Db;
  let app: FastifyInstance;
  let stub: StubHermes;
  let hermes: HermesDeps;
  let dash: ReturnType<typeof fakeDashboard>;
  let provider: Recording;
  let admin: { authorization: string };
  let chatOnly: { authorization: string };

  beforeAll(async () => {
    dir = mkdtempSync(join(tmpdir(), 'messaging-'));
    mkdirSync(join(dir, 'profiles', 'research'), { recursive: true });
    writeFileSync(join(dir, '.env'), 'API_SERVER_KEY=key-default\n');
    writeFileSync(join(dir, 'profiles', 'research', '.env'), 'API_SERVER_KEY=key-research\n');
    stub = await createStubHermes({ version: '1.0.3', keys: { '': 'key-default', '/p/research': 'key-research' } });
    await stub.listen();
    const config = loadConfig({ HERMES_URL: stub.url, HERMES_DATA_DIR: dir, NTFY_PUBLIC_URL: 'https://bbb.tail.ts.net:8443', MIN_APP_VERSION: '0.1.0', HERMES_DASHBOARD_URL: DASH, HERMES_DASHBOARD_TOKEN: TOKEN });
    hermes = makeHermesDeps(config);
    db = openDb(':memory:');
    dash = fakeDashboard();
    provider = new Recording();
    app = await buildApp({ config, db, hermes, controlFetch: dash.fetch, collectorIntervalMs: 0, pushProvider: provider });
    await app.ready();
    const pair = (scopes: ('chat' | 'approve' | 'admin')[]): { authorization: string } => {
      const { code } = app.core.devices.createPairingCode({ scopes });
      const r = app.core.devices.pair({ code, deviceName: 'phone', platform: 'android' });
      if (!r.ok) throw new Error('pair failed');
      return { authorization: `Bearer ${r.token}` };
    };
    admin = pair(['chat', 'approve', 'admin']);
    chatOnly = pair(['chat']);
    const reg = await app.inject({ method: 'PUT', url: '/push/registration', headers: admin, payload: { provider: 'unifiedpush', endpoint: TOPIC } });
    expect(reg.statusCode).toBe(204);
    const reg2 = await app.inject({ method: 'PUT', url: '/push/registration', headers: chatOnly, payload: { provider: 'unifiedpush', endpoint: `${TOPIC}x` } });
    expect(reg2.statusCode).toBe(204);
  });
  afterAll(async () => {
    hermes.gate.stop();
    await app.close();
    await stub.close();
    db.close();
    rmSync(dir, { recursive: true, force: true });
  });
  beforeEach(() => {
    dash.calls.length = 0;
    provider.sent.length = 0;
  });

  it('GET /bots/{id}/messaging lists platforms for the bot\'s profile, with no secret and without the companion\'s own', async () => {
    const res = await app.inject({ method: 'GET', url: '/bots/research/messaging', headers: chatOnly });
    expect(res.statusCode).toBe(200);
    expect(res.body).not.toContain(SECRET);
    expect(res.body).not.toContain('redacted');
    expect(res.body).not.toContain('/opt/data');
    const body = res.json<{ platforms: { id: string; fields: { key: string; set: boolean; value: string | null; secret: boolean }[] }[]; available: unknown[]; gatewayRunning: boolean }>();
    expect(body.platforms.map((p) => p.id)).toEqual(['telegram', 'whatsapp']);
    expect(body.platforms[0]?.fields).toEqual([
      expect.objectContaining({ key: 'TELEGRAM_BOT_TOKEN', secret: true, set: true, value: null, label: 'Bot token' }),
      expect.objectContaining({ key: 'TELEGRAM_ALLOWED_USERS', list: true, value: '111,222' }),
    ]);
    expect(body.available).toEqual([{ name: 'irc', title: 'IRC', summary: 'Chat on IRC', badge: 'official', blockedReason: null }]);
    expect(dash.calls[0]).toMatchObject({ path: '/api/messaging/platforms', profile: 'research' });
  });

  it('PUT saves only what changed, and says when a restart is needed', async () => {
    dash.state.live = { applied: false, state: 'pending_restart' };
    const res = await app.inject({ method: 'PUT', url: '/bots/research/messaging/telegram', headers: admin, payload: { values: { TELEGRAM_BOT_TOKEN: '', TELEGRAM_ALLOWED_USERS: '111,222,333' } } });
    expect(res.statusCode).toBe(200);
    expect(res.json()).toEqual({ restartNeeded: true, state: 'pending_restart', detail: null });
    const put = dash.calls.find((c) => c.method === 'PUT');
    expect(put).toMatchObject({ path: '/api/messaging/platforms/telegram', profile: 'research', body: { env: { TELEGRAM_ALLOWED_USERS: '111,222,333' }, clear_env: [], profile: 'research' } });
    expect(dash.state.telegramToken).toBe(SECRET);
    dash.state.live = { applied: true, state: 'connected' };
    const live = await app.inject({ method: 'PUT', url: '/bots/research/messaging/telegram', headers: admin, payload: { enabled: true } });
    expect(live.json()).toMatchObject({ restartNeeded: false });
  });

  it('PUT needs scope admin, and refuses the platforms the companion uses itself', async () => {
    expect((await app.inject({ method: 'PUT', url: '/bots/research/messaging/telegram', headers: chatOnly, payload: { enabled: false } })).statusCode).toBe(403);
    expect((await app.inject({ method: 'PUT', url: '/bots/research/messaging/api_server', headers: admin, payload: { enabled: false } })).statusCode).toBe(404);
    expect((await app.inject({ method: 'PUT', url: '/bots/nobody/messaging/telegram', headers: admin, payload: { enabled: false } })).statusCode).toBe(404);
    expect(dash.calls.filter((c) => c.method === 'PUT')).toHaveLength(0);
  });

  it('POST .../test passes on Hermes\'s verdict', async () => {
    const res = await app.inject({ method: 'POST', url: '/bots/research/messaging/telegram/test', headers: chatOnly });
    expect(res.json()).toEqual({ ok: true, state: 'connected', message: 'Connected. 2 users allowlisted via TELEGRAM_ALLOWED_USERS.', posture: 'allowlist' });
  });

  it('installs a catalog platform into the bot\'s profile', async () => {
    const res = await app.inject({ method: 'POST', url: '/bots/research/messaging/catalog/irc/install', headers: admin });
    expect(res.json()).toEqual({ ok: true, platforms: ['irc'], error: null });
    expect(dash.calls[0]).toMatchObject({ profile: 'research', body: { profile: 'research' } });
  });

  it('Telegram guided setup: start, wait, ready, apply; only for the bot that started it', async () => {
    const start = await app.inject({ method: 'POST', url: '/bots/research/messaging/telegram/setup', headers: admin, payload: { botName: 'Scout' } });
    expect(start.statusCode).toBe(201);
    expect(start.json()).toMatchObject({ setupId: 'tg-pair-1', deepLink: 'https://t.me/newbot/abc', suggestedUsername: 'scout_bot' });
    expect((await app.inject({ method: 'GET', url: '/bots/default/messaging/telegram/setup/tg-pair-1', headers: admin })).statusCode).toBe(404);
    const waiting = await app.inject({ method: 'GET', url: '/bots/research/messaging/telegram/setup/tg-pair-1', headers: admin });
    expect(waiting.json()).toMatchObject({ status: 'waiting' });
    dash.state.telegramStatus = 'ready';
    const ready = await app.inject({ method: 'GET', url: '/bots/research/messaging/telegram/setup/tg-pair-1', headers: admin });
    expect(ready.json()).toEqual({ status: 'ready', botUsername: 'scout_bot', ownerUserId: '42', expiresAt: 'x' });
    const apply = await app.inject({ method: 'POST', url: '/bots/research/messaging/telegram/setup/tg-pair-1/apply', headers: admin, payload: { allowedUserIds: ['42'] } });
    expect(apply.json()).toEqual({ restartNeeded: false, botUsername: 'scout_bot' });
    expect(dash.calls.at(-1)).toMatchObject({ profile: 'research', body: { allowed_user_ids: ['42'], profile: 'research' } });
    expect(apply.body).not.toContain(SECRET);
  });

  it('Telegram setup that expired in Hermes reads as expired', async () => {
    await app.inject({ method: 'POST', url: '/bots/research/messaging/telegram/setup', headers: admin, payload: {} });
    dash.state.telegramStatus = 'expired';
    const res = await app.inject({ method: 'GET', url: '/bots/research/messaging/telegram/setup/tg-pair-1', headers: admin });
    expect(res.json()).toMatchObject({ status: 'expired' });
  });

  it('WhatsApp QR pairing: the QR, then connected, then apply', async () => {
    const start = await app.inject({ method: 'POST', url: '/bots/research/messaging/whatsapp/setup', headers: admin, payload: { mode: 'bot' } });
    expect(start.json()).toMatchObject({ setupId: 'wa-1', status: 'waiting', qrPayload: '2@abc,def' });
    expect(dash.calls[0]).toMatchObject({ profile: 'research', body: { mode: 'bot', profile: 'research', reset_session: false } });
    dash.state.whatsappStatus = 'connected';
    const status = await app.inject({ method: 'GET', url: '/bots/research/messaging/whatsapp/setup/wa-1', headers: admin });
    expect(status.json()).toMatchObject({ status: 'connected', accountPhone: '15551234' });
    const apply = await app.inject({ method: 'POST', url: '/bots/research/messaging/whatsapp/setup/wa-1/apply', headers: admin, payload: {} });
    expect(apply.json()).toEqual({ restartNeeded: true, botUsername: null });
    expect((await app.inject({ method: 'DELETE', url: '/bots/research/messaging/whatsapp/setup/wa-1', headers: admin })).statusCode).toBe(404);
  });

  it('DELETE turns a platform off and clears what was saved', async () => {
    dash.state.enabled = true;
    dash.state.telegramToken = SECRET;
    const res = await app.inject({ method: 'DELETE', url: '/bots/research/messaging/telegram', headers: admin });
    expect(res.statusCode).toBe(200);
    expect(dash.calls.find((c) => c.method === 'PUT')?.body).toEqual({ enabled: false, env: {}, clear_env: ['TELEGRAM_BOT_TOKEN', 'TELEGRAM_ALLOWED_USERS'], profile: 'research' });
    expect(dash.state.telegramToken).toBeNull();
  });

  it('a new pairing request is pushed once to devices that may approve, and shows in GET /pairing-requests', async () => {
    dash.state.pending = [{ platform: 'telegram', request_id: 'req-1', user_id: '555', user_name: 'Ann', age_minutes: 0 }, { platform: 'telegram', request_id: '', user_id: '9', user_name: 'legacy', age_minutes: 3 }];
    await app.core.pairing.tick();
    await new Promise((r) => setTimeout(r, 20));
    expect(provider.sent.map((p) => p.kind)).toEqual(['pairing']);
    expect(provider.sent[0]).toMatchObject({ botId: 'research', preview: 'Someone asked to talk to your bot', inboxItemId: null });
    expect(JSON.stringify(provider.sent[0])).not.toContain('Ann');

    await app.core.pairing.tick();
    await new Promise((r) => setTimeout(r, 20));
    expect(provider.sent).toHaveLength(1);

    const list = await app.inject({ method: 'GET', url: '/pairing-requests', headers: chatOnly });
    expect(list.json()).toEqual([expect.objectContaining({ botId: 'research', platform: 'telegram', requestId: 'req-1', userId: '555', userName: 'Ann' })]);
    const events = db.prepare("SELECT kind, bot_id FROM events WHERE kind = 'pairing.changed'").all();
    expect(events).toContainEqual({ kind: 'pairing.changed', bot_id: 'research' });
  });

  it('approve lets them in; revoke takes it back; a stale request is 410', async () => {
    dash.state.pending = [{ platform: 'telegram', request_id: 'req-2', user_id: '777', user_name: 'Bo', age_minutes: 1 }];
    await app.core.pairing.tick();
    expect((await app.inject({ method: 'POST', url: '/bots/research/messaging/access/approve', headers: chatOnly, payload: { platform: 'telegram', requestId: 'req-2' } })).statusCode).toBe(403);
    const ok = await app.inject({ method: 'POST', url: '/bots/research/messaging/access/approve', headers: admin, payload: { platform: 'telegram', requestId: 'req-2' } });
    expect(ok.statusCode).toBe(204);
    expect(dash.calls.find((c) => c.path === '/api/pairing/approve')?.body).toEqual({ platform: 'telegram', request_id: 'req-2', profile: 'research' });
    expect((await app.inject({ method: 'GET', url: '/pairing-requests', headers: admin })).json()).toEqual([]);

    const access = await app.inject({ method: 'GET', url: '/bots/research/messaging/access', headers: admin });
    expect(access.json<{ approved: unknown[] }>().approved).toContainEqual({ platform: 'telegram', userId: '777', userName: 'Bo', approvedAt: '2023-11-14T22:13:20.000Z' });

    const stale = await app.inject({ method: 'POST', url: '/bots/research/messaging/access/approve', headers: admin, payload: { platform: 'telegram', requestId: 'req-2' } });
    expect(stale.statusCode).toBe(410);

    const revoke = await app.inject({ method: 'POST', url: '/bots/research/messaging/access/revoke', headers: admin, payload: { platform: 'telegram', userId: '777' } });
    expect(revoke.statusCode).toBe(204);
    expect(dash.state.approved.some((u) => u.user_id === '777')).toBe(false);
  });

  it('deny takes a request out of Needs you while Hermes still lists it', async () => {
    dash.state.pending = [{ platform: 'whatsapp', request_id: 'req-3', user_id: '15550000', user_name: '', age_minutes: 0 }];
    await app.core.pairing.tick();
    const res = await app.inject({ method: 'POST', url: '/bots/research/messaging/access/deny', headers: admin, payload: { platform: 'whatsapp', requestId: 'req-3' } });
    expect(res.statusCode).toBe(204);
    expect((await app.inject({ method: 'GET', url: '/pairing-requests', headers: admin })).json()).toEqual([]);
    const access = await app.inject({ method: 'GET', url: '/bots/research/messaging/access', headers: admin });
    expect(access.json<{ pending: unknown[] }>().pending).toEqual([]);
    expect(dash.calls.some((c) => c.path === '/api/pairing/approve')).toBe(false);
  });

  it('a request Hermes no longer lists leaves Needs you', async () => {
    dash.state.pending = [{ platform: 'telegram', request_id: 'req-4', user_id: '1', user_name: '', age_minutes: 0 }];
    await app.core.pairing.tick();
    expect((await app.inject({ method: 'GET', url: '/pairing-requests', headers: admin })).json()).toHaveLength(1);
    dash.state.pending = [];
    expect((await app.inject({ method: 'GET', url: '/pairing-requests', headers: admin })).json()).toEqual([]);
  });
});
