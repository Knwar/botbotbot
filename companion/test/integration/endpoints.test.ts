import { mkdirSync, mkdtempSync, readFileSync, rmSync, writeFileSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
import type { FastifyInstance } from 'fastify';
import { afterAll, beforeAll, beforeEach, describe, expect, it } from 'vitest';
import { buildApp, makeHermesDeps, type HermesDeps } from '../../src/app.ts';
import { loadConfig } from '../../src/config.ts';
import { isLoopbackUrl } from '../../src/control/endpoints.ts';
import { SECRET_PLACEHOLDER } from '../../src/control/secrets.ts';
import { openDb, type Db } from '../../src/db/db.ts';
import { parseDotenv } from '../../src/hermes/profiles.ts';
import { pairedDevice } from '../support/devices.ts';
import { createStubHermes, type StubHermes } from '../support/stub-hermes.ts';

const DASH = 'http://dash.test';
const TOKEN = 'dashboard-token-for-tests-0123456789abcdef';
const SECRET = 'sk-local-secret-0123456789';

interface Call {
  method: string;
  path: string;
  profile: string | null;
  body: unknown;
}

interface Entry {
  name: string;
  base_url: string;
  model: string;
  models: string[];
  api_mode?: string;
  key_env?: string;
}

/**
 * Hermes's dashboard as the local-model-server routes use it. Custom endpoints
 * are kept per profile, the way Hermes keeps them in each profile's
 * config.yaml; a key goes to the profile's .env (in the temp data dir, where
 * the companion reads it) behind `key_env`.
 */
function fakeDashboard(dir: string, clock: { t: number }) {
  const calls: Call[] = [];
  const state = {
    endpoints: {} as Record<string, Record<string, Entry>>,
    models: { default: { provider: 'anthropic', model: 'claude-sonnet' }, research: { provider: 'anthropic', model: 'claude-sonnet' } } as Record<string, { provider: string; model: string }>,
    cron: {} as Record<string, unknown>,
  };
  const envFile = (profile: string): string => (profile === 'default' ? join(dir, '.env') : join(dir, 'profiles', profile, '.env'));
  const setEnv = (profile: string, key: string, value: string | null): void => {
    let env: Record<string, string>;
    try {
      env = parseDotenv(readFileSync(envFile(profile), 'utf8'));
    } catch {
      env = {};
    }
    if (value === null) Reflect.deleteProperty(env, key);
    else env[key] = value;
    writeFileSync(envFile(profile), Object.entries(env).map(([k, v]) => `${k}=${v}\n`).join(''));
  };
  const list = (profile: string) => {
    const cur = state.models[profile]?.provider ?? '';
    return {
      endpoints: Object.entries(state.endpoints[profile] ?? {}).map(([id, e]) => ({
        id, name: e.name, base_url: e.base_url, model: e.model, models: e.models, api_mode: e.api_mode ?? '', context_length: null, discover_models: true,
        has_api_key: e.key_env !== undefined, api_key_preview: e.key_env === undefined ? null : `\${${e.key_env}}`, is_current: cur === id, source: 'providers',
      })),
      current: { provider: cur, model: state.models[profile]?.model ?? '', base_url: '' },
    };
  };
  const answer = (input: string | URL | Request, init?: RequestInit): Response => {
    const url = new URL(typeof input === 'string' ? input : input instanceof URL ? input.href : input.url);
    const method = init?.method ?? 'GET';
    const body: unknown = typeof init?.body === 'string' ? JSON.parse(init.body) : undefined;
    const profile = url.searchParams.get('profile') ?? 'default';
    calls.push({ method, path: url.pathname, profile: url.searchParams.get('profile'), body });
    if (url.origin !== DASH) return Response.json({ data: [] });
    if (new Headers(init?.headers).get('authorization') !== `Bearer ${TOKEN}`) return Response.json({ detail: 'no' }, { status: 401 });
    const modelPut = /^\/api\/profiles\/([^/]+)\/model$/.exec(url.pathname);
    if (method === 'PUT' && modelPut !== null) {
      state.models[decodeURIComponent(modelPut[1] ?? '')] = body as { provider: string; model: string };
      return Response.json({ ok: true });
    }
    const del = /^\/api\/providers\/custom-endpoints\/([^/]+)$/.exec(url.pathname);
    if (method === 'DELETE' && del !== null) {
      const id = decodeURIComponent(del[1] ?? '');
      const e = state.endpoints[profile]?.[id];
      if (e === undefined) return Response.json({ detail: 'custom endpoint not found' }, { status: 404 });
      Reflect.deleteProperty(state.endpoints[profile] ?? {}, id);
      if (e.key_env !== undefined) setEnv(profile, e.key_env, null);
      return Response.json({ ...list(profile), ok: true });
    }
    switch (`${method} ${url.pathname}`) {
      case 'GET /api/profiles':
        return Response.json({ profiles: Object.entries(state.models).map(([name, m]) => ({ name, ...m })) });
      case 'POST /api/profiles': {
        const name = (body as { name: string }).name;
        mkdirSync(join(dir, 'profiles', name), { recursive: true });
        writeFileSync(join(dir, 'profiles', name, '.env'), '');
        state.models[name] = { provider: 'anthropic', model: 'claude-sonnet' };
        return Response.json({ ok: true });
      }
      case 'PUT /api/env': {
        const b = body as { key: string; value: string; profile: string };
        setEnv(b.profile, b.key, b.value);
        return Response.json({ ok: true });
      }
      case 'GET /api/config':
        return Response.json({ cron: state.cron });
      case 'GET /api/env':
        return Response.json({});
      case 'GET /api/providers/oauth':
        return Response.json({ providers: [] });
      case 'GET /api/model/options':
        return Response.json({
          provider: state.models.default?.provider,
          model: state.models.default?.model,
          providers: [
            { slug: 'anthropic', name: 'Anthropic', models: ['claude-sonnet'], authenticated: true, source: 'canonical', is_user_defined: false },
            { slug: 'lmstudio', name: 'LM Studio', models: [], authenticated: false, source: 'canonical', is_user_defined: false },
            ...Object.entries(state.endpoints.default ?? {}).map(([id, e]) => ({ slug: id, name: e.name, models: e.models, authenticated: true, source: 'user-config', is_user_defined: true, api_url: e.base_url })),
          ],
        });
      case 'GET /api/providers/custom-endpoints':
        return Response.json(list(profile));
      case 'POST /api/providers/custom-endpoints': {
        const b = body as { id: string; name: string; base_url: string; model: string; models?: string[]; api_key?: string; api_mode?: string };
        const id = b.id || b.name.toLowerCase().replace(/[^a-z0-9_-]+/g, '-');
        const mine = (state.endpoints[profile] ??= {});
        const old = mine[id];
        const entry: Entry = { ...(old ?? {}), name: b.name, base_url: b.base_url, model: b.model, models: [...new Set([...(old?.models ?? []), ...(b.models ?? []), b.model])] };
        if (b.api_mode !== undefined) entry.api_mode = b.api_mode;
        if (old?.key_env !== undefined && new URL(old.base_url).origin !== new URL(b.base_url).origin && b.api_key === undefined) {
          return Response.json({ detail: `The saved API key is for ${old.base_url}, not ${b.base_url}. Enter the API key for the new address to save this change.` }, { status: 400 });
        }
        const keyEnv = `HERMES_PROVIDER_${id.toUpperCase().replace(/[^A-Z0-9]+/g, '_')}_API_KEY`;
        if (b.api_key !== undefined && b.api_key !== '') {
          setEnv(profile, keyEnv, b.api_key);
          entry.key_env = keyEnv;
        } else if (b.api_key === '') {
          setEnv(profile, keyEnv, null);
          Reflect.deleteProperty(entry, 'key_env');
        }
        mine[id] = entry;
        return Response.json({ ...list(profile), ok: true, id });
      }
      case 'POST /api/providers/custom-endpoints/validate': {
        const b = body as { base_url: string; api_key?: string };
        const u = b.base_url;
        if (u.includes('refused') || /localhost|127\.0\.0\.1/.test(u)) return Response.json({ ok: false, reachable: false, message: `Could not reach ${u}/models.`, models: [] });
        if (u.includes('slow')) {
          clock.t += 16_000;
          return Response.json({ ok: false, reachable: false, message: `Could not reach ${u}/models.`, models: [] });
        }
        if (u.includes('locked') && b.api_key !== SECRET) return Response.json({ ok: false, reachable: true, message: 'The endpoint rejected the API key.', models: [] });
        if (u.includes('wrongpath')) return Response.json({ ok: false, reachable: true, message: 'Endpoint returned HTTP 404.', models: [] });
        if (u.includes('empty')) return Response.json({ ok: false, reachable: true, message: `Connected to ${u}/models, but it advertised no models. Start a model on that endpoint and try again.`, models: [], resolved_base_url: u });
        if (u.includes('html')) return Response.json({ ok: false, reachable: true, message: `Connected to ${u}/models, but it returned text/html instead of a JSON model list — the URL may be an SPA catch-all.`, models: [], resolved_base_url: u });
        if (u.includes('responses')) return Response.json({ ok: false, reachable: true, message: `${u}/models answered, but POST /chat/completions returned HTTP 404: this host does not serve the Chat Completions API. Pick the API mode it does serve.`, models: ['m1'], resolved_base_url: u });
        const resolved = u.endsWith('/v1') ? u : `${u}/v1`;
        return Response.json({ ok: true, reachable: true, message: '', models: ['qwen3-30b', 'gemma-3-12b'], model_details: [], transport_checked: 'chat_completions', resolved_base_url: resolved });
      }
      default:
        return Response.json({ detail: 'Not Found' }, { status: 404 });
    }
  };
  return { fetch: (input: string | URL | Request, init?: RequestInit) => Promise.resolve(answer(input, init)), calls, state };
}

class NoSocket extends EventTarget {
  readyState = 0;
  constructor() {
    super();
    setTimeout(() => this.dispatchEvent(new Event('error')), 0);
  }
  send(): void {}
  close(): void {}
}

function makeDataDir(): string {
  const dir = mkdtempSync(join(tmpdir(), 'endpoints-'));
  mkdirSync(join(dir, 'profiles', 'research'), { recursive: true });
  writeFileSync(join(dir, '.env'), 'API_SERVER_KEY=key-default\n');
  writeFileSync(join(dir, 'profiles', 'research', '.env'), 'API_SERVER_KEY=key-research\n');
  return dir;
}

describe('local model servers against a fake Hermes dashboard', () => {
  let dir: string;
  let db: Db;
  let app: FastifyInstance;
  let stub: StubHermes;
  let hermes: HermesDeps;
  let auth: { authorization: string };
  let dash: ReturnType<typeof fakeDashboard>;
  const clock = { t: 1_000_000 };

  beforeAll(async () => {
    dir = makeDataDir();
    stub = await createStubHermes({ version: '1.0.3', keys: { '': 'key-default', '/p/research': 'key-research' } });
    await stub.listen();
    const config = loadConfig({ HERMES_URL: stub.url, HERMES_DATA_DIR: dir, NTFY_PUBLIC_URL: 'https://bbb.tail.ts.net:8443', MIN_APP_VERSION: '0.1.0', HERMES_DASHBOARD_URL: DASH, HERMES_DASHBOARD_TOKEN: TOKEN, MACHINE_NAME: 'mac-mini' });
    hermes = makeHermesDeps(config);
    db = openDb(':memory:');
    dash = fakeDashboard(dir, clock);
    app = await buildApp({ config, db, hermes, controlFetch: dash.fetch, collectorIntervalMs: 0, now: () => clock.t, WebSocketImpl: NoSocket as unknown as typeof WebSocket });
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
  beforeEach(() => {
    dash.calls.length = 0;
  });

  const env = (profile: string): Record<string, string> => parseDotenv(readFileSync(profile === 'default' ? join(dir, '.env') : join(dir, 'profiles', profile, '.env'), 'utf8'));

  it('tests a server from Hermes and lists its models', async () => {
    const res = await app.inject({ method: 'POST', url: '/models/endpoints/test', headers: auth, payload: { baseUrl: 'http://host.docker.internal:8000/' } });
    expect(res.statusCode).toBe(200);
    expect(res.json()).toEqual({ ok: true, reachable: true, problem: null, message: null, models: ['qwen3-30b', 'gemma-3-12b'], baseUrl: 'http://host.docker.internal:8000/v1' });
    const sent = dash.calls.find((c) => c.path === '/api/providers/custom-endpoints/validate');
    expect(sent?.body).toEqual({ name: 'test', base_url: 'http://host.docker.internal:8000', model: '' });
  });

  it('names what went wrong in a way the app can explain', async () => {
    const problem = async (baseUrl: string, apiKey?: string) => {
      const res = await app.inject({ method: 'POST', url: '/models/endpoints/test', headers: auth, payload: { baseUrl, ...(apiKey === undefined ? {} : { apiKey }) } });
      expect(res.statusCode).toBe(200);
      return res.json<{ ok: boolean; problem: string | null; message: string | null }>();
    };
    expect((await problem('http://localhost:8000/v1')).problem).toBe('loopback');
    expect((await problem('http://127.0.0.1:1234/v1')).problem).toBe('loopback');
    expect((await problem('http://refused.lan:8000/v1')).problem).toBe('unreachable');
    expect((await problem('http://slow.lan:8000/v1')).problem).toBe('timeout');
    expect((await problem('http://locked.lan:8000/v1')).problem).toBe('auth');
    expect((await problem('http://wrongpath.lan:8000')).problem).toBe('not_found');
    expect((await problem('http://empty.lan:8000/v1')).problem).toBe('no_models');
    expect((await problem('http://html.lan:8000/v1')).problem).toBe('not_openai');
    const wrong = await problem('http://responses.lan:8000/v1');
    expect(wrong).toMatchObject({ ok: false, problem: 'wrong_api' });
    expect(wrong.message).toContain('Chat Completions');
  });

  it('refuses a URL that is not http(s)', async () => {
    const res = await app.inject({ method: 'POST', url: '/models/endpoints/test', headers: auth, payload: { baseUrl: 'ftp://nas.lan/models' } });
    expect(res.statusCode).toBe(400);
  });

  it('adds a server to every bot, its key in each bot\'s .env and never in an answer', async () => {
    const res = await app.inject({
      method: 'POST', url: '/models/endpoints', headers: auth,
      payload: { name: 'oMLX', baseUrl: 'http://locked.lan:8000/v1/', model: 'qwen3-30b', models: ['qwen3-30b', 'gemma-3-12b'], apiKey: ` ${SECRET} ` },
    });
    expect(res.statusCode).toBe(200);
    expect(res.body).not.toContain(SECRET);
    expect(res.json()).toEqual({
      id: 'omlx', name: 'oMLX', baseUrl: 'http://locked.lan:8000/v1', model: 'qwen3-30b', models: ['qwen3-30b', 'gemma-3-12b'], apiMode: '',
      hasApiKey: true, isDefault: false, editable: true, bots: ['default', 'research'],
    });
    const posts = dash.calls.filter((c) => c.method === 'POST' && c.path === '/api/providers/custom-endpoints');
    expect(posts.map((c) => c.profile)).toEqual(['default', 'research']);
    expect(posts[0]?.body).toMatchObject({ id: 'omlx', name: 'oMLX', base_url: 'http://locked.lan:8000/v1', model: 'qwen3-30b', api_key: SECRET, make_default: false });
    expect(env('default').HERMES_PROVIDER_OMLX_API_KEY).toBe(SECRET);
    expect(env('research').HERMES_PROVIDER_OMLX_API_KEY).toBe(SECRET);

    const listed = await app.inject({ method: 'GET', url: '/models/endpoints', headers: auth });
    expect(listed.statusCode).toBe(200);
    expect(listed.body).not.toContain(SECRET);
    expect(listed.json()).toHaveLength(1);

    // Its models show in the pickers as an endpoint.
    const models = await app.inject({ method: 'GET', url: '/models', headers: auth });
    expect(models.json<{ providers: { id: string }[] }>().providers).toContainEqual({ id: 'omlx', name: 'oMLX', kind: 'endpoint', status: 'connected', keyName: null, models: ['qwen3-30b', 'gemma-3-12b'], isDefault: false });
  });

  it('tests a saved server with its saved key when the app sends none', async () => {
    const res = await app.inject({ method: 'POST', url: '/models/endpoints/test', headers: auth, payload: { id: 'omlx', baseUrl: 'http://locked.lan:8000/v1', apiKey: SECRET_PLACEHOLDER } });
    expect(res.json()).toMatchObject({ ok: true, problem: null });
    expect(res.body).not.toContain(SECRET);
  });

  it('a second server with the same name gets its own id; a built-in provider\'s name is not taken', async () => {
    const twin = await app.inject({ method: 'POST', url: '/models/endpoints', headers: auth, payload: { name: 'oMLX', baseUrl: 'http://studio.lan:8000/v1', model: 'm' } });
    expect(twin.json()).toMatchObject({ id: 'omlx-local', hasApiKey: false });
    const lm = await app.inject({ method: 'POST', url: '/models/endpoints', headers: auth, payload: { name: 'LM Studio', baseUrl: 'http://pc.lan:1234/v1', model: 'm' } });
    expect(lm.json()).toMatchObject({ id: 'lm-studio' });
    const ls = await app.inject({ method: 'POST', url: '/models/endpoints', headers: auth, payload: { name: 'lmstudio', baseUrl: 'http://pc.lan:1234/v1', model: 'm' } });
    expect(ls.json()).toMatchObject({ id: 'lmstudio-local' });
    for (const id of ['omlx-local', 'lm-studio', 'lmstudio-local']) {
      expect((await app.inject({ method: 'DELETE', url: `/models/endpoints/${id}`, headers: auth })).statusCode).toBe(204);
    }
  });

  it('keeps the saved key on an edit, and gives it to a bot that lacked the server', async () => {
    Reflect.deleteProperty(dash.state.endpoints.research ?? {}, 'omlx');
    const res = await app.inject({ method: 'POST', url: '/models/endpoints', headers: auth, payload: { id: 'omlx', name: 'Mac Studio', baseUrl: 'http://locked.lan:8000/v1', model: 'gemma-3-12b', apiKey: SECRET_PLACEHOLDER } });
    expect(res.statusCode).toBe(200);
    expect(res.json()).toMatchObject({ id: 'omlx', name: 'Mac Studio', model: 'gemma-3-12b', hasApiKey: true, bots: ['default', 'research'] });
    const posts = dash.calls.filter((c) => c.method === 'POST' && c.path === '/api/providers/custom-endpoints');
    expect(posts[0]?.body).not.toHaveProperty('api_key'); // default has it: Hermes keeps it
    expect(posts[1]?.body).toMatchObject({ api_key: SECRET }); // research did not: copied from default's .env
  });

  it('passes on Hermes\'s refusal to send a saved key to another host', async () => {
    const res = await app.inject({ method: 'POST', url: '/models/endpoints', headers: auth, payload: { id: 'omlx', name: 'Mac Studio', baseUrl: 'http://other.lan:8000/v1', model: 'gemma-3-12b' } });
    expect(res.statusCode).toBe(400);
    expect(res.json<{ detail: string }>().detail).toContain('Enter the API key for the new address');
  });

  it('makes one of its models the default, then refuses to remove it while in use', async () => {
    const res = await app.inject({ method: 'POST', url: '/models/endpoints', headers: auth, payload: { id: 'omlx', name: 'Mac Studio', baseUrl: 'http://locked.lan:8000/v1', model: 'qwen3-30b', makeDefault: true } });
    expect(res.statusCode).toBe(200);
    expect(res.json()).toMatchObject({ isDefault: true });
    // research followed the default, so it moved too.
    expect(dash.state.models).toMatchObject({ default: { provider: 'omlx', model: 'qwen3-30b' }, research: { provider: 'omlx', model: 'qwen3-30b' } });

    const del = await app.inject({ method: 'DELETE', url: '/models/endpoints/omlx', headers: auth });
    expect(del.statusCode).toBe(409);
    expect(del.json()).toMatchObject({ code: 'endpoint_in_use' });
    expect(del.json<{ detail: string }>().detail).toContain('default, research');
  });

  it('refuses removing a server scheduled tasks are pinned to', async () => {
    dash.state.models.default = { provider: 'anthropic', model: 'claude-sonnet' };
    dash.state.models.research = { provider: 'anthropic', model: 'claude-sonnet' };
    dash.state.cron = { model: 'qwen3-30b', model_provider: 'omlx' };
    const del = await app.inject({ method: 'DELETE', url: '/models/endpoints/omlx', headers: auth });
    expect(del.statusCode).toBe(409);
    dash.state.cron = {};
  });

  it('a new bot gets the servers, with their keys', async () => {
    const res = await app.inject({ method: 'POST', url: '/bots', headers: auth, payload: { id: 'scout', displayName: 'Scout' } });
    expect(res.statusCode).toBe(201);
    expect(Object.keys(dash.state.endpoints.scout ?? {})).toEqual(['omlx']);
    expect(env('scout').HERMES_PROVIDER_OMLX_API_KEY).toBe(SECRET);
    const listed = await app.inject({ method: 'GET', url: '/models/endpoints', headers: auth });
    expect(listed.json<{ bots: string[] }[]>()[0]?.bots).toEqual(['default', 'research', 'scout']);
  });

  it('removes a server from every bot', async () => {
    const del = await app.inject({ method: 'DELETE', url: '/models/endpoints/omlx', headers: auth });
    expect(del.statusCode).toBe(204);
    expect(dash.calls.filter((c) => c.method === 'DELETE').map((c) => c.profile)).toEqual(['default', 'research', 'scout']);
    expect(env('default').HERMES_PROVIDER_OMLX_API_KEY).toBeUndefined();
    const listed = await app.inject({ method: 'GET', url: '/models/endpoints', headers: auth });
    expect(listed.json()).toEqual([]);
    expect((await app.inject({ method: 'DELETE', url: '/models/endpoints/omlx', headers: auth })).statusCode).toBe(404);
  });

  it('needs the admin scope', async () => {
    const chatOnly = pairedDevice(db, ['chat']);
    expect((await app.inject({ method: 'GET', url: '/models/endpoints', headers: chatOnly })).statusCode).toBe(403);
    expect((await app.inject({ method: 'POST', url: '/models/endpoints/test', headers: chatOnly, payload: { baseUrl: 'http://a.lan/v1' } })).statusCode).toBe(403);
  });
});

describe('isLoopbackUrl', () => {
  it('knows the addresses that mean Hermes\'s own container', () => {
    for (const u of ['http://localhost:8000/v1', 'http://127.0.0.1:1234', 'http://127.1.2.3/v1', 'http://[::1]:8000', 'http://0.0.0.0:8000', 'http://api.localhost/v1']) expect(isLoopbackUrl(u), u).toBe(true);
    for (const u of ['http://host.docker.internal:8000/v1', 'http://192.168.1.20:8000', 'http://mac.tail.ts.net:8000/v1', 'not a url']) expect(isLoopbackUrl(u), u).toBe(false);
  });
});
