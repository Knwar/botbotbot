import { HttpProblem } from '../http/errors.ts';
import { DEFAULT_BOT_ID } from '../hermes/profiles.ts';
import { requireBot, type ControlDeps } from './deps.ts';
import { arr, bool, num, obj, str } from './json.ts';

/**
 * Skills, plugins and MCP servers, across bots ("All bots" or one). Each bot
 * is a Hermes profile with its own lists, so the app's view merges them by
 * name and says which bots have each one on.
 */
const NAME = /^[A-Za-z0-9][A-Za-z0-9._:@/-]{0,199}$/;

export function botsFor(d: ControlDeps, bots: string[] | undefined): string[] {
  const all = d.profiles.profiles.map((p) => p.botId);
  if (bots === undefined || bots.length === 0) return all;
  for (const b of bots) requireBot(d, b);
  return bots;
}

export function checkName(name: string): void {
  if (!NAME.test(name)) throw new HttpProblem(400, 'validation_failed', 'not a valid name');
}

export async function listSkills(d: ControlDeps): Promise<Record<string, unknown>[]> {
  const bots = d.profiles.profiles.map((p) => p.botId);
  const lists = await Promise.all(bots.map(async (b) => [b, arr(await d.dashboard.get('/api/skills', { profile: b })).map(obj)] as const));
  const merged = new Map<string, { name: string; description: string; category: string | null; provenance: string | null; enabledFor: string[]; installedFor: string[] }>();
  for (const [bot, skills] of lists) {
    for (const s of skills) {
      const name = str(s.name);
      if (name === null) continue;
      let m = merged.get(name);
      if (m === undefined) {
        m = { name, description: str(s.description) ?? '', category: str(s.category), provenance: str(s.provenance), enabledFor: [], installedFor: [] };
        merged.set(name, m);
      }
      m.installedFor.push(bot);
      if (bool(s.enabled)) m.enabledFor.push(bot);
    }
  }
  return [...merged.values()].sort((a, b) => (a.provenance === 'bundled' ? 1 : 0) - (b.provenance === 'bundled' ? 1 : 0) || a.name.localeCompare(b.name));
}

export async function setSkill(d: ControlDeps, name: string, input: { enabled: boolean; bots?: string[] }): Promise<void> {
  checkName(name);
  for (const b of botsFor(d, input.bots)) {
    await d.dashboard.put('/api/skills/toggle', { profile: b, body: { name, enabled: input.enabled, profile: b } });
  }
}

export async function searchHub(d: ControlDeps, q: string): Promise<Record<string, unknown>[]> {
  if (q.trim() === '') {
    const res = obj(await d.dashboard.get('/api/skills/hub/sources', { profile: DEFAULT_BOT_ID }));
    return arr(res.featured).map(hubSkill);
  }
  const res = obj(await d.dashboard.get('/api/skills/hub/search', { profile: DEFAULT_BOT_ID, query: { q: q.slice(0, 200), source: 'all', limit: 30 }, timeoutMs: 45_000 }));
  return arr(res.results).map(hubSkill);
}

function hubSkill(x: unknown): Record<string, unknown> {
  const s = obj(x);
  return {
    name: str(s.name) ?? '',
    description: str(s.description) ?? '',
    identifier: str(s.identifier) ?? '',
    source: str(s.source),
    trustLevel: str(s.trust_level),
    tags: arr(s.tags).filter((t): t is string => typeof t === 'string'),
  };
}

/** Starts `hermes -p <bot> skills install <identifier>` for each bot; installs run in the background. */
export async function installHubSkill(d: ControlDeps, input: { identifier: string; bots?: string[] }): Promise<{ started: string[] }> {
  if (!/^[A-Za-z0-9][A-Za-z0-9._:@/+-]{0,299}$/.test(input.identifier)) throw new HttpProblem(400, 'validation_failed', 'not a skill identifier');
  const started: string[] = [];
  for (const b of botsFor(d, input.bots)) {
    await d.dashboard.post('/api/skills/hub/install', { profile: b, body: { identifier: input.identifier, profile: b } });
    started.push(b);
  }
  return { started };
}

export async function listPlugins(d: ControlDeps): Promise<Record<string, unknown>[]> {
  const hub = obj(await d.dashboard.get('/api/dashboard/plugins/hub', { profile: DEFAULT_BOT_ID }));
  const bots = d.profiles.profiles.map((p) => p.botId);
  const configs = await Promise.all(bots.map(async (b) => [b, obj(obj(await d.dashboard.get('/api/config', { profile: b })).plugins)] as const));
  return arr(hub.plugins)
    .map(obj)
    .filter((p) => !bool(p.user_hidden) && str(p.removed_reason) === null)
    .map((p) => {
      const name = str(p.name) ?? '';
      const defaultOn = str(p.runtime_status) === 'enabled';
      const enabledFor = configs
        .filter(([, cfg]) => {
          const on = arr(cfg.enabled).includes(name);
          const off = arr(cfg.disabled).includes(name);
          return on || (!off && defaultOn);
        })
        .map(([b]) => b);
      return {
        name,
        description: str(p.description) ?? '',
        version: str(p.version),
        source: str(p.source),
        enabledFor,
        needsAuth: bool(p.auth_required),
        canRemove: bool(p.can_remove),
        canUpdate: bool(p.can_update_git),
      };
    });
}

/** Per-bot plugin switch: the profile's `plugins.enabled/disabled` lists (the dashboard's own toggle ignores profiles). Needs a gateway restart. */
export async function setPlugin(d: ControlDeps, name: string, input: { enabled: boolean; bots?: string[] }): Promise<{ restartRequired: true }> {
  checkName(name);
  for (const b of botsFor(d, input.bots)) {
    const cfg = obj(obj(await d.dashboard.get('/api/config', { profile: b })).plugins);
    const enabled = new Set(arr(cfg.enabled).filter((x): x is string => typeof x === 'string'));
    const disabled = new Set(arr(cfg.disabled).filter((x): x is string => typeof x === 'string'));
    if (input.enabled) {
      enabled.add(name);
      disabled.delete(name);
    } else {
      disabled.add(name);
      enabled.delete(name);
    }
    await d.dashboard.put('/api/config', { profile: b, body: { config: { plugins: { enabled: [...enabled], disabled: [...disabled] } } } });
  }
  return { restartRequired: true };
}

/** A server's URL as the app may see it: no credentials, no query (tokens hide there). */
export function safeUrl(raw: string | null): string | null {
  if (raw === null || raw === '') return null;
  try {
    const u = new URL(raw);
    return `${u.protocol}//${u.host}${u.pathname}`;
  } catch {
    return null;
  }
}

const names = (x: unknown): string[] | null => (Array.isArray(x) ? x.filter((t): t is string => typeof t === 'string') : null);

export async function listMcpServers(d: ControlDeps): Promise<Record<string, unknown>[]> {
  const bots = d.profiles.profiles.map((p) => p.botId);
  const lists = await Promise.all(bots.map(async (b) => [b, arr(obj(await d.dashboard.get('/api/mcp/servers', { profile: b })).servers).map(obj)] as const));
  const merged = new Map<string, Record<string, unknown> & { enabledFor: string[]; installedFor: string[] }>();
  for (const [bot, servers] of lists) {
    for (const s of servers) {
      const name = str(s.name);
      if (name === null) continue;
      let m = merged.get(name);
      if (m === undefined) {
        const tools = s.tools;
        const filter = obj(tools);
        const auth = str(s.auth);
        m = {
          name,
          transport: str(s.transport),
          description: str(s.description),
          enabledFor: [],
          installedFor: [],
          tools: Array.isArray(tools) ? tools.length : num(tools),
          url: safeUrl(str(s.url)),
          command: str(s.command),
          auth: auth === 'oauth' || auth === 'header' ? auth : 'none',
          source: str(s.source) === 'plugin' ? 'plugin' : 'config',
          plugin: str(s.plugin),
          toolsInclude: names(filter.include),
          toolsExclude: names(filter.exclude),
        };
        merged.set(name, m);
      }
      m.installedFor.push(bot);
      if (s.enabled !== false) m.enabledFor.push(bot);
    }
  }
  return [...merged.values()].sort((a, b) => String(a.name).localeCompare(String(b.name)));
}

export async function setMcpServer(d: ControlDeps, name: string, input: { enabled: boolean; bots?: string[] }): Promise<{ restartRequired: true }> {
  checkName(name);
  for (const b of botsFor(d, input.bots)) {
    try {
      await d.dashboard.put(`/api/mcp/servers/${encodeURIComponent(name)}/enabled`, { profile: b, body: { enabled: input.enabled, profile: b } });
    } catch (err) {
      // A bot that does not have this server has nothing to switch.
      if (!(err instanceof HttpProblem && err.status === 404)) throw err;
    }
  }
  return { restartRequired: true };
}

/** Connects to the server (or reads the live one) and lists its tools. */
export async function testMcpServer(d: ControlDeps, name: string, bot: string = DEFAULT_BOT_ID): Promise<Record<string, unknown>> {
  checkName(name);
  requireBot(d, bot);
  const res = obj(await d.dashboard.post(`/api/mcp/servers/${encodeURIComponent(name)}/test`, { profile: bot, timeoutMs: 45_000 }));
  return {
    ok: bool(res.ok),
    error: str(res.error)?.slice(0, 300) ?? null,
    tools: arr(res.tools).map((t) => (typeof t === 'string' ? t : (str(obj(t).name) ?? ''))).filter((t) => t !== ''),
  };
}
