import { mkdirSync, mkdtempSync, rmSync, writeFileSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
import type { FastifyInstance } from 'fastify';
import { afterAll, beforeAll, beforeEach, describe, expect, it } from 'vitest';
import { buildApp, makeHermesDeps, type HermesDeps } from '../../src/app.ts';
import { loadConfig } from '../../src/config.ts';
import { openDb, type Db } from '../../src/db/db.ts';
import { createStubHermes, type StubHermes } from '../support/stub-hermes.ts';

const DASH = 'http://dash.test';
const TOKEN = 'dashboard-token-for-tests-0123456789abcdef';
const PUBLIC = 'https://bbb.tail.ts.net';
const SECRET = 'ghp_abcdefghijklmnopqrstuvwxyz0123456789';

type Obj = Record<string, unknown>;

interface Call {
  method: string;
  path: string;
  profile: string | null;
  query: Record<string, string>;
  body: Obj | undefined;
}

const isObj = (x: unknown): x is Obj => typeof x === 'object' && x !== null && !Array.isArray(x);

function merge(base: Obj, over: Obj): Obj {
  const out: Obj = { ...base };
  for (const [k, v] of Object.entries(over)) out[k] = isObj(v) && isObj(out[k]) ? merge(out[k], v) : v;
  return out;
}

function unset(cfg: Obj, path: string[]): void {
  let node: unknown = cfg;
  for (const k of path.slice(0, -1)) node = isObj(node) ? node[k] : undefined;
  // eslint-disable-next-line @typescript-eslint/no-dynamic-delete -- a fake's config
  if (isObj(node)) delete node[path[path.length - 1] ?? ''];
}

/**
 * Hermes's dashboard routes the integrations use (hermes_cli/web_routers/mcp.py,
 * dashboard_ui.py, tools.py, memory_providers.py, ops.py, config_env.py), per
 * profile, plus the gateway's `/v1/toolsets`.
 */
function fakeDashboard() {
  const calls: Call[] = [];
  const state = {
    config: {
      default: { agent: { disabled_toolsets: ['browser'] }, platform_toolsets: { api_server: ['web', 'terminal'] }, provider_routing: { sort: 'price', only: ['anthropic'] }, fallback_providers: [{ provider: 'openrouter', model: 'qwen/qwen3', base_url: 'http://omlx:8080/v1', api_key: 'sk-expanded-secret-value' }] },
      research: {},
    } as Record<string, Obj>,
    rawYaml: 'fallback_providers:\n  - provider: openrouter\n    model: qwen/qwen3\n    base_url: http://omlx:8080/v1\n    api_key: ${OMLX_KEY}\n',
    mcp: {
      default: { github: { url: 'https://api.githubcopilot.com/mcp/?token=abc', headers: { Authorization: 'Bearer ${MCP_GITHUB_API_KEY}' } }, notes: { command: 'npx', args: ['-y', 'notes-mcp'], env: { NOTES_KEY: 'secret' }, tools: { exclude: ['delete_note'] } } },
      research: { linear: { url: 'https://mcp.linear.app/mcp', auth: 'oauth' } },
    } as Record<string, Record<string, Obj>>,
    flowStatus: 'authorization_required',
    plugins: [{ name: 'honcho', version: '1.0', description: 'Honcho memory', runtime_status: 'enabled', can_remove: true, can_update_git: true }],
    env: { default: {}, research: {} } as Record<string, Record<string, string>>,
    memoryActive: '',
    postSetupRunning: true,
  };
  const p = (url: URL): string => url.searchParams.get('profile') ?? 'default';
  const summary = (name: string, cfg: Obj): Obj => ({
    name,
    transport: cfg.url !== undefined ? 'http' : 'stdio',
    url: cfg.url ?? null,
    command: cfg.command ?? null,
    args: cfg.args ?? [],
    env: Object.fromEntries(Object.keys(isObj(cfg.env) ? cfg.env : {}).map((k) => [k, '***'])),
    auth: cfg.auth ?? (cfg.headers !== undefined ? 'header' : null),
    enabled: cfg.enabled !== false,
    tools: cfg.tools ?? null,
    source: 'config',
    plugin: null,
  });
  const answer = (input: string | URL | Request, init?: RequestInit): Response => {
    const url = new URL(typeof input === 'string' ? input : input instanceof URL ? input.href : input.url);
    const method = init?.method ?? 'GET';
    const body = typeof init?.body === 'string' ? (JSON.parse(init.body) as Obj) : undefined;
    const query = Object.fromEntries([...url.searchParams].filter(([k]) => k !== 'profile'));
    calls.push({ method, path: url.pathname, profile: url.searchParams.get('profile'), query, body });
    const json = (x: unknown, status = 200): Response => Response.json(x, { status });
    if (url.origin !== DASH) {
      if (url.pathname.endsWith('/v1/toolsets')) return json({ object: 'list', platform: 'api_server', data: [{ name: 'web', enabled: true }, { name: 'tts', enabled: false }] });
      return json({ data: [] });
    }
    const prof = p(url);
    const route = `${method} ${url.pathname}`;
    const mcpMatch = /^\/api\/mcp\/servers\/([^/]+)(\/tools|\/auth)?$/.exec(url.pathname);
    if (mcpMatch !== null) {
      const name = decodeURIComponent(mcpMatch[1] ?? '');
      const servers = state.mcp[prof] ?? {};
      const cfg = servers[name];
      if (cfg === undefined) return json({ detail: `Server '${name}' not found` }, 404);
      if (method === 'DELETE' && mcpMatch[2] === undefined) {
        // eslint-disable-next-line @typescript-eslint/no-dynamic-delete -- a fake's map
        delete servers[name];
        return json({ ok: true });
      }
      if (method === 'PUT' && mcpMatch[2] === '/tools') {
        const t: Obj = {};
        if (body?.include !== undefined) t.include = body.include;
        if (body?.exclude !== undefined) t.exclude = body.exclude;
        if (Object.keys(t).length === 0) delete cfg.tools;
        else cfg.tools = t;
        return json({ ok: true, name, tools: cfg.tools ?? null });
      }
      if (method === 'POST' && mcpMatch[2] === '/auth') {
        const redirect = isObj(state.config[prof]) ? (((state.config[prof].mcp_servers as Obj | undefined)?.[name] as Obj | undefined)?.oauth as Obj | undefined)?.redirect_uri : undefined;
        return json({ flow_id: 'flow-abcdefgh1234', server_name: name, status: 'authorization_required', authorization_url: `https://mcp.linear.app/authorize?state=st8&redirect_uri=${encodeURIComponent(typeof redirect === 'string' ? redirect : 'http://hermes:9119/api/mcp/oauth/callback/x')}`, error: null });
      }
    }
    const flow = /^\/api\/mcp\/oauth\/flows\/([^/]+)$/.exec(url.pathname);
    if (flow !== null) {
      if (method === 'DELETE') return json({ ok: true, status: 'error' });
      return json({ flow_id: flow[1], server_name: 'linear', status: state.flowStatus, authorization_url: null, error: state.flowStatus === 'error' ? 'token Bearer sk-abcdefghijkl refused' : null, tools: [] });
    }
    const cb = /^\/api\/mcp\/oauth\/callback\/(.+)$/.exec(url.pathname);
    if (cb !== null) {
      if (url.searchParams.get('state') !== 'st8') return new Response('<html>expired</html>', { status: 404 });
      return new Response('<html>ok</html>', { status: 200, headers: { 'content-type': 'text/html' } });
    }
    const tool = /^\/api\/tools\/toolsets\/([a-z_]+)(\/config|\/models|\/provider|\/env|\/model|\/post-setup)?$/.exec(url.pathname);
    if (tool !== null) {
      const name = tool[1] ?? '';
      if (!['web', 'tts', 'stt', 'browser', 'terminal'].includes(name)) return json({ detail: `Unknown toolset: ${name}` }, 400);
      const env = state.env[prof] ?? {};
      switch (`${method} ${tool[2] ?? ''}`) {
        case 'PUT ':
          return json({ ok: true, name, platform: 'cli', enabled: body?.enabled, post_setup_started: null });
        case 'GET /config':
          return json({
            name, has_category: true, active_provider: 'ElevenLabs',
            providers: [
              { name: 'Microsoft Edge TTS', badge: 'free', tag: 'No key needed', env_vars: [], post_setup: null, requires_nous_auth: false, is_active: false, status: 'ready', tts_provider: 'edge' },
              { name: 'ElevenLabs', badge: 'paid', tag: 'Most natural voices', env_vars: [{ key: 'ELEVENLABS_API_KEY', prompt: 'ElevenLabs API key', url: 'https://elevenlabs.io', default: null, is_set: env.ELEVENLABS_API_KEY !== undefined }], post_setup: null, requires_nous_auth: false, is_active: true, status: env.ELEVENLABS_API_KEY !== undefined ? 'ready' : 'needs_keys' },
              { name: 'Piper', badge: 'local', tag: 'Local voices', env_vars: [], post_setup: 'piper', is_active: false, status: 'needs_setup' },
            ],
          });
        case 'GET /models':
          return json({ name, has_models: false, models: [], current: null, default: null });
        case 'PUT /provider':
          return json({ ok: true, name, provider: body?.provider, written: {} });
        case 'PUT /env': {
          for (const [k, v] of Object.entries((body?.env ?? {}) as Record<string, string>)) env[k] = v;
          return json({ ok: true, name, saved: Object.keys(body?.env ?? {}), skipped: [], is_set: { ELEVENLABS_API_KEY: env.ELEVENLABS_API_KEY !== undefined } });
        }
        case 'POST /post-setup':
          state.postSetupRunning = true;
          return json({ ok: true, pid: 42, name: 'tools-post-setup', key: body?.key });
        default:
          return json({ detail: 'Not Found' }, 404);
      }
    }
    const mem = /^\/api\/memory\/providers\/([^/]+)\/(config|setup)$/.exec(url.pathname);
    if (mem !== null) {
      if (mem[1] !== 'honcho') return json({ detail: 'Unknown memory provider' }, 404);
      if (method === 'GET') {
        return json({ name: 'honcho', label: 'Honcho', fields: [
          { key: 'api_key', label: 'API key', kind: 'secret', description: '', placeholder: '', required: true, value: '', is_set: true, options: [], url: 'https://honcho.dev' },
          { key: 'mode', label: 'Mode', kind: 'select', description: '', placeholder: '', required: false, value: 'cloud', is_set: true, options: [{ value: 'cloud', label: 'cloud' }, { value: 'local', label: 'local' }] },
          { key: 'base_url', label: 'Server', kind: 'text', description: '', placeholder: 'http://', required: false, value: '', is_set: false, options: [], when: { mode: 'local' } },
        ], setup: {} });
      }
      if (method === 'PUT') {
        state.memoryActive = 'honcho';
        return json({ ok: true, active: 'honcho' });
      }
      return json({ ok: false, provider: 'honcho', results: [{ kind: 'pip', name: 'honcho', status: 'installed', command: 'hermes pm install', returncode: 0, stdout: 'lots', stderr: '' }, { kind: 'external_install', name: 'honcho-cli', status: 'failed', command: 'npm i -g x', returncode: 1, stdout: '', stderr: 'npm ERR! token sk-abcdefghijklmnop' }], status: { name: 'honcho', status: 'ready' } });
    }
    switch (route) {
      case 'GET /api/profiles':
        return json({ profiles: [{ name: 'default', provider: 'anthropic', model: 'claude' }, { name: 'research', provider: '', model: '' }] });
      case 'GET /api/config':
        return json(state.config[prof] ?? {});
      case 'PUT /api/config': {
        let cfg = merge(state.config[prof] ?? {}, (body?.config ?? {}) as Obj);
        for (const path of (body?.unset ?? []) as string[][]) unset(cfg, path);
        if (isObj(body?.config) && Array.isArray(body.config.fallback_providers)) cfg = { ...cfg, fallback_providers: body.config.fallback_providers };
        state.config[prof] = cfg;
        return json({ ok: true });
      }
      case 'GET /api/config/raw':
        return json({ yaml: prof === 'default' ? state.rawYaml : '{}\n', path: '/opt/data/config.yaml' });
      case 'GET /api/mcp/servers':
        return json({ servers: Object.entries(state.mcp[prof] ?? {}).map(([n, c]) => summary(n, c)) });
      case 'POST /api/mcp/servers': {
        const b = body ?? {};
        const name = String(b.name);
        const servers = (state.mcp[prof] ??= {});
        if (servers[name] !== undefined) return json({ detail: `Server '${name}' already exists` }, 409);
        servers[name] = b.url !== undefined ? { url: b.url, ...(b.auth === 'oauth' ? { auth: 'oauth' } : {}), ...(b.auth === 'header' ? { headers: { Authorization: `Bearer \${MCP_${name.toUpperCase()}_API_KEY}` } } : {}) } : { command: b.command, args: b.args, env: b.env };
        return json(summary(name, servers[name]));
      }
      case 'GET /api/mcp/catalog':
        return json({ entries: [], diagnostics: [] });
      case 'GET /api/dashboard/plugins/hub':
        return json({ plugins: state.plugins, providers: {} });
      case 'GET /api/dashboard/plugins/catalog':
        return json({ entries: [
          { name: 'honcho', title: 'Honcho', description: 'Honcho memory', tier: 'official', category: 'memory', docs_url: 'https://honcho.dev', version: '1.0', capabilities: { requires_env: ['HONCHO_API_KEY'] }, installed: true, update_available: false },
          { name: 'mem0', title: '', description: 'Mem0 memory', tier: 'verified', category: 'memory', docs_url: '', version: '', capabilities: { requires_env: [] }, installed: false, update_available: false },
          { name: 'weather', title: 'Weather', description: 'Forecasts', tier: 'community', category: 'tools', docs_url: '', version: '0.2', capabilities: {}, installed: false, update_available: false },
        ], removed: [], generated_at: 'x' });
      case 'POST /api/dashboard/agent-plugins/install':
        if (body?.catalog_name === 'broken') return json({ detail: 'Install failed: scan blocked' }, 400);
        return json({ ok: true, plugin_name: String(body?.catalog_name), warnings: [], python_dependencies: [], missing_env: ['MEM0_API_KEY'], enabled: true, gateway_reloaded: false, activation: null, restart_required: true, known_issues: [] });
      case 'POST /api/dashboard/agent-plugins/honcho/update':
        return json({ ok: true, name: 'honcho', unchanged: false, restart_required: true });
      case 'POST /api/dashboard/agent-plugins/update-all':
        return json({ results: [{ name: 'honcho', status: 'updated', detail: '' }, { name: 'weather', status: 'needs_review', detail: 'widens capabilities' }], skipped: [], current: 0 });
      case 'DELETE /api/dashboard/agent-plugins/honcho':
        return json({ ok: true });
      case 'GET /api/tools/toolsets':
        return json([
          { name: 'web', label: 'Web Search', description: 'Search the web', platform: 'cli', enabled: true, available: true, configured: true, tools: [] },
          { name: 'browser', label: 'Browser', description: 'Browse', platform: 'cli', enabled: true, available: true, configured: true, tools: [] },
          { name: 'tts', label: 'Text-to-Speech', description: 'Speak', platform: 'cli', enabled: true, available: true, configured: false, tools: [] },
          { name: 'stt', label: 'Speech-to-Text', description: 'Listen', platform: 'cli', enabled: false, available: false, configured: true, tools: [] },
          { name: 'terminal', label: 'Terminal', description: 'Shell', platform: 'cli', enabled: true, available: true, configured: true, tools: [] },
        ]);
      case 'GET /api/actions/tools-post-setup/status':
        return json({ name: 'tools-post-setup', running: state.postSetupRunning, exit_code: state.postSetupRunning ? null : 0, pid: 42, lines: ['Downloading piper voice', 'Bearer sk-abcdefghijklmnop'] });
      case 'GET /api/memory':
        return json({ active: state.memoryActive, providers: [
          { name: 'honcho', description: 'Honcho', available: true, configured: true, status: 'ready', setup: { pip_dependencies: ['honcho-ai'], python_dependencies_declared: true, external_dependencies: [], required_env: ['HONCHO_API_KEY'], dependencies_installed: true } },
          { name: 'mem0', description: 'Mem0', available: false, configured: false, status: 'unavailable', setup: { pip_dependencies: [], python_dependencies_declared: false, external_dependencies: [], required_env: [], dependencies_installed: false } },
        ], builtin_files: { memory: 10, user: 0 } });
      case 'PUT /api/memory/provider':
        if (body?.provider === 'mem0') return json({ detail: "Memory provider 'mem0' is not ready (unavailable)." }, 400);
        state.memoryActive = String(body?.provider);
        return json({ ok: true, active: state.memoryActive });
      default:
        return json({ detail: 'Not Found' }, 404);
    }
  };
  const impl = (input: string | URL | Request, init?: RequestInit): Promise<Response> => Promise.resolve(answer(input, init));
  return { fetch: impl, calls, state };
}

describe('integrations against a fake Hermes dashboard', () => {
  let dir: string;
  let db: Db;
  let app: FastifyInstance;
  let stub: StubHermes;
  let hermes: HermesDeps;
  let dash: ReturnType<typeof fakeDashboard>;
  let admin: { authorization: string };
  let chatOnly: { authorization: string };

  beforeAll(async () => {
    dir = mkdtempSync(join(tmpdir(), 'integrations-'));
    mkdirSync(join(dir, 'profiles', 'research'), { recursive: true });
    writeFileSync(join(dir, '.env'), 'API_SERVER_KEY=key-default\n');
    writeFileSync(join(dir, 'profiles', 'research', '.env'), 'API_SERVER_KEY=key-research\n');
    stub = await createStubHermes({ version: '1.0.3', keys: { '': 'key-default', '/p/research': 'key-research' } });
    await stub.listen();
    const config = loadConfig({ HERMES_URL: stub.url, HERMES_DATA_DIR: dir, NTFY_PUBLIC_URL: 'https://bbb.tail.ts.net:8443', MIN_APP_VERSION: '0.1.0', HERMES_DASHBOARD_URL: DASH, HERMES_DASHBOARD_TOKEN: TOKEN, PUBLIC_URL: PUBLIC });
    hermes = makeHermesDeps(config);
    db = openDb(':memory:');
    dash = fakeDashboard();
    app = await buildApp({ config, db, hermes, controlFetch: dash.fetch, collectorIntervalMs: 0 });
    await app.ready();
    const pair = (scopes: ('chat' | 'approve' | 'admin')[]): { authorization: string } => {
      const { code } = app.core.devices.createPairingCode({ scopes });
      const r = app.core.devices.pair({ code, deviceName: 'phone', platform: 'android' });
      if (!r.ok) throw new Error('pair failed');
      return { authorization: `Bearer ${r.token}` };
    };
    admin = pair(['chat', 'approve', 'admin']);
    chatOnly = pair(['chat']);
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

  describe('MCP servers', () => {
    it('lists each server with how it connects and its tool filter, without secrets or URL queries', async () => {
      const res = await app.inject({ method: 'GET', url: '/mcp-servers', headers: chatOnly });
      expect(res.statusCode).toBe(200);
      expect(res.body).not.toContain('token=abc');
      expect(res.body).not.toContain('secret');
      const servers = res.json<Obj[]>();
      expect(servers.find((s) => s.name === 'github')).toMatchObject({ url: 'https://api.githubcopilot.com/mcp/', auth: 'header', installedFor: ['default'], source: 'config' });
      expect(servers.find((s) => s.name === 'notes')).toMatchObject({ command: 'npx', auth: 'none', toolsExclude: ['delete_note'], toolsInclude: null });
      expect(servers.find((s) => s.name === 'linear')).toMatchObject({ auth: 'oauth', installedFor: ['research'] });
    });

    it('offers the companion\'s suggestions (Hermes 1.0.3 has no catalog)', async () => {
      const res = await app.inject({ method: 'GET', url: '/mcp-catalog', headers: chatOnly });
      expect(res.statusCode).toBe(200);
      expect(res.json<Obj[]>().map((e) => e.id)).toContain('linear');
    });

    it('adds a remote server with a token to every bot; the token goes to Hermes only', async () => {
      const res = await app.inject({ method: 'POST', url: '/mcp-servers', headers: admin, payload: { name: 'docs', url: 'https://docs.example/mcp', auth: 'header', bearerToken: SECRET } });
      expect(res.statusCode).toBe(201);
      expect(res.json()).toEqual({ added: ['default', 'research'], restartRequired: true });
      const posts = dash.calls.filter((c) => c.method === 'POST' && c.path === '/api/mcp/servers');
      expect(posts.map((c) => c.profile)).toEqual(['default', 'research']);
      expect(posts[0]?.body).toMatchObject({ name: 'docs', url: 'https://docs.example/mcp', auth: 'header', bearer_token: SECRET });
      const list = await app.inject({ method: 'GET', url: '/mcp-servers', headers: chatOnly });
      expect(list.body).not.toContain(SECRET);
    });

    it('adds a local server to one bot, and refuses a name a bot already has', async () => {
      const ok = await app.inject({ method: 'POST', url: '/mcp-servers', headers: admin, payload: { name: 'fs', command: 'npx', args: ['-y', 'fs-mcp', ''], env: { ROOT: '/data' }, bots: ['research'] } });
      expect(ok.statusCode).toBe(201);
      expect(dash.calls.find((c) => c.method === 'POST')?.body).toMatchObject({ command: 'npx', args: ['-y', 'fs-mcp'], env: { ROOT: '/data' }, profile: 'research' });
      const dup = await app.inject({ method: 'POST', url: '/mcp-servers', headers: admin, payload: { name: 'github', url: 'https://x.example/mcp' } });
      expect(dup.statusCode).toBe(409);
      expect(dup.json()).toMatchObject({ code: 'mcp_server_exists' });
      const both = await app.inject({ method: 'POST', url: '/mcp-servers', headers: admin, payload: { name: 'x', url: 'https://x.example', command: 'npx' } });
      expect(both.statusCode).toBe(400);
      expect((await app.inject({ method: 'POST', url: '/mcp-servers', headers: chatOnly, payload: { name: 'y', url: 'https://y.example' } })).statusCode).toBe(403);
    });

    it('sets which tools a server offers, and removes a server from every bot that has it', async () => {
      const tools = await app.inject({ method: 'PUT', url: '/mcp-servers/notes/tools', headers: admin, payload: { exclude: ['delete_note', 'wipe'] } });
      expect(tools.json()).toEqual({ restartRequired: true });
      expect(dash.state.mcp.default?.notes?.tools).toEqual({ exclude: ['delete_note', 'wipe'] });
      await app.inject({ method: 'PUT', url: '/mcp-servers/notes/tools', headers: admin, payload: {} });
      expect(dash.state.mcp.default?.notes?.tools).toBeUndefined();
      const del = await app.inject({ method: 'DELETE', url: '/mcp-servers/docs', headers: admin });
      expect(del.json()).toEqual({ restartRequired: true });
      expect(dash.calls.filter((c) => c.method === 'DELETE').map((c) => c.profile)).toEqual(['default', 'research']);
      expect((await app.inject({ method: 'DELETE', url: '/mcp-servers/nothere', headers: admin })).statusCode).toBe(404);
    });

    it('signs in through the phone: points the callback at the companion, polls, and passes the browser\'s return to Hermes', async () => {
      const start = await app.inject({ method: 'POST', url: '/mcp-servers/linear/sign-in', headers: admin, payload: { bot: 'research' } });
      expect(start.statusCode).toBe(201);
      const flow = start.json<{ flowId: string; authorizationUrl: string; status: string; bot: string }>();
      expect(flow).toMatchObject({ flowId: 'flow-abcdefgh1234', status: 'authorization_required', bot: 'research' });
      expect(decodeURIComponent(flow.authorizationUrl)).toContain(`${PUBLIC}/mcp-servers/linear/oauth-callback`);
      expect(dash.state.config.research).toMatchObject({ mcp_servers: { linear: { oauth: { redirect_uri: `${PUBLIC}/mcp-servers/linear/oauth-callback` } } } });

      const cb = await app.inject({ method: 'GET', url: '/mcp-servers/linear/oauth-callback?code=c0de&state=st8' });
      expect(cb.statusCode).toBe(200);
      expect(cb.headers['content-type']).toContain('text/html');
      expect(cb.body).toContain('Signed in');
      expect(dash.calls.find((c) => c.path === '/api/mcp/oauth/callback/linear')?.query).toEqual({ code: 'c0de', state: 'st8' });
      const stale = await app.inject({ method: 'GET', url: '/mcp-servers/linear/oauth-callback?code=c0de&state=other' });
      expect(stale.statusCode).toBe(404);

      dash.state.flowStatus = 'approved';
      const done = await app.inject({ method: 'GET', url: '/mcp-servers/linear/sign-in/flow-abcdefgh1234?bot=research', headers: admin });
      expect(done.json()).toMatchObject({ status: 'approved', error: null });
      dash.state.flowStatus = 'error';
      const failed = await app.inject({ method: 'GET', url: '/mcp-servers/linear/sign-in/flow-abcdefgh1234?bot=research', headers: admin });
      expect(failed.body).not.toContain('sk-abcdefghijkl');
      const cancel = await app.inject({ method: 'DELETE', url: '/mcp-servers/linear/sign-in/flow-abcdefgh1234?bot=research', headers: admin });
      expect(cancel.statusCode).toBe(204);
      expect((await app.inject({ method: 'POST', url: '/mcp-servers/linear/sign-in', headers: admin, payload: { bot: 'default' } })).statusCode).toBe(404);
    });
  });

  describe('plugins', () => {
    it('lists plugins with whether they can be updated and removed', async () => {
      const res = await app.inject({ method: 'GET', url: '/plugins', headers: chatOnly });
      expect(res.json<Obj[]>()[0]).toMatchObject({ name: 'honcho', canRemove: true, canUpdate: true, enabledFor: ['default', 'research'] });
    });

    it('searches the catalog: by category and words, installed first', async () => {
      const mem = await app.inject({ method: 'GET', url: '/plugins/catalog?category=memory', headers: chatOnly });
      const body = mem.json<{ total: number; entries: Obj[] }>();
      expect(body.total).toBe(2);
      expect(body.entries.map((e) => e.name)).toEqual(['honcho', 'mem0']);
      expect(body.entries[0]).toMatchObject({ title: 'Honcho', requiresEnv: ['HONCHO_API_KEY'], installed: true, docsUrl: 'https://honcho.dev' });
      expect(body.entries[1]).toMatchObject({ title: 'mem0', version: null, docsUrl: null });
      const q = await app.inject({ method: 'GET', url: '/plugins/catalog?q=forecast', headers: chatOnly });
      expect(q.json<{ entries: Obj[] }>().entries.map((e) => e.name)).toEqual(['weather']);
    });

    it('installs from the catalog, switched on, and says what it still needs', async () => {
      const res = await app.inject({ method: 'POST', url: '/plugins/install', headers: admin, payload: { catalogName: 'mem0' } });
      expect(res.json()).toEqual({ ok: true, name: 'mem0', enabled: true, restartRequired: true, missingEnv: ['MEM0_API_KEY'], warnings: [], error: null });
      expect(dash.calls[0]?.body).toMatchObject({ identifier: '', catalog_name: 'mem0', enable: true });
      const refused = await app.inject({ method: 'POST', url: '/plugins/install', headers: admin, payload: { catalogName: 'broken' } });
      expect(refused.json()).toMatchObject({ ok: false, error: 'Install failed: scan blocked' });
      expect((await app.inject({ method: 'POST', url: '/plugins/install', headers: admin, payload: {} })).statusCode).toBe(400);
    });

    it('updates one, updates all, and removes', async () => {
      expect((await app.inject({ method: 'POST', url: '/plugins/honcho/update', headers: admin })).json()).toEqual({ status: 'updated', restartRequired: true, error: null });
      const all = await app.inject({ method: 'POST', url: '/plugins/update-all', headers: admin });
      expect(all.json()).toEqual({ results: [{ name: 'honcho', status: 'updated', detail: '' }, { name: 'weather', status: 'needs_review', detail: 'widens capabilities' }], restartRequired: true });
      expect((await app.inject({ method: 'DELETE', url: '/plugins/honcho', headers: admin })).json()).toEqual({ restartRequired: true });
      expect((await app.inject({ method: 'DELETE', url: '/plugins/honcho', headers: chatOnly })).statusCode).toBe(403);
    });
  });

  describe('tools and their providers', () => {
    it('lists a bot\'s tools with the companion\'s on/off rule', async () => {
      const res = await app.inject({ method: 'GET', url: '/bots/default/tools', headers: chatOnly });
      const tools = new Map(res.json<Obj[]>().map((t) => [t.name, t]));
      expect(tools.get('web')).toMatchObject({ enabled: true, hasProviders: true });
      expect(tools.get('browser')).toMatchObject({ enabled: false });
      expect(tools.get('tts')).toMatchObject({ enabled: false, configured: false });
      expect(tools.get('stt')).toMatchObject({ enabled: false });
      expect(tools.get('terminal')).toMatchObject({ enabled: true, hasProviders: false });
    });

    it('switches a tool on through the API server\'s list, never the CLI\'s', async () => {
      const on = await app.inject({ method: 'PUT', url: '/bots/default/tools/browser', headers: admin, payload: { enabled: true } });
      expect(on.json()).toEqual({ enabled: true, postSetupStarted: null });
      expect(dash.state.config.default).toMatchObject({ agent: { disabled_toolsets: [] }, platform_toolsets: { api_server: ['web', 'terminal', 'browser'] } });
      expect(dash.calls.some((c) => c.method === 'PUT' && c.path === '/api/tools/toolsets/browser')).toBe(false);
      await app.inject({ method: 'PUT', url: '/bots/default/tools/web', headers: admin, payload: { enabled: false } });
      expect(dash.state.config.default).toMatchObject({ agent: { disabled_toolsets: ['web'] } });
      await app.inject({ method: 'PUT', url: '/bots/default/tools/web', headers: admin, payload: { enabled: true } });
      // Speech to text has no toolset: Hermes's own toggle writes stt.enabled.
      await app.inject({ method: 'PUT', url: '/bots/research/tools/stt', headers: admin, payload: { enabled: true } });
      expect(dash.calls.find((c) => c.path === '/api/tools/toolsets/stt')).toMatchObject({ method: 'PUT', profile: 'research', body: { enabled: true } });
      expect((await app.inject({ method: 'PUT', url: '/bots/default/tools/nope', headers: admin, payload: { enabled: true } })).statusCode).toBe(404);
    });

    it('shows a tool\'s providers with keys as set or not, and saves a provider, its key and its install', async () => {
      const detail = await app.inject({ method: 'GET', url: '/bots/research/tools/tts', headers: chatOnly });
      expect(detail.statusCode).toBe(200);
      const d = detail.json<{ activeProvider: string; providers: Obj[]; models?: unknown }>();
      expect(d.activeProvider).toBe('ElevenLabs');
      expect(d.models).toBeUndefined();
      expect(d.providers[1]).toMatchObject({ name: 'ElevenLabs', status: 'needs_keys', keys: [{ key: 'ELEVENLABS_API_KEY', label: 'ElevenLabs API key', url: 'https://elevenlabs.io', set: false }] });
      expect(d.providers[2]).toMatchObject({ postSetup: 'piper', status: 'needs_setup' });

      const prov = await app.inject({ method: 'PUT', url: '/bots/research/tools/tts/provider', headers: admin, payload: { provider: 'Piper', allBots: true } });
      expect(prov.json()).toEqual({ provider: 'Piper', needsSubscription: false });
      expect(dash.calls.filter((c) => c.path === '/api/tools/toolsets/tts/provider').map((c) => c.profile)).toEqual(['research', 'default']);

      const keys = await app.inject({ method: 'PUT', url: '/bots/research/tools/tts/keys', headers: admin, payload: { values: { ELEVENLABS_API_KEY: 'el-secret-key-1234567890' } } });
      expect(keys.json()).toEqual({ set: { ELEVENLABS_API_KEY: true } });
      expect(keys.body).not.toContain('el-secret');
      expect(dash.state.env.default?.ELEVENLABS_API_KEY).toBeUndefined();
      expect((await app.inject({ method: 'PUT', url: '/bots/research/tools/tts/keys', headers: admin, payload: { values: { ELEVENLABS_API_KEY: '' } } })).statusCode).toBe(400);

      const setup = await app.inject({ method: 'POST', url: '/bots/research/tools/tts/setup', headers: admin, payload: { key: 'piper' } });
      expect(setup.statusCode).toBe(202);
      expect(setup.json()).toMatchObject({ running: true, exitCode: null });
      expect(setup.body).not.toContain('sk-abcdefghijklmnop');
      dash.state.postSetupRunning = false;
      expect((await app.inject({ method: 'GET', url: '/bots/research/tools/tts/setup', headers: admin })).json()).toMatchObject({ running: false, exitCode: 0 });
    });

    it('refuses a search/extract pick outside web search', async () => {
      expect((await app.inject({ method: 'PUT', url: '/bots/default/tools/tts/provider', headers: admin, payload: { provider: 'Piper', capability: 'search' } })).statusCode).toBe(400);
    });
  });

  describe('memory providers', () => {
    it('lists providers and the one in use (built-in when empty)', async () => {
      const res = await app.inject({ method: 'GET', url: '/bots/default/memory-providers', headers: chatOnly });
      expect(res.json()).toEqual({
        active: '',
        providers: [
          { name: 'honcho', description: 'Honcho', status: 'ready', configured: true, dependenciesInstalled: true, hasSetupSteps: true, requiredEnv: ['HONCHO_API_KEY'] },
          { name: 'mem0', description: 'Mem0', status: 'unavailable', configured: false, dependenciesInstalled: false, hasSetupSteps: false, requiredEnv: [] },
        ],
      });
    });

    it('shows a provider\'s settings with secrets as set, and saves them (which puts it in use)', async () => {
      const res = await app.inject({ method: 'GET', url: '/bots/default/memory-providers/honcho', headers: chatOnly });
      const cfg = res.json<{ fields: Obj[] }>();
      expect(cfg.fields[0]).toMatchObject({ key: 'api_key', kind: 'secret', set: true, value: null, url: 'https://honcho.dev' });
      expect(cfg.fields[2]).toMatchObject({ key: 'base_url', showWhen: [{ key: 'mode', value: 'local' }] });
      const save = await app.inject({ method: 'PUT', url: '/bots/default/memory-providers/honcho', headers: admin, payload: { values: { mode: 'cloud', api_key: '' } } });
      expect(save.json()).toEqual({ active: 'honcho', restartRequired: true });
      expect(dash.calls.find((c) => c.method === 'PUT')?.body).toEqual({ values: { mode: 'cloud', api_key: '' } });
    });

    it('installs what a provider needs, reporting each step without its output', async () => {
      const res = await app.inject({ method: 'POST', url: '/bots/default/memory-providers/honcho/setup', headers: admin, payload: {} });
      const body = res.json<{ ok: boolean; status: string; steps: Obj[] }>();
      expect(body).toMatchObject({ ok: false, status: 'ready' });
      expect(body.steps[0]).toEqual({ name: 'honcho', kind: 'pip', status: 'installed', detail: null });
      expect(body.steps[1]).toMatchObject({ status: 'failed' });
      expect(res.body).not.toContain('sk-abcdefghijklmnop');
      expect(res.body).not.toContain('lots');
    });

    it('chooses the provider in use; Hermes refuses one that is not ready', async () => {
      expect((await app.inject({ method: 'PUT', url: '/bots/default/memory-provider', headers: admin, payload: { provider: '' } })).json()).toEqual({ active: '', restartRequired: true });
      const refused = await app.inject({ method: 'PUT', url: '/bots/default/memory-provider', headers: admin, payload: { provider: 'mem0' } });
      expect(refused.statusCode).toBe(400);
      expect(refused.json()).toMatchObject({ code: 'hermes_rejected' });
    });
  });

  describe('fallback models and OpenRouter routing', () => {
    it('reads a bot\'s fallbacks and routing, without an entry\'s key', async () => {
      const res = await app.inject({ method: 'GET', url: '/models/routing', headers: chatOnly });
      expect(res.body).not.toContain('sk-expanded');
      expect(res.json()).toEqual({
        bot: 'default',
        fallbacks: [{ provider: 'openrouter', model: 'qwen/qwen3', custom: true }],
        routing: { sort: 'price', only: ['anthropic'], ignore: [], order: [], requireParameters: false, denyDataCollection: false },
      });
    });

    it('saves the fallback list in order, keeping an endpoint entry as the file spells it', async () => {
      const res = await app.inject({ method: 'PUT', url: '/models/fallbacks', headers: admin, payload: { fallbacks: [{ provider: 'anthropic', model: 'claude-haiku' }, { provider: 'openrouter', model: 'qwen/qwen3' }], bots: ['default'] } });
      expect(res.json()).toEqual({ restartRequired: false });
      const put = dash.calls.find((c) => c.method === 'PUT');
      expect(put?.body).toEqual({
        config: { fallback_providers: [{ provider: 'anthropic', model: 'claude-haiku' }, { provider: 'openrouter', model: 'qwen/qwen3', base_url: 'http://omlx:8080/v1', api_key: '${OMLX_KEY}' }] },
        unset: [['fallback_model']],
      });
      const twice = await app.inject({ method: 'PUT', url: '/models/fallbacks', headers: admin, payload: { fallbacks: [{ provider: 'a', model: 'm' }, { provider: 'a', model: 'm' }] } });
      expect(twice.statusCode).toBe(400);
    });

    it('saves routing for every bot: set fields, take out emptied ones', async () => {
      const res = await app.inject({ method: 'PUT', url: '/models/routing', headers: admin, payload: { sort: '', only: [], ignore: ['deepinfra'], denyDataCollection: true } });
      expect(res.json()).toEqual({ restartRequired: true });
      const puts = dash.calls.filter((c) => c.method === 'PUT');
      expect(puts.map((c) => c.profile)).toEqual(['default', 'research']);
      expect(puts[0]?.body).toEqual({ config: { provider_routing: { ignore: ['deepinfra'], data_collection: 'deny' } }, unset: [['provider_routing', 'sort'], ['provider_routing', 'only']] });
      expect(dash.state.config.default?.provider_routing).toEqual({ ignore: ['deepinfra'], data_collection: 'deny' });
      expect((await app.inject({ method: 'PUT', url: '/models/routing', headers: admin, payload: { sort: 'cheapest' } })).statusCode).toBe(400);
    });
  });
});
