import { createHash, randomBytes } from 'node:crypto';
import { createServer, type IncomingMessage, type Server, type ServerResponse } from 'node:http';
import { freePort } from './stub-hermes.ts';

/**
 * A fake of Hermes's gated Web Access listener, as far as the companion uses
 * it in remote mode (docs/design/existing-hermes.md): the deployment session
 * token, the RFC 8252 native sign-in (password providers through /login,
 * browser providers through an instant "IdP"), token refresh, and the
 * dashboard routes for profiles, config, env (with reveal's rate limit),
 * files, cron and local model servers. Shapes follow Hermes 1.0.3.
 */
export interface FakeWebState {
  sessionToken: string | null;
  users: Record<string, string>;
  /** Interactive providers offered (`basic` takes a password; others are a browser sign-in). */
  providers: { name: string; display_name: string; supports_password: boolean }[];
  /** Access tokens live this long (seconds). */
  accessTtlSec: number;
  profiles: string[];
  /** Per profile .env (what reveal reads). */
  env: Record<string, Record<string, string>>;
  config: Record<string, Record<string, unknown>>;
  files: Record<string, string>;
  /** Each profile's home (`path` in /api/profiles); files under it are listed by /api/files. */
  homes: Record<string, string>;
  /** MCP servers per profile (config.yaml `mcp_servers`). */
  mcp: Record<string, Record<string, unknown>[]>;
  /** Pending DM pairing requests per profile. */
  pairing: Record<string, Record<string, unknown>[]>;
  endpoints: Record<string, Record<string, Record<string, unknown>>>;
  /** Routes this "Hermes version" does not have (answer 404). */
  missing: string[];
  reveals: number;
  /** Added to the clock of reveal's rate limit (tests move time on). */
  clockOffsetMs: number;
  refreshes: number;
  restarts: number;
}

export interface FakeWeb {
  url: string;
  state: FakeWebState;
  seen: string[];
  /** Hermes forgets every access token (a restart with a new signing key); refresh tokens still work. */
  dropAccessTokens(): void;
  listen(): Promise<void>;
  close(): Promise<void>;
}

const s256 = (v: string): string => createHash('sha256').update(v, 'ascii').digest('base64url');

export async function createFakeHermesWeb(initial: Partial<FakeWebState> = {}): Promise<FakeWeb> {
  const port = await freePort();
  const url = `http://127.0.0.1:${String(port)}`;
  const state: FakeWebState = {
    sessionToken: null,
    users: { ada: 'correct horse' },
    providers: [{ name: 'basic', display_name: 'Username & Password', supports_password: true }],
    accessTtlSec: 3600,
    profiles: ['default', 'research'],
    env: { default: { API_SERVER_KEY: 'key-default' }, research: { API_SERVER_KEY: 'key-research' } },
    config: { default: { approvals: { mode: 'smart', timeout: 600 }, gateway: { multiplex_profiles: true } } },
    files: {},
    homes: { default: '/Users/ada/.hermes', research: '/Users/ada/.hermes/profiles/research' },
    mcp: {},
    pairing: {},
    endpoints: {},
    missing: [],
    reveals: 0,
    clockOffsetMs: 0,
    refreshes: 0,
    restarts: 0,
    ...initial,
  };
  const seen: string[] = [];
  const pending = new Map<string, { challenge: string; redirect: string; state: string; provider: string }>();
  const codes = new Map<string, { challenge: string; user: string; provider: string }>();
  const access = new Map<string, number>();
  const refresh = new Map<string, { user: string; provider: string }>();
  let revealTimes: number[] = [];
  let server: Server | null = null;

  const json = (res: ServerResponse, status: number, body: unknown, headers: Record<string, string> = {}): void => {
    const text = JSON.stringify(body);
    res.writeHead(status, { 'content-type': 'application/json', 'content-length': Buffer.byteLength(text), ...headers });
    res.end(text);
  };
  const issue = (user: string, provider: string): Record<string, unknown> => {
    const at = `at-${randomBytes(12).toString('hex')}`;
    const rt = `rt-${randomBytes(12).toString('hex')}`;
    const expiresAt = Math.floor(Date.now() / 1000) + state.accessTtlSec;
    access.set(at, expiresAt);
    refresh.set(rt, { user, provider });
    return { access_token: at, refresh_token: rt, token_type: 'Bearer', expires_at: expiresAt, provider, user_id: user };
  };
  const authed = (req: IncomingMessage): boolean => {
    const auth = req.headers.authorization ?? '';
    const token = auth.startsWith('Bearer ') ? auth.slice(7) : '';
    if (token === '') return false;
    if (state.sessionToken !== null && token === state.sessionToken) return true;
    const exp = access.get(token);
    return exp !== undefined && exp * 1000 > Date.now();
  };
  const body = async (req: IncomingMessage): Promise<Record<string, unknown>> => {
    const chunks: Buffer[] = [];
    for await (const c of req) chunks.push(c as Buffer);
    const text = Buffer.concat(chunks).toString('utf8');
    return text === '' ? {} : (JSON.parse(text) as Record<string, unknown>);
  };
  const cookie = (req: IncomingMessage, name: string): string | null => {
    for (const part of (req.headers.cookie ?? '').split(';')) {
      const [k, ...v] = part.trim().split('=');
      if (k === name) return v.join('=');
    }
    return null;
  };

  const handler = async (req: IncomingMessage, res: ServerResponse): Promise<void> => {
    const u = new URL(req.url ?? '/', url);
    const route = `${req.method ?? 'GET'} ${u.pathname}`;
    seen.push(route);
    const profile = u.searchParams.get('profile') ?? 'default';
    if (state.missing.includes(u.pathname)) { json(res, 404, { detail: 'Not Found' }); return; }

    // --- public ---
    if (route === 'GET /api/health') { json(res, 200, { ok: true, version: '1.0.3', displayVersion: '1.0.3', commit: 'abc', auth_required: true }); return; }
    if (route === 'GET /api/auth/providers') { json(res, 200, { providers: state.providers }); return; }
    if (route === 'GET /auth/native/authorize') {
      const p = Object.fromEntries(u.searchParams);
      if (p.code_challenge_method !== 'S256' || !p.code_challenge) { json(res, 400, { detail: 'code_challenge required' }); return; }
      if (!/^http:\/\/(127\.0\.0\.1|\[::1\])(:\d+)?\//.test(p.redirect_uri ?? '')) { json(res, 400, { detail: 'native redirect_uri must be http:// on the loopback interface' }); return; }
      const provider = p.provider ?? state.providers[0]?.name ?? '';
      const prov = state.providers.find((x) => x.name === provider);
      if (prov === undefined) { json(res, 404, { detail: `Unknown provider: '${provider}'` }); return; }
      const broker = randomBytes(16).toString('hex');
      pending.set(broker, { challenge: p.code_challenge, redirect: p.redirect_uri ?? '', state: p.state ?? '', provider });
      if (prov.supports_password) {
        res.writeHead(302, { location: '/login', 'set-cookie': `hermes_pkce=${broker}; HttpOnly; Path=/; SameSite=Lax` });
        res.end();
        return;
      }
      // A browser provider: the "IdP" signs the user in at once and Hermes redirects to the app's loopback.
      pending.delete(broker);
      const code = randomBytes(16).toString('hex');
      codes.set(code, { challenge: p.code_challenge, user: 'oidc-user', provider });
      res.writeHead(302, { location: `${p.redirect_uri ?? ''}?code=${code}&state=${encodeURIComponent(p.state ?? '')}` });
      res.end();
      return;
    }
    if (route === 'POST /auth/password-login') {
      const b = await body(req);
      const broker = cookie(req, 'hermes_pkce');
      const p = broker === null ? undefined : pending.get(broker);
      if (state.users[String(b.username)] !== String(b.password)) { json(res, 401, { detail: 'Invalid credentials' }); return; }
      if (p === undefined) { json(res, 200, { ok: true, next: '/' }); return; }
      if (p.provider !== b.provider) { json(res, 400, { detail: 'This native sign-in was started for a different provider' }); return; }
      pending.delete(broker ?? '');
      const code = randomBytes(16).toString('hex');
      codes.set(code, { challenge: p.challenge, user: String(b.username), provider: p.provider });
      json(res, 200, { ok: true, next: `${p.redirect}?code=${code}&state=${encodeURIComponent(p.state)}` }); return;
    }
    if (route === 'POST /auth/native/token') {
      const b = await body(req);
      const c = codes.get(String(b.code));
      codes.delete(String(b.code));
      if (c === undefined || s256(String(b.code_verifier)) !== c.challenge) { json(res, 400, { detail: 'Invalid or expired authorization code.' }); return; }
      json(res, 200, issue(c.user, c.provider)); return;
    }
    if (route === 'POST /auth/native/refresh') {
      const b = await body(req);
      const r = refresh.get(String(b.refresh_token));
      refresh.delete(String(b.refresh_token));
      state.refreshes++;
      if (r === undefined) { json(res, 401, { error: 'session_expired', detail: 'Refresh token expired or invalid; start a new sign-in.' }); return; }
      json(res, 200, issue(r.user, r.provider)); return;
    }

    // --- signed in ---
    if (!authed(req)) { json(res, 401, { error: 'unauthenticated', detail: 'Sign in' }); return; }
    if (route === 'GET /api/auth/me') { json(res, 200, { user_id: 'u', display_name: 'Ada', provider: 'basic' }); return; }
    if (route === 'GET /api/profiles') { json(res, 200, { profiles: state.profiles.map((name) => ({ name, path: state.homes[name] ?? `/Users/ada/.hermes/profiles/${name}`, model: '', provider: '' })) }); return; }
    if (route === 'GET /api/config') { json(res, 200, state.config[profile] ?? {}); return; }
    if (route === 'PUT /api/config') {
      const b = await body(req);
      const cfg = state.config[profile] ?? {};
      for (const [k, v] of Object.entries((b.config ?? {}) as Record<string, unknown>)) cfg[k] = { ...((cfg[k]) ?? {}), ...(v as object) };
      state.config[profile] = cfg;
      json(res, 200, { ok: true }); return;
    }
    if (route === 'POST /api/env/reveal') {
      const b = await body(req);
      const now = Date.now() + state.clockOffsetMs;
      revealTimes = revealTimes.filter((t) => t > now - 30_000);
      if (revealTimes.length >= 5) { json(res, 429, { detail: 'Too many reveal requests. Try again shortly.' }); return; }
      revealTimes.push(now);
      state.reveals++;
      const p = typeof b.profile === 'string' ? b.profile : profile;
      const value = state.env[p]?.[String(b.key)];
      if (value === undefined) { json(res, 404, { detail: `${String(b.key)} not found in .env` }); return; }
      json(res, 200, { key: b.key, value }); return;
    }
    if (route === 'PUT /api/env') {
      const b = await body(req);
      const p = typeof b.profile === 'string' ? b.profile : profile;
      state.env[p] = { ...(state.env[p] ?? {}), [String(b.key)]: String(b.value) };
      json(res, 200, { ok: true }); return;
    }
    if (route === 'POST /api/profiles') {
      const b = await body(req);
      state.profiles.push(String(b.name));
      // Hermes mirrors the launch profile's keys itself.
      state.env[String(b.name)] = Object.fromEntries(Object.entries(state.env.default ?? {}).filter(([k]) => k !== 'API_SERVER_KEY'));
      json(res, 200, { ok: true, name: b.name }); return;
    }
    if (route === 'POST /api/gateway/restart') {
      state.restarts++;
      json(res, 200, { ok: true, pid: 1, name: 'gateway-restart' }); return;
    }
    if (route === 'GET /api/files/download') {
      const path = u.searchParams.get('path');
      if (path === null) { json(res, 422, { detail: [{ loc: ['query', 'path'], msg: 'field required' }] }); return; }
      if (path.endsWith('.env')) { json(res, 403, { detail: 'Access to sensitive files is not allowed' }); return; }
      const content = state.files[path];
      if (content === undefined) { json(res, 404, { detail: 'File not found' }); return; }
      res.writeHead(200, { 'content-type': 'application/octet-stream', 'content-length': Buffer.byteLength(content) });
      res.end(content);
      return;
    }
    if (route === 'GET /api/files') {
      const dir = (u.searchParams.get('path') ?? '/Users/ada').replace(/\/+$/, '');
      const names = new Map<string, { dir: boolean; size: number }>();
      for (const [path, content] of Object.entries(state.files)) {
        if (!path.startsWith(`${dir}/`)) continue;
        const [first, ...rest] = path.slice(dir.length + 1).split('/');
        if (first === undefined || first === '') continue;
        names.set(first, rest.length > 0 ? { dir: true, size: 0 } : { dir: false, size: Buffer.byteLength(content) });
      }
      if (names.size === 0 && u.searchParams.has('path')) { json(res, 404, { detail: 'Path not found' }); return; }
      json(res, 200, {
        path: dir,
        parent: null,
        entries: [...names].map(([name, e]) => ({ name, path: `${dir}/${name}`, is_directory: e.dir, size: e.dir ? null : e.size, mtime: 1_700_000_000, mime_type: null })),
        root: null,
        locked_root: null,
        can_change_path: true,
      });
      return;
    }
    if (route === 'DELETE /api/files') {
      const b = await body(req);
      if (state.files[String(b.path)] === undefined) { json(res, 404, { detail: 'Path not found' }); return; }
      state.files = Object.fromEntries(Object.entries(state.files).filter(([k]) => k !== String(b.path)));
      json(res, 200, { ok: true }); return;
    }
    if (route === 'GET /api/messaging/platforms/signature') { json(res, 200, { signature: 'sig' }); return; }
    if (route === 'GET /api/mcp/servers') { json(res, 200, { servers: state.mcp[profile] ?? [] }); return; }
    if (route === 'POST /api/mcp/servers/linear/auth') { json(res, 200, { flow_id: 'flow-0123456789', status: 'authorization_required', authorization_url: 'https://linear.app/oauth' }); return; }
    if (route === 'GET /api/webhooks') { json(res, 200, { enabled: false, webhooks: [] }); return; }
    if (route === 'GET /api/analytics/usage') { json(res, 200, { daily: [], by_model: [], totals: {} }); return; }
    if (route === 'GET /api/audio/voice-config') { json(res, 200, { stt: { mode: 'relay', reason: 'stt disabled' }, tts: { mode: 'relay', reason: 'no credentials' } }); return; }
    if (route === 'GET /api/pairing') { json(res, 200, { pending: state.pairing[profile] ?? [], approved: [] }); return; }
    if (route === 'GET /api/cron/jobs') { json(res, 200, []); return; }
    if (route === 'GET /api/providers/custom-endpoints') {
      json(res, 200, { endpoints: Object.entries(state.endpoints[profile] ?? {}).map(([id, e]) => ({ id, ...e })) }); return;
    }
    if (route === 'POST /api/providers/custom-endpoints') {
      const b = await body(req);
      const id = String(b.id);
      const keyEnv = `${id.toUpperCase().replace(/-/g, '_')}_API_KEY`;
      if (typeof b.api_key === 'string') state.env[profile] = { ...(state.env[profile] ?? {}), [keyEnv]: b.api_key };
      const has = typeof b.api_key === 'string' || state.endpoints[profile]?.[id]?.has_api_key === true;
      state.endpoints[profile] = { ...(state.endpoints[profile] ?? {}), [id]: { name: b.name, base_url: b.base_url, model: b.model, models: b.models, has_api_key: has, api_key_preview: has ? `\${${keyEnv}}` : '', source: 'providers' } };
      json(res, 200, { ok: true }); return;
    }
    if (route === 'GET /api/model/options') { json(res, 200, { providers: [] }); return; }
    json(res, 404, { detail: 'Not Found' });
  };

  return {
    url,
    state,
    seen,
    dropAccessTokens: () => { access.clear(); },
    listen: () =>
      new Promise((resolve, reject) => {
        server = createServer((req, res) => {
          handler(req, res).catch((err: unknown) => { json(res, 500, { detail: String(err) }); });
        });
        server.once('error', reject);
        server.listen(port, '127.0.0.1', () => { resolve(); });
      }),
    close: () =>
      new Promise((resolve) => {
        if (server === null) { resolve(); return; }
        server.closeAllConnections();
        server.close(() => { resolve(); });
        server = null;
      }),
  };
}
