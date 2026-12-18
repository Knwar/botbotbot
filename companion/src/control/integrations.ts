import { HttpProblem } from '../http/errors.ts';
import { DEFAULT_BOT_ID } from '../hermes/profiles.ts';
import { botsFor, checkName } from './capabilities.ts';
import { hermesDetail } from './dashboard.ts';
import { requireBot, type ControlDeps } from './deps.ts';
import { arr, bool, obj, str, type Obj } from './json.ts';

/**
 * Adding, removing and signing in to MCP servers, and installing, updating
 * and removing plugins: the parts of Hermes's MCP and Plugins pages the
 * Capabilities switches do not cover.
 *
 * MCP servers live in each bot's own config (a Hermes profile), so adding one
 * writes it to the bots asked for; plugins install into the machine's main
 * home (Hermes installs them there whatever profile asks) and are switched on
 * per bot by the Capabilities switch. Secrets (a Bearer token, a server's env
 * values) go to Hermes and never come back.
 */

const redact = (s: string | null): string | null => (s === null ? null : (hermesDetail(s) ?? null));
const SERVER_NAME = /^[A-Za-z0-9][A-Za-z0-9_-]{0,63}$/;
const ENV_KEY = /^[A-Za-z_][A-Za-z0-9_]{0,99}$/;
const FLOW_ID = /^[A-Za-z0-9_-]{8,128}$/;

// ── MCP: suggestions ────────────────────────────────────────────────────────

/**
 * Well-known remote MCP servers, offered as a starting point. Hermes 1.0.3
 * removed its own MCP catalog (`GET /api/mcp/catalog` answers an empty list,
 * its install route 410), so the companion keeps this short list itself;
 * adding one is the same as adding a custom server with these values.
 */
export const MCP_SUGGESTIONS = [
  { id: 'github', name: 'GitHub', description: 'Repositories, issues and pull requests. Needs a personal access token.', url: 'https://api.githubcopilot.com/mcp/', auth: 'header', docsUrl: 'https://github.com/github/github-mcp-server' },
  { id: 'linear', name: 'Linear', description: 'Issues, projects and cycles. Sign in with your Linear account.', url: 'https://mcp.linear.app/mcp', auth: 'oauth', docsUrl: 'https://linear.app/docs/mcp' },
  { id: 'notion', name: 'Notion', description: 'Pages and databases in your workspace. Sign in with Notion.', url: 'https://mcp.notion.com/mcp', auth: 'oauth', docsUrl: 'https://developers.notion.com/docs/mcp' },
  { id: 'sentry', name: 'Sentry', description: 'Errors, issues and releases. Sign in with Sentry.', url: 'https://mcp.sentry.dev/mcp', auth: 'oauth', docsUrl: 'https://docs.sentry.io/product/sentry-mcp/' },
  { id: 'context7', name: 'Context7', description: 'Up-to-date documentation for libraries and frameworks. No account needed.', url: 'https://mcp.context7.com/mcp', auth: 'none', docsUrl: 'https://github.com/upstash/context7' },
  { id: 'deepwiki', name: 'DeepWiki', description: 'Ask questions about public GitHub repositories. No account needed.', url: 'https://mcp.deepwiki.com/mcp', auth: 'none', docsUrl: 'https://docs.devin.ai/work-with-devin/deepwiki-mcp' },
  { id: 'huggingface', name: 'Hugging Face', description: 'Models, datasets and Spaces on the Hub.', url: 'https://huggingface.co/mcp', auth: 'none', docsUrl: 'https://huggingface.co/settings/mcp' },
] as const;

export function mcpCatalog(): Record<string, unknown>[] {
  return MCP_SUGGESTIONS.map((s) => ({ ...s, transport: 'http' }));
}

// ── MCP: add, remove, tools ─────────────────────────────────────────────────

export interface McpCreate {
  name: string;
  url?: string;
  command?: string;
  args?: string[];
  env?: Record<string, string>;
  auth?: 'none' | 'header' | 'oauth';
  bearerToken?: string;
  bots?: string[];
}

async function serversOf(d: ControlDeps, bot: string): Promise<Obj[]> {
  return arr(obj(await d.dashboard.get('/api/mcp/servers', { profile: bot })).servers).map(obj);
}

/** Adds a server to each bot asked for (all when none); none may have one by that name yet. */
export async function addMcpServer(d: ControlDeps, input: McpCreate): Promise<{ added: string[]; restartRequired: true }> {
  const name = input.name.trim();
  if (!SERVER_NAME.test(name)) throw new HttpProblem(400, 'validation_failed', 'a server name is letters, digits, - and _');
  const url = (input.url ?? '').trim();
  const command = (input.command ?? '').trim();
  if ((url === '') === (command === '')) throw new HttpProblem(400, 'validation_failed', 'give a URL (remote server) or a command (local server), not both');
  const auth = input.auth ?? 'none';
  const body: Obj = { name };
  if (url !== '') {
    let parsed: URL;
    try {
      parsed = new URL(url);
    } catch {
      throw new HttpProblem(400, 'validation_failed', 'not a URL');
    }
    if (parsed.protocol !== 'https:' && parsed.protocol !== 'http:') throw new HttpProblem(400, 'validation_failed', 'the URL must be http or https');
    body.url = url;
    body.auth = auth;
    if (auth === 'header') {
      const token = (input.bearerToken ?? '').trim();
      if (token === '') throw new HttpProblem(400, 'validation_failed', 'this server needs a token');
      body.bearer_token = token;
    } else if ((input.bearerToken ?? '').trim() !== '') {
      throw new HttpProblem(400, 'validation_failed', 'a token is only for servers that use one');
    }
  } else {
    if (auth !== 'none') throw new HttpProblem(400, 'validation_failed', 'local servers take keys as environment values, not sign-in');
    body.command = command;
    body.args = (input.args ?? []).map((a) => a.trim()).filter((a) => a !== '');
    const env: Record<string, string> = {};
    for (const [k, v] of Object.entries(input.env ?? {})) {
      if (!ENV_KEY.test(k)) throw new HttpProblem(400, 'validation_failed', `not an environment name: ${k.slice(0, 40)}`);
      env[k] = v;
    }
    body.env = env;
  }
  const bots = botsFor(d, input.bots);
  const taken: string[] = [];
  for (const b of bots) if ((await serversOf(d, b)).some((s) => str(s.name) === name)) taken.push(b);
  if (taken.length > 0) throw new HttpProblem(409, 'mcp_server_exists', `a server named ${name} is already there (${taken.join(', ')})`);
  const added: string[] = [];
  for (const b of bots) {
    await d.dashboard.post('/api/mcp/servers', { profile: b, body: { ...body, profile: b }, timeoutMs: 30_000 });
    added.push(b);
  }
  return { added, restartRequired: true };
}

/** Removes a server from one bot, or from every bot that has it. */
export async function removeMcpServer(d: ControlDeps, name: string, bot: string | undefined): Promise<{ restartRequired: true }> {
  checkName(name);
  const bots = bot === undefined ? botsFor(d, undefined) : botsFor(d, [bot]);
  let removed = 0;
  for (const b of bots) {
    try {
      await d.dashboard.delete(`/api/mcp/servers/${encodeURIComponent(name)}`, { profile: b });
      removed++;
    } catch (err) {
      if (!(err instanceof HttpProblem && err.status === 404)) throw err;
    }
  }
  if (removed === 0) throw new HttpProblem(404, 'mcp_server_not_found', 'no MCP server with this name');
  return { restartRequired: true };
}

/** Which of a server's tools the bots may use: `include` (only these) or `exclude` (all but these); both null = all. */
export async function setMcpTools(
  d: ControlDeps,
  name: string,
  input: { include?: string[] | null; exclude?: string[] | null; bots?: string[] },
): Promise<{ restartRequired: true }> {
  checkName(name);
  const body: Obj = {};
  if (input.include != null) body.include = [...new Set(input.include)];
  if (input.exclude != null) body.exclude = [...new Set(input.exclude)];
  for (const b of botsFor(d, input.bots)) {
    try {
      await d.dashboard.put(`/api/mcp/servers/${encodeURIComponent(name)}/tools`, { profile: b, body: { ...body, profile: b } });
    } catch (err) {
      if (!(err instanceof HttpProblem && err.status === 404)) throw err;
    }
  }
  return { restartRequired: true };
}

// ── MCP: OAuth sign-in ──────────────────────────────────────────────────────

/** Where the phone's browser comes back after signing in: the companion, which hands it to Hermes. */
export function mcpCallbackUrl(publicUrl: string, name: string): string {
  return `${publicUrl}/mcp-servers/${encodeURIComponent(name)}/oauth-callback`;
}

function flowJson(res: Obj, bot: string): Record<string, unknown> {
  const status = str(res.status);
  return {
    flowId: str(res.flow_id) ?? '',
    bot,
    status: status === 'authorization_required' || status === 'approved' || status === 'error' ? status : 'starting',
    authorizationUrl: str(res.authorization_url),
    error: redact(str(res.error)),
  };
}

/**
 * Starts Hermes's sign-in for a server that uses OAuth. Hermes sends the
 * browser back to its own address, which a phone cannot reach; so, when the
 * companion knows its public URL, it first points the server's
 * `oauth.redirect_uri` (a Hermes setting for a proxied callback) at the
 * companion's callback route, which passes the answer on. On an existing
 * Hermes that is a change to the user's own install: it needs the
 * `mcp_sign_in_redirect` permission (Your Hermes), else 409 `consent_required`.
 */
export async function startMcpSignIn(d: ControlDeps, name: string, bot: string | undefined): Promise<Record<string, unknown>> {
  checkName(name);
  const b = bot ?? DEFAULT_BOT_ID;
  requireBot(d, b);
  const server = (await serversOf(d, b)).find((s) => str(s.name) === name);
  if (server === undefined) throw new HttpProblem(404, 'mcp_server_not_found', 'this bot has no MCP server with this name');
  const publicUrl = d.publicUrl ?? null;
  if (publicUrl !== null && str(server.source) !== 'plugin') {
    const cfg = obj(obj(obj(await d.dashboard.get('/api/config', { profile: b })).mcp_servers)[name]);
    const current = str(obj(cfg.oauth).redirect_uri);
    const wanted = mcpCallbackUrl(publicUrl, name);
    if (current === null || current === '' || current === wanted || current.endsWith(`/mcp-servers/${encodeURIComponent(name)}/oauth-callback`)) {
      if (current !== wanted) {
        // An existing Hermes (remote mode) is the user's own: its settings change only with their say-so.
        if (!d.consents.granted('mcp_sign_in_redirect')) {
          throw new HttpProblem(
            409,
            'consent_required',
            'Signing in from the phone changes this server\'s sign-in return address in your Hermes. Allow it in Settings → Your Hermes, or sign in from Hermes itself.',
          );
        }
        await d.dashboard.put('/api/config', { profile: b, body: { config: { mcp_servers: { [name]: { oauth: { redirect_uri: wanted } } } } } });
      }
    }
  }
  const res = obj(await d.dashboard.post(`/api/mcp/servers/${encodeURIComponent(name)}/auth`, { profile: b, timeoutMs: 45_000 }));
  if (str(res.flow_id) === null) throw new HttpProblem(502, 'hermes_error', 'Hermes did not start the sign-in');
  return flowJson(res, b);
}

function checkFlow(flowId: string): void {
  if (!FLOW_ID.test(flowId)) throw new HttpProblem(404, 'hermes_not_found', 'no such sign-in');
}

export async function mcpSignInStatus(d: ControlDeps, name: string, flowId: string, bot: string | undefined): Promise<Record<string, unknown>> {
  checkName(name);
  checkFlow(flowId);
  const b = bot ?? DEFAULT_BOT_ID;
  requireBot(d, b);
  const res = obj(await d.dashboard.get(`/api/mcp/oauth/flows/${flowId}`, { profile: b }));
  if (str(res.server_name) !== null && str(res.server_name) !== name) throw new HttpProblem(404, 'hermes_not_found', 'no such sign-in');
  return flowJson(res, b);
}

export async function cancelMcpSignIn(d: ControlDeps, name: string, flowId: string, bot: string | undefined): Promise<void> {
  checkName(name);
  checkFlow(flowId);
  const b = bot ?? DEFAULT_BOT_ID;
  requireBot(d, b);
  await d.dashboard.delete(`/api/mcp/oauth/flows/${flowId}`, { profile: b });
}

const PAGE = (title: string, line: string): string =>
  `<!doctype html><html lang="en"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><title>${title}</title>` +
  '<style>body{font-family:system-ui,sans-serif;background:#111;color:#eee;display:grid;place-items:center;min-height:90vh;margin:0}main{max-width:28rem;padding:2rem;text-align:center}p{color:#aaa;line-height:1.5}</style>' +
  `</head><body><main><h1>${title}</h1><p>${line}</p></main></body></html>`;

/**
 * The browser's return from an MCP sign-in: hands the code and state to
 * Hermes (which checks the state against the sign-in it started) and shows
 * a short page. No device token: the state is the credential.
 */
export async function mcpOAuthCallback(d: ControlDeps, name: string, query: Record<string, string | undefined>): Promise<{ status: number; html: string }> {
  if (!/^[A-Za-z0-9][A-Za-z0-9._:@-]{0,199}$/.test(name)) return { status: 404, html: PAGE('Sign-in link expired', 'Start the sign-in again from the app.') };
  const pass: Record<string, string> = {};
  for (const k of ['code', 'state', 'error', 'iss'] as const) {
    const v = query[k];
    if (typeof v === 'string' && v.length <= 4096) pass[k] = v;
  }
  try {
    await d.dashboard.get(`/api/mcp/oauth/callback/${encodeURIComponent(name)}`, { query: pass, timeoutMs: 30_000 });
  } catch (err) {
    if (err instanceof HttpProblem && err.status === 404) return { status: 404, html: PAGE('Sign-in link expired', 'Start the sign-in again from the app.') };
    return { status: 400, html: PAGE('Sign-in did not finish', 'Go back to the app for details, then try again.') };
  }
  if (pass.error !== undefined) return { status: 400, html: PAGE('Sign-in cancelled', 'Go back to the app.') };
  return { status: 200, html: PAGE('Signed in', 'You can close this page and go back to the app.') };
}

// ── Plugins: catalog, install, update, remove ───────────────────────────────

const CATALOG_NAME = /^[a-z0-9][a-z0-9_-]{0,63}$/;
const PLUGIN_SOURCE = /^[A-Za-z0-9][A-Za-z0-9._:@/#+~-]{0,299}$/;

/** Hermes's curated plugin catalog (thousands of entries), searched and cut to a page here. */
export async function pluginCatalog(d: ControlDeps, q: string, category: string | undefined, limit: number): Promise<Record<string, unknown>> {
  const res = obj(await d.dashboard.get('/api/dashboard/plugins/catalog', { profile: DEFAULT_BOT_ID, timeoutMs: 60_000 }));
  const needle = q.trim().toLowerCase();
  const all = arr(res.entries)
    .map(obj)
    .filter((e) => str(e.name) !== null)
    .filter((e) => category === undefined || category === '' || str(e.category) === category)
    .filter((e) => needle === '' || [e.name, e.title, e.description].some((x) => (str(x) ?? '').toLowerCase().includes(needle)));
  const tierRank = (t: string | null): number => (t === 'official' ? 0 : t === 'verified' ? 1 : 2);
  all.sort((a, b) => Number(bool(b.installed)) - Number(bool(a.installed)) || tierRank(str(a.tier)) - tierRank(str(b.tier)) || (str(a.name) ?? '').localeCompare(str(b.name) ?? ''));
  return {
    total: all.length,
    entries: all.slice(0, limit).map((e) => {
      const name = str(e.name) ?? '';
      const title = str(e.title) ?? '';
      const docs = str(e.docs_url) ?? '';
      return {
        name,
        title: title === '' ? name : title,
        description: str(e.description) ?? '',
        tier: str(e.tier) ?? 'community',
        category: str(e.category) ?? 'general',
        version: str(e.version) || null,
        docsUrl: docs === '' ? null : docs,
        requiresEnv: arr(obj(e.capabilities).requires_env).filter((x): x is string => typeof x === 'string'),
        installed: bool(e.installed),
        updateAvailable: bool(e.update_available),
      };
    }),
  };
}

/**
 * Installs a plugin from the catalog (or a git source), the way Hermes's
 * Plugins page does: a fresh install is switched on. Hermes does the whole
 * install in this one call (a clone and its Python packages), so it can take
 * minutes. A refusal is `ok:false` with Hermes's reason.
 */
export async function installPlugin(d: ControlDeps, input: { catalogName?: string; identifier?: string }): Promise<Record<string, unknown>> {
  const catalogName = (input.catalogName ?? '').trim();
  const identifier = (input.identifier ?? '').trim();
  if ((catalogName === '') === (identifier === '')) throw new HttpProblem(400, 'validation_failed', 'give a catalog name or a source, not both');
  if (catalogName !== '' && !CATALOG_NAME.test(catalogName)) throw new HttpProblem(400, 'validation_failed', 'not a catalog name');
  if (identifier !== '' && !PLUGIN_SOURCE.test(identifier)) throw new HttpProblem(400, 'validation_failed', 'not a plugin source');
  let res: Obj;
  try {
    res = obj(await d.dashboard.post('/api/dashboard/agent-plugins/install', { profile: DEFAULT_BOT_ID, body: { identifier, catalog_name: catalogName === '' ? null : catalogName, enable: true, force: false }, timeoutMs: 600_000 }));
  } catch (err) {
    if (err instanceof HttpProblem && err.status === 400) return { ok: false, name: null, enabled: false, restartRequired: false, missingEnv: [], warnings: [], error: err.message };
    throw err;
  }
  return {
    ok: bool(res.ok),
    name: str(res.plugin_name),
    enabled: bool(res.enabled),
    restartRequired: bool(res.restart_required),
    missingEnv: arr(res.missing_env).filter((x): x is string => typeof x === 'string'),
    warnings: arr(res.warnings).map((w) => redact(typeof w === 'string' ? w : JSON.stringify(w)) ?? '').filter((w) => w !== '').slice(0, 10),
    error: redact(str(res.error)),
  };
}

/** Updates one plugin. A widened plugin or a cautious scan is `needs_review` (nothing changed). */
export async function updatePlugin(d: ControlDeps, name: string): Promise<Record<string, unknown>> {
  checkName(name);
  let res: Obj;
  try {
    res = obj(await d.dashboard.post(`/api/dashboard/agent-plugins/${encodeURIComponent(name)}/update`, { profile: DEFAULT_BOT_ID, body: {}, timeoutMs: 600_000 }));
  } catch (err) {
    if (err instanceof HttpProblem && err.status === 400) return { status: 'failed', restartRequired: false, error: err.message };
    throw err;
  }
  if (bool(res.consent_required) || bool(res.scan_blocked) || bool(res.held)) return { status: 'needs_review', restartRequired: false, error: redact(str(res.error)) };
  const current = bool(res.unchanged);
  return { status: current ? 'current' : 'updated', restartRequired: !current && (res.restart_required === undefined || bool(res.restart_required)), error: null };
}

export async function updateAllPlugins(d: ControlDeps): Promise<Record<string, unknown>> {
  const res = obj(await d.dashboard.post('/api/dashboard/agent-plugins/update-all', { profile: DEFAULT_BOT_ID, timeoutMs: 600_000 }));
  const results = arr(res.results).map(obj).map((r) => {
    const status = str(r.status);
    return {
      name: str(r.name) ?? '',
      status: status === 'updated' || status === 'current' || status === 'needs_review' ? status : 'failed',
      detail: redact(str(r.detail)),
    };
  });
  return { results, restartRequired: results.some((r) => r.status === 'updated') };
}

export async function removePlugin(d: ControlDeps, name: string): Promise<{ restartRequired: true }> {
  checkName(name);
  await d.dashboard.delete(`/api/dashboard/agent-plugins/${encodeURIComponent(name)}`, { profile: DEFAULT_BOT_ID, timeoutMs: 60_000 });
  return { restartRequired: true };
}
