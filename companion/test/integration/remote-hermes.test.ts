import { mkdtempSync, rmSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
import type { FastifyInstance } from 'fastify';
import { afterEach, describe, expect, it } from 'vitest';
import { buildApp, makeHermesDeps, type HermesDeps } from '../../src/app.ts';
import { runDoctor } from '../../src/cli/doctor.ts';
import { loadConfig } from '../../src/config.ts';
import { openDb, type Db } from '../../src/db/db.ts';
import { RemoteProfiles } from '../../src/hermes/remote-profiles.ts';
import { SecretBox } from '../../src/hermes/secretbox.ts';
import { HermesSignIn } from '../../src/hermes/signin.ts';
import { DashboardClient } from '../../src/control/dashboard.ts';
import { PairingWatcher } from '../../src/control/pairing.ts';
import { pairedDevice } from '../support/devices.ts';
import { createFakeHermesWeb, type FakeWeb, type FakeWebState } from '../support/fake-hermes-web.ts';
import { createStubHermes, type StubHermes } from '../support/stub-hermes.ts';

/**
 * HERMES_MODE=remote against a fake Web Access listener and a stub API
 * server: nothing is read from a data folder (docs/design/existing-hermes.md).
 */
const SESSION_TOKEN = 'session-token-for-tests-0123456789abcdef';

interface Rig {
  app: FastifyInstance;
  db: Db;
  hermes: HermesDeps;
  web: FakeWeb;
  api: StubHermes;
  auth: { authorization: string };
  dir: string;
}

const rigs: Rig[] = [];

async function rig(env: Record<string, string>, web: Partial<FakeWebState> = {}): Promise<Rig> {
  const dir = mkdtempSync(join(tmpdir(), 'remote-hermes-'));
  const fake = await createFakeHermesWeb(web);
  await fake.listen();
  const api = await createStubHermes({ version: '1.0.3', keys: { '': 'key-default', '/p/research': 'key-research' } });
  await api.listen();
  const config = loadConfig({ HERMES_MODE: 'remote', HERMES_URL: api.url, HERMES_WEB_URL: fake.url, DATA_DIR: dir, MIN_APP_VERSION: '0.1.0', ...env });
  const db = openDb(':memory:');
  const hermes = makeHermesDeps(config, { db, remoteIntervalMs: 0 });
  await hermes.remote?.profiles.load('test');
  await hermes.gate.check();
  const app = await buildApp({ config, db, hermes, collectorIntervalMs: 0 });
  await app.ready();
  const r = { app, db, hermes, web: fake, api, auth: pairedDevice(db), dir };
  rigs.push(r);
  return r;
}

afterEach(async () => {
  for (const r of rigs.splice(0)) {
    r.hermes.gate.stop();
    r.hermes.remote?.profiles.stop();
    await r.app.close();
    await r.web.close();
    await r.api.close();
    r.db.close();
    rmSync(r.dir, { recursive: true, force: true });
  }
});

type Report = {
  mode: string;
  signIn: { kind: string; signedIn: boolean; fromEnv: boolean; providers: { name: string }[] } | null;
  checks: { id: string; status: string; detail: string | null }[];
  features: { id: string; available: boolean; reason: string | null }[];
  bots: { id: string; ready: boolean; problem: string | null }[];
  consents: { name: string; granted: boolean }[];
};

const check = (r: Report, id: string): string | undefined => r.checks.find((c) => c.id === id)?.status;

describe('an existing Hermes, signed in with a session token (HERMES_WEB_TOKEN)', () => {
  it('reads the bots and their keys over the API and passes every check', async () => {
    const r = await rig({ HERMES_WEB_TOKEN: SESSION_TOKEN }, { sessionToken: SESSION_TOKEN });
    expect(r.hermes.profiles.profiles.map((p) => [p.botId, p.prefix, p.key])).toEqual([
      ['default', '', 'key-default'],
      ['research', '/p/research', 'key-research'],
    ]);
    expect(r.hermes.profiles.approvalsTimeoutSec).toBe(600);
    expect(r.hermes.gate.status()).toMatchObject({ checked: true, standing: 'tested' });

    const res = await r.app.inject({ method: 'GET', url: '/hermes/connection', headers: r.auth });
    expect(res.statusCode).toBe(200);
    const report = res.json<Report>();
    expect(report.mode).toBe('remote');
    expect(report.signIn).toMatchObject({ kind: 'token', signedIn: true, fromEnv: true });
    expect(Object.fromEntries(report.checks.map((c) => [c.id, c.status]))).toEqual({
      reachable: 'ok', web_access: 'ok', signed_in: 'ok', api_server: 'ok', version: 'ok', approvals: 'ok', other_bots: 'ok',
    });
    expect(report.features.every((f) => f.available)).toBe(true);
    expect(report.bots).toEqual([{ id: 'default', ready: true, problem: null }, { id: 'research', ready: true, problem: null }]);

    // The bots reach the app; the chat proxy uses the revealed key.
    const bots = await r.app.inject({ method: 'GET', url: '/bots', headers: r.auth });
    expect(bots.json<{ id: string }[]>().map((b) => b.id)).toEqual(['default', 'research']);
    const models = await r.app.inject({ method: 'GET', url: '/bots/research/hermes/v1/models', headers: r.auth });
    expect(models.statusCode).toBe(200);
    expect(r.api.seen).toContain('GET /p/research/v1/models auth');
  });

  it('serves MEDIA: files through Hermes\'s file API, and refuses key files', async () => {
    const r = await rig({ HERMES_WEB_TOKEN: SESSION_TOKEN }, { sessionToken: SESSION_TOKEN, files: { '/Users/ada/.hermes/cache/chart.png': 'PNGDATA' } });
    const ok = await r.app.inject({ method: 'GET', url: `/bots/default/media?path=${encodeURIComponent('/Users/ada/.hermes/cache/chart.png')}`, headers: r.auth });
    expect(ok.statusCode).toBe(200);
    expect(ok.headers['content-type']).toContain('image/png');
    expect(ok.body).toBe('PNGDATA');
    for (const path of ['/Users/ada/.hermes/.env', '/Users/ada/.ssh/id_ed25519', '/Users/ada/.hermes/missing.png']) {
      const res = await r.app.inject({ method: 'GET', url: `/bots/default/media?path=${encodeURIComponent(path)}`, headers: r.auth });
      expect(res.statusCode).toBe(404);
      expect(res.json()).toMatchObject({ code: 'media_not_found' });
    }
    expect(r.web.seen.filter((s) => s === 'GET /api/files/download')).toHaveLength(2);
  });

  it('degrades features this Hermes does not have, and says why', async () => {
    const r = await rig({ HERMES_WEB_TOKEN: SESSION_TOKEN }, { sessionToken: SESSION_TOKEN, missing: ['/api/cron/jobs', '/api/providers/custom-endpoints'] });
    const report = (await r.app.inject({ method: 'GET', url: '/hermes/connection', headers: r.auth })).json<Report>();
    const byId = Object.fromEntries(report.features.map((f) => [f.id, f]));
    expect(byId.tasks).toEqual({ id: 'tasks', available: false, reason: 'this Hermes version does not have it' });
    expect(byId.local_models?.available).toBe(false);
    expect(byId.chat?.available).toBe(true);
    const caps = await r.app.inject({ method: 'GET', url: '/capabilities', headers: r.auth });
    expect(caps.json<{ features: { hermes: { id: string; available: boolean }[] } }>().features.hermes.find((f) => f.id === 'tasks')?.available).toBe(false);
  });

  it('without gateway.multiplex_profiles offers the main bot only, and refuses new bots with the fix', async () => {
    const r = await rig(
      { HERMES_WEB_TOKEN: SESSION_TOKEN },
      { sessionToken: SESSION_TOKEN, config: { default: { approvals: { mode: 'off' }, gateway: { multiplex_profiles: false } } } },
    );
    expect(r.hermes.profiles.profiles.map((p) => p.botId)).toEqual(['default']);
    const report = (await r.app.inject({ method: 'GET', url: '/hermes/connection', headers: r.auth })).json<Report>();
    expect(report.checks.find((c) => c.id === 'other_bots')).toEqual({ id: 'other_bots', status: 'warn', detail: 'research' });
    expect(check(report, 'approvals')).toBe('warn');
    const create = await r.app.inject({ method: 'POST', url: '/bots', headers: r.auth, payload: { id: 'scout', displayName: 'Scout' } });
    expect(create.statusCode).toBe(409);
    expect(create.json()).toMatchObject({ code: 'hermes_single_profile' });
  });

  it('changes Hermes settings only with confirm: true', async () => {
    const r = await rig(
      { HERMES_WEB_TOKEN: SESSION_TOKEN },
      { sessionToken: SESSION_TOKEN, config: { default: { approvals: { mode: 'off' }, gateway: { multiplex_profiles: false } } } },
    );
    const refused = await r.app.inject({ method: 'POST', url: '/hermes/connection/fixes/approvals', headers: r.auth, payload: { confirm: false } });
    expect(refused.statusCode).toBe(400);
    expect(refused.json()).toMatchObject({ code: 'confirm_required' });
    expect(r.web.state.config.default?.approvals).toEqual({ mode: 'off' });

    const ok = await r.app.inject({ method: 'POST', url: '/hermes/connection/fixes/approvals', headers: r.auth, payload: { confirm: true } });
    expect(ok.json()).toEqual({ restarting: false });
    expect(r.web.state.config.default?.approvals).toEqual({ mode: 'manual' });

    const multiplex = await r.app.inject({ method: 'POST', url: '/hermes/connection/fixes/multiplex', headers: r.auth, payload: { confirm: true } });
    expect(multiplex.json()).toEqual({ restarting: true });
    expect(r.web.state.config.default?.gateway).toEqual({ multiplex_profiles: true });
    expect(r.web.state.restarts).toBe(1);

    const api = await r.app.inject({ method: 'POST', url: '/hermes/connection/fixes/api_server', headers: r.auth, payload: { confirm: true } });
    expect(api.statusCode).toBe(200);
    expect(r.web.state.env.default?.API_SERVER_HOST).toBe('0.0.0.0');
    expect(r.web.state.env.default?.API_SERVER_KEY).toMatch(/^[0-9a-f]{48}$/);
    expect(r.hermes.profiles.keyFor('default')).toBe(r.web.state.env.default?.API_SERVER_KEY);
  });

  it('shares local model servers with every bot only after the user allowed it', async () => {
    const r = await rig({ HERMES_WEB_TOKEN: SESSION_TOKEN }, { sessionToken: SESSION_TOKEN });
    const save = { name: 'oMLX', baseUrl: 'http://mac.local:8000/v1', model: 'qwen', apiKey: 'sk-omlx-0123456789' };
    const first = await r.app.inject({ method: 'POST', url: '/models/endpoints', headers: r.auth, payload: save });
    expect(first.statusCode).toBe(200);
    expect(first.json()).toMatchObject({ id: 'omlx', bots: ['default'] });
    expect(r.web.state.endpoints.research).toBeUndefined();

    const allow = await r.app.inject({ method: 'PUT', url: '/hermes/connection/consents/share_endpoints', headers: r.auth, payload: { granted: true } });
    expect(allow.json()).toEqual({ consents: [{ name: 'share_endpoints', granted: true }, { name: 'mcp_sign_in_redirect', granted: false }] });
    // The saved key is read back through reveal and copied to the bot that lacks it.
    const again = await r.app.inject({ method: 'POST', url: '/models/endpoints', headers: r.auth, payload: { id: 'omlx', name: 'oMLX', baseUrl: 'http://mac.local:8000/v1', model: 'qwen' } });
    expect(again.json()).toMatchObject({ bots: ['default', 'research'] });
    expect(r.web.state.env.research?.OMLX_API_KEY).toBe('sk-omlx-0123456789');
  });

  it('a new bot gets its own API server key, and Hermes (not the companion) gives it the main bot\'s keys', async () => {
    const r = await rig({ HERMES_WEB_TOKEN: SESSION_TOKEN }, { sessionToken: SESSION_TOKEN, env: { default: { API_SERVER_KEY: 'key-default', OPENROUTER_API_KEY: 'sk-or-1' }, research: { API_SERVER_KEY: 'key-research' } } });
    r.api.state.keys['/p/scout'] = 'unknown-yet';
    const putCalls = (): number => r.web.seen.filter((s) => s === 'PUT /api/env').length;
    const res = await r.app.inject({ method: 'POST', url: '/bots', headers: r.auth, payload: { id: 'scout', displayName: 'Scout' } });
    expect(res.statusCode).toBe(201);
    // One write: the bot's own key. No provider keys or MODEL_* from the companion.
    expect(putCalls()).toBe(1);
    expect(r.web.state.env.scout).toMatchObject({ OPENROUTER_API_KEY: 'sk-or-1' });
    expect(r.hermes.profiles.keyFor('scout') ?? r.web.state.env.scout?.API_SERVER_KEY).toBe(r.web.state.env.scout?.API_SERVER_KEY);
  }, 20_000);
});

describe('the other features on an existing Hermes (nothing read from disk, nothing changed unasked)', () => {
  const HOME = '/Users/ada/.hermes';

  it('lists a bot\'s Library through Hermes\'s file listing, opens and deletes through its file API', async () => {
    const r = await rig(
      { HERMES_WEB_TOKEN: SESSION_TOKEN },
      {
        sessionToken: SESSION_TOKEN,
        files: {
          [`${HOME}/cache/images/cat.png`]: 'PNG',
          [`${HOME}/cache/documents/report.pdf`]: 'PDF!',
          [`${HOME}/cache/documents/.hidden/secret.txt`]: 'x',
          [`${HOME}/cache/documents/keys.pem`]: 'x',
          [`${HOME}/profiles/research/cache/images/chart.webp`]: 'WEBP',
        },
      },
    );
    const lib = await r.app.inject({ method: 'GET', url: '/library', headers: r.auth });
    expect(lib.statusCode).toBe(200);
    const items = lib.json<{ botId: string; path: string; kind: string; size: number; origin: string }[]>();
    expect(items.map((i) => [i.botId, i.path, i.kind, i.size, i.origin]).sort()).toEqual([
      ['default', `${HOME}/cache/documents/report.pdf`, 'document', 4, 'folder'],
      ['default', `${HOME}/cache/images/cat.png`, 'image', 3, 'folder'],
      ['research', `${HOME}/profiles/research/cache/images/chart.webp`, 'image', 4, 'folder'],
    ]);
    expect(r.web.seen).toContain('GET /api/files');

    const open = await r.app.inject({ method: 'GET', url: `/bots/default/media?path=${encodeURIComponent(`${HOME}/cache/images/cat.png`)}`, headers: r.auth });
    expect(open.body).toBe('PNG');

    // Another bot's file, a key file, and a path outside the home stay where they are.
    for (const [bot, path] of [['default', `${HOME}/profiles/research/cache/images/chart.webp`], ['default', `${HOME}/cache/documents/keys.pem`], ['default', '/etc/passwd']] as const) {
      const res = await r.app.inject({ method: 'DELETE', url: `/bots/${bot}/library?path=${encodeURIComponent(path)}`, headers: r.auth });
      expect(res.statusCode, path).toBe(404);
    }
    const del = await r.app.inject({ method: 'DELETE', url: `/bots/default/library?path=${encodeURIComponent(`${HOME}/cache/documents/report.pdf`)}`, headers: r.auth });
    expect(del.statusCode).toBe(204);
    expect(r.web.state.files[`${HOME}/cache/documents/report.pdf`]).toBeUndefined();
    expect(r.web.state.files[`${HOME}/cache/documents/keys.pem`]).toBe('x');
  });

  it('reports the other lines\' features, and turns them all off until signed in', async () => {
    const r = await rig({ HERMES_WEB_TOKEN: SESSION_TOKEN }, { sessionToken: SESSION_TOKEN, missing: ['/api/webhooks', '/api/files/download'] });
    const byId = Object.fromEntries((await r.app.inject({ method: 'GET', url: '/hermes/connection', headers: r.auth })).json<Report>().features.map((f) => [f.id, f]));
    for (const id of ['messaging', 'integrations', 'usage', 'voice']) expect(byId[id]?.available, id).toBe(true);
    expect(byId.webhooks).toEqual({ id: 'webhooks', available: false, reason: 'this Hermes version does not have it' });
    // The Library opens files through the file API it lacks.
    expect(byId.library).toMatchObject({ available: false, reason: 'this Hermes version cannot send files' });

    const out = await rig({ HERMES_AUTH: 'password' });
    const off = (await out.app.inject({ method: 'GET', url: '/hermes/connection', headers: out.auth })).json<Report>().features;
    for (const id of ['library', 'messaging', 'integrations', 'webhooks', 'usage', 'voice']) {
      expect(off.find((f) => f.id === id), id).toEqual({ id, available: false, reason: 'not signed in to Hermes' });
    }
  });

  it('watches for pairing requests once the user signs in, even when it started signed out', async () => {
    const r = await rig({ HERMES_AUTH: 'password' }, { pairing: { default: [{ platform: 'telegram', request_id: 'req-0001', user_id: '42', user_name: 'Bo', age_minutes: 1 }] } });
    const watcher = new PairingWatcher(r.app.core.controlDeps, 20);
    watcher.start();
    try {
      await new Promise((res) => setTimeout(res, 60));
      expect(r.web.seen).not.toContain('GET /api/pairing');
      await r.app.inject({ method: 'POST', url: '/hermes/connection/sign-in', headers: r.auth, payload: { username: 'ada', password: 'correct horse' } });
      await expect.poll(() => (r.db.prepare('SELECT request_id FROM pairing_requests').all() as { request_id: string }[]).map((x) => x.request_id), { timeout: 2000 }).toEqual(['req-0001']);
    } finally {
      watcher.stop();
    }
  });

  it('changes an MCP server\'s sign-in return address only after the user allowed it', async () => {
    const r = await rig(
      { HERMES_WEB_TOKEN: SESSION_TOKEN, PUBLIC_URL: 'https://bbb.tail.ts.net' },
      { sessionToken: SESSION_TOKEN, mcp: { default: [{ name: 'linear', url: 'https://mcp.linear.app/mcp', auth: 'oauth' }] } },
    );
    const refused = await r.app.inject({ method: 'POST', url: '/mcp-servers/linear/sign-in', headers: r.auth, payload: {} });
    expect(refused.statusCode).toBe(409);
    expect(refused.json()).toMatchObject({ code: 'consent_required' });
    expect(r.web.seen).not.toContain('PUT /api/config');
    expect(r.web.seen).not.toContain('POST /api/mcp/servers/linear/auth');

    await r.app.inject({ method: 'PUT', url: '/hermes/connection/consents/mcp_sign_in_redirect', headers: r.auth, payload: { granted: true } });
    const ok = await r.app.inject({ method: 'POST', url: '/mcp-servers/linear/sign-in', headers: r.auth, payload: {} });
    expect(ok.statusCode).toBe(201);
    expect(r.web.state.config.default).toMatchObject({ mcp_servers: { linear: { oauth: { redirect_uri: 'https://bbb.tail.ts.net/mcp-servers/linear/oauth-callback' } } } });
  });
});

describe('an existing Hermes, signed in with a username and password', () => {
  it('starts signed out, signs in from the app, keeps the tokens sealed, and renews them', async () => {
    const r = await rig({ HERMES_AUTH: 'password' }, { accessTtlSec: 30 });
    let report = (await r.app.inject({ method: 'GET', url: '/hermes/connection', headers: r.auth })).json<Report>();
    expect(report.signIn).toMatchObject({ kind: 'password', signedIn: false, providers: [{ name: 'basic' }] });
    expect(check(report, 'signed_in')).toBe('missing');
    expect(report.bots).toEqual([{ id: 'default', ready: false, problem: expect.stringContaining('sign in') as string }]);
    const signedOutCall = await r.app.inject({ method: 'GET', url: '/bots/default/setup', headers: r.auth });
    expect(signedOutCall.json()).toMatchObject({ code: 'hermes_signed_out' });

    const wrong = await r.app.inject({ method: 'POST', url: '/hermes/connection/sign-in', headers: r.auth, payload: { username: 'ada', password: 'nope' } });
    expect(wrong.statusCode).toBe(400);
    expect(wrong.json()).toMatchObject({ code: 'hermes_sign_in_refused' });

    const ok = await r.app.inject({ method: 'POST', url: '/hermes/connection/sign-in', headers: r.auth, payload: { username: 'ada', password: 'correct horse' } });
    expect(ok.statusCode).toBe(200);
    report = ok.json<Report>();
    expect(report.signIn).toMatchObject({ kind: 'password', signedIn: true, fromEnv: false });
    expect(check(report, 'signed_in')).toBe('ok');
    expect(report.bots.map((b) => [b.id, b.ready])).toEqual([['default', true], ['research', true]]);

    // Sealed at rest: no token or password in the database.
    const row = r.db.prepare('SELECT sealed FROM hermes_auth').get() as { sealed: string };
    expect(row.sealed).toMatch(/^v1\./);
    expect(row.sealed).not.toMatch(/at-|rt-|correct horse/);

    // A 30 s token is not renewed on every call (half way through its life at the earliest).
    await r.app.inject({ method: 'GET', url: '/hermes/connection', headers: r.auth });
    expect(r.web.state.refreshes).toBe(0);

    const out = await r.app.inject({ method: 'DELETE', url: '/hermes/connection/sign-in', headers: r.auth });
    expect(out.statusCode).toBe(204);
    expect((await r.app.inject({ method: 'GET', url: '/hermes/connection', headers: r.auth })).json<Report>().signIn?.signedIn).toBe(false);
  });

  it('refuses a token sign-in in password mode', async () => {
    const r = await rig({ HERMES_AUTH: 'password' });
    const res = await r.app.inject({ method: 'PUT', url: '/hermes/connection/token', headers: r.auth, payload: { token: SESSION_TOKEN } });
    expect(res.statusCode).toBe(409);
    expect(res.json()).toMatchObject({ code: 'wrong_sign_in' });
  });
});

describe('an existing Hermes, signed in with a session token entered in the app', () => {
  it('checks the token with Hermes before keeping it', async () => {
    const r = await rig({ HERMES_AUTH: 'token' }, { sessionToken: SESSION_TOKEN });
    const bad = await r.app.inject({ method: 'PUT', url: '/hermes/connection/token', headers: r.auth, payload: { token: 'not-the-token-0123456789' } });
    expect(bad.statusCode).toBe(400);
    const ok = await r.app.inject({ method: 'PUT', url: '/hermes/connection/token', headers: r.auth, payload: { token: SESSION_TOKEN } });
    expect(ok.statusCode).toBe(200);
    expect(ok.json<Report>().signIn).toMatchObject({ kind: 'token', signedIn: true, fromEnv: false });
    expect(ok.json<Report>().bots.map((b) => b.id)).toEqual(['default', 'research']);
  });
});

describe('an existing Hermes, signed in through the browser (OIDC)', () => {
  it('gives the app a sign-in page with its loopback redirect, and redeems the code it hands back', async () => {
    const r = await rig({ HERMES_AUTH: 'browser', HERMES_WEB_PUBLIC_URL: 'https://hermes.tail.ts.net' }, { providers: [{ name: 'self-hosted', display_name: 'Self-Hosted OIDC', supports_password: false }] });
    const badRedirect = await r.app.inject({ method: 'POST', url: '/hermes/connection/sign-in/browser', headers: r.auth, payload: { redirectUri: 'https://evil.example/cb' } });
    expect(badRedirect.statusCode).toBe(400);

    const start = await r.app.inject({ method: 'POST', url: '/hermes/connection/sign-in/browser', headers: r.auth, payload: { redirectUri: 'http://127.0.0.1:53682/callback' } });
    expect(start.statusCode).toBe(200);
    const { authorizeUrl, state } = start.json<{ authorizeUrl: string; state: string }>();
    expect(authorizeUrl.startsWith('https://hermes.tail.ts.net/auth/native/authorize?')).toBe(true);
    expect(new URL(authorizeUrl).searchParams.get('code_verifier')).toBeNull();

    // The phone's browser: the same sign-in page, on the address the fake listens at.
    const phone = await fetch(authorizeUrl.replace('https://hermes.tail.ts.net', r.web.url), { redirect: 'manual' });
    expect(phone.status).toBe(302);
    const back = new URL(phone.headers.get('location') ?? '');
    expect(back.origin).toBe('http://127.0.0.1:53682');
    expect(back.searchParams.get('state')).toBe(state);

    const done = await r.app.inject({ method: 'POST', url: '/hermes/connection/sign-in/browser/complete', headers: r.auth, payload: { code: back.searchParams.get('code'), state } });
    expect(done.statusCode).toBe(200);
    expect(done.json<Report>().signIn).toMatchObject({ kind: 'browser', signedIn: true });

    const replay = await r.app.inject({ method: 'POST', url: '/hermes/connection/sign-in/browser/complete', headers: r.auth, payload: { code: back.searchParams.get('code'), state } });
    expect(replay.statusCode).toBe(400);
    expect(replay.json()).toMatchObject({ code: 'sign_in_expired' });
  });
});

describe('RemoteProfiles', () => {
  it('reads at most four keys per 30 s (Hermes allows five) and fills in the rest later', async () => {
    const names = ['default', 'a1', 'a2', 'a3', 'a4', 'a5'];
    const web = await createFakeHermesWeb({ sessionToken: SESSION_TOKEN, profiles: names, env: Object.fromEntries(names.map((n) => [n, { API_SERVER_KEY: `key-${n}` }])) });
    await web.listen();
    try {
      let t = 1_000_000;
      const source = new RemoteProfiles({ dashboard: new DashboardClient({ url: web.url, token: SESSION_TOKEN }), apiKey: null, intervalMs: 0, now: () => t, revealWindowMs: 30_000 });
      let snap = await source.load('first');
      expect(snap.profiles.filter((p) => p.key !== null).map((p) => p.botId)).toEqual(['default', 'a1', 'a2', 'a3']);
      expect(snap.errors.some((e) => e.includes('waiting to read its API key'))).toBe(true);
      expect(web.state.reveals).toBe(4);
      t += 31_000;
      web.state.clockOffsetMs = 31_000;
      snap = await source.load('later');
      expect(snap.profiles.every((p) => p.key !== null)).toBe(true);
      expect(web.state.reveals).toBe(6);
      source.stop();
    } finally {
      await web.close();
    }
  });

  it('uses HERMES_API_KEY for the main bot instead of reading it', async () => {
    const web = await createFakeHermesWeb({ sessionToken: SESSION_TOKEN, env: { default: {}, research: { API_SERVER_KEY: 'key-research' } } });
    await web.listen();
    try {
      const source = new RemoteProfiles({ dashboard: new DashboardClient({ url: web.url, token: SESSION_TOKEN }), apiKey: 'key-from-env-0123456789', intervalMs: 0 });
      const snap = await source.load('first');
      expect(snap.profiles.map((p) => p.key)).toEqual(['key-from-env-0123456789', 'key-research']);
      expect(web.state.reveals).toBe(1);
      source.stop();
    } finally {
      await web.close();
    }
  });
});

describe('HermesSignIn', () => {
  it('renews an access token before it expires and once on a 401, and forgets a sign-in Hermes will not renew', async () => {
    const web = await createFakeHermesWeb({ accessTtlSec: 600 });
    await web.listen();
    const db = openDb(':memory:');
    try {
      let t = Date.now();
      let changes = 0;
      const signIn = new HermesSignIn({
        remote: { webUrl: web.url, webPublicUrl: web.url, auth: 'password', token: null, apiKey: null },
        db,
        box: new SecretBox(Buffer.alloc(32, 7)),
        now: () => t,
        onChange: () => { changes++; },
      });
      await signIn.signInPassword('ada', 'correct horse');
      expect(changes).toBe(1);
      const first = signIn.current();
      expect(first).toMatch(/^at-/);

      // Well before expiry: the same token.
      expect(await signIn.fresh()).toBe(first);
      expect(web.state.refreshes).toBe(0);
      // Within a minute of expiry: renewed first; a renewal is not a new sign-in.
      t += 550_000;
      const second = await signIn.fresh();
      expect(second).not.toBe(first);
      expect(web.state.refreshes).toBe(1);
      expect(changes).toBe(1);

      // A 401 from Hermes: the dashboard client renews once and retries.
      const dash = new DashboardClient({ url: web.url, token: signIn });
      web.dropAccessTokens();
      await expect(dash.get('/api/auth/me')).resolves.toMatchObject({ display_name: 'Ada' });
      expect(web.state.refreshes).toBe(2);

      // Another process used the refresh token: Hermes refuses to renew, the sign-in is forgotten.
      const sealed = (db.prepare('SELECT sealed FROM hermes_auth').get() as { sealed: string }).sealed;
      const stored = JSON.parse(new SecretBox(Buffer.alloc(32, 7)).open(sealed) ?? '{}') as { refreshToken: string };
      await fetch(`${web.url}/auth/native/refresh`, { method: 'POST', headers: { 'content-type': 'application/json' }, body: JSON.stringify({ refresh_token: stored.refreshToken }) });
      t += 600_000;
      expect(await signIn.fresh()).toBeNull();
      expect(signIn.status().signedIn).toBe(false);
      expect(changes).toBe(2);
      await expect(dash.get('/api/auth/me')).rejects.toMatchObject({ code: 'hermes_signed_out' });
    } finally {
      db.close();
      await web.close();
    }
  });

  it('opens nothing sealed with another key', () => {
    const a = new SecretBox(Buffer.alloc(32, 1));
    const b = new SecretBox(Buffer.alloc(32, 2));
    const sealed = a.seal('at-secret');
    expect(sealed).not.toContain('at-secret');
    expect(a.open(sealed)).toBe('at-secret');
    expect(b.open(sealed)).toBeNull();
    expect(a.open(`${sealed.slice(0, -2)}AA`)).toBeNull();
    expect(a.open('plain')).toBeNull();
  });
});

describe('companion doctor in remote mode', () => {
  it('reads the bots over the API and tries their keys; says when no one is signed in', async () => {
    const dir = mkdtempSync(join(tmpdir(), 'remote-doctor-'));
    const web = await createFakeHermesWeb({ sessionToken: SESSION_TOKEN });
    const api = await createStubHermes({ version: '1.0.3', keys: { '': 'key-default', '/p/research': 'key-research' } });
    await Promise.all([web.listen(), api.listen()]);
    try {
      const base = { HERMES_MODE: 'remote', HERMES_URL: api.url, HERMES_WEB_URL: web.url, DATA_DIR: dir, MIN_APP_VERSION: '0.1.0' };
      const lines = (checks: { name: string; status: string; detail: string }[]): Record<string, string> => Object.fromEntries(checks.map((c) => [c.name, c.status]));
      const ok = lines(await runDoctor({ config: loadConfig({ ...base, HERMES_WEB_TOKEN: SESSION_TOKEN }), timeoutMs: 2000 }));
      expect(ok).toMatchObject({ 'hermes sign-in': 'OK', 'hermes reachable': 'OK', 'hermes version': 'OK', 'hermes key: default': 'OK', 'hermes key: research': 'OK' });
      const out = lines(await runDoctor({ config: loadConfig({ ...base, HERMES_AUTH: 'password' }), timeoutMs: 2000 }));
      expect(out).toMatchObject({ 'hermes sign-in': 'FAIL', 'hermes key: default': 'FAIL' });
      expect(out['hermes key: research']).toBeUndefined();
    } finally {
      await Promise.all([web.close(), api.close()]);
      rmSync(dir, { recursive: true, force: true });
    }
  });
});
