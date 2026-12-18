import { HttpProblem } from '../http/errors.ts';
import { hermesDetail } from './dashboard.ts';
import { gateway, requireBot, type ControlDeps } from './deps.ts';
import { arr, bool, num, obj, str, type Obj } from './json.ts';

/**
 * A bot's tools and who provides them (web search, browser, voice, speech to
 * text, image and video generation, X search, computer use): Hermes's tool
 * settings, per profile (`/api/tools/toolsets*?profile=<bot>`).
 *
 * On and off is the companion's own rule, not the dashboard's toggle: that
 * one writes `platform_toolsets.cli`, which the bots' API server ignores
 * (it reads `platform_toolsets.api_server`). Off is `agent.disabled_toolsets`
 * (every surface); on takes it out of that list, and adds it to
 * `platform_toolsets.api_server` when that list is spelled out. Speech to
 * text has no toolset: its switch is its own `stt.enabled`, which the
 * dashboard's toggle writes.
 *
 * Keys go to the bot's .env through Hermes and come back as set or not.
 */

/** Toolsets Hermes offers a choice of providers for (TOOL_CATEGORIES in hermes_cli/tools_config.py). */
export const PROVIDER_TOOLSETS: ReadonlySet<string> = new Set(['web', 'browser', 'tts', 'stt', 'image_gen', 'video_gen', 'x_search', 'computer_use']);
const CONFIG_ONLY: ReadonlySet<string> = new Set(['stt']);
const TOOLSET = /^[a-z0-9][a-z0-9_-]{0,63}$/;
const KEY = /^[A-Z][A-Z0-9_]{0,99}$/;
const redact = (s: string | null): string | null => (s === null ? null : (hermesDetail(s) ?? null));
const strings = (x: unknown): string[] => arr(x).filter((t): t is string => typeof t === 'string');

async function toolsetRows(d: ControlDeps, bot: string): Promise<Obj[]> {
  return arr(await d.dashboard.get('/api/tools/toolsets', { profile: bot, timeoutMs: 30_000 })).map(obj);
}

async function knownToolset(d: ControlDeps, bot: string, name: string): Promise<Obj> {
  requireBot(d, bot);
  if (!TOOLSET.test(name)) throw new HttpProblem(404, 'toolset_not_found', 'no tool with this name');
  const row = (await toolsetRows(d, bot)).find((r) => str(r.name) === name);
  if (row === undefined) throw new HttpProblem(404, 'toolset_not_found', 'no tool with this name');
  return row;
}

/** `GET /bots/{id}/tools`: each tool, whether the bot has it on, and whether it has providers to choose from. */
export async function listTools(d: ControlDeps, bot: string): Promise<Record<string, unknown>[]> {
  requireBot(d, bot);
  const [rows, config, live] = await Promise.all([
    toolsetRows(d, bot),
    d.dashboard.get('/api/config', { profile: bot }),
    gateway(d, bot, 'GET', '/v1/toolsets').catch(() => null),
  ]);
  const disabled = new Set(strings(obj(obj(config).agent).disabled_toolsets));
  const apiList = obj(obj(config).platform_toolsets).api_server;
  const byGateway = new Map(arr(obj(live).data).map(obj).map((t) => [str(t.name) ?? '', bool(t.enabled)]));
  return rows
    .filter((r) => str(r.name) !== null)
    .map((r) => {
      const name = str(r.name) ?? '';
      let on: boolean;
      if (CONFIG_ONLY.has(name)) on = bool(r.enabled);
      else if (disabled.has(name)) on = false;
      else if (byGateway.has(name)) on = byGateway.get(name) === true;
      else if (Array.isArray(apiList)) on = apiList.includes(name);
      else on = bool(r.enabled);
      return {
        name,
        label: str(r.label) ?? name,
        description: str(r.description) ?? '',
        enabled: on,
        configured: bool(r.configured),
        hasProviders: PROVIDER_TOOLSETS.has(name),
      };
    });
}

/** `PUT /bots/{id}/tools/{toolset}`: on or off for the bot (see the module comment for how). */
export async function setToolEnabled(d: ControlDeps, bot: string, name: string, enabled: boolean): Promise<Record<string, unknown>> {
  await knownToolset(d, bot, name);
  if (CONFIG_ONLY.has(name)) {
    const res = obj(await d.dashboard.put(`/api/tools/toolsets/${name}`, { profile: bot, body: { enabled, profile: bot } }));
    return { enabled, postSetupStarted: str(res.post_setup_started) };
  }
  const config = obj(await d.dashboard.get('/api/config', { profile: bot }));
  const agentDisabled = strings(obj(config.agent).disabled_toolsets).filter((t) => t !== name);
  const patch: Obj = { agent: { disabled_toolsets: enabled ? agentDisabled : [...agentDisabled, name] } };
  const apiList = obj(config.platform_toolsets).api_server;
  if (enabled && Array.isArray(apiList) && !apiList.includes(name)) patch.platform_toolsets = { api_server: [...strings(apiList), name] };
  await d.dashboard.put('/api/config', { profile: bot, body: { config: patch } });
  return { enabled, postSetupStarted: null };
}

function providerJson(p: Obj, name: string): Record<string, unknown> {
  // Only `env_vars`: the env route refuses the others (`alt_env_vars`, which a sign-in replaces).
  const keys = arr(p.env_vars).map(obj).map((e) => ({
    key: str(e.key) ?? '',
    label: str(e.prompt) ?? str(e.key) ?? '',
    url: str(e.url),
    set: bool(e.is_set),
  }));
  const status = str(p.status);
  return {
    name: str(p.name) ?? '',
    badge: str(p.badge) ?? '',
    tag: str(p.tag) ?? '',
    active: bool(p.is_active),
    status: status === 'ready' || status === 'needs_keys' || status === 'needs_auth' || status === 'needs_setup' ? status : 'unknown',
    needsSubscription: bool(p.requires_nous_auth),
    keys: keys.filter((k) => k.key !== ''),
    postSetup: str(p.post_setup),
    webCapabilities: name === 'web' ? strings(p.capabilities) : [],
  };
}

/** `GET /bots/{id}/tools/{toolset}`: its providers (which is in use, what each needs), and models to choose from. */
export async function getTool(d: ControlDeps, bot: string, name: string): Promise<Record<string, unknown>> {
  const row = await knownToolset(d, bot, name);
  const [config, models] = await Promise.all([
    d.dashboard.get(`/api/tools/toolsets/${name}/config`, { profile: bot, timeoutMs: 30_000 }),
    d.dashboard.get(`/api/tools/toolsets/${name}/models`, { profile: bot, timeoutMs: 30_000 }).catch(() => null),
  ]);
  const c = obj(config);
  const m = obj(models);
  return {
    name,
    label: str(row.label) ?? name,
    description: str(row.description) ?? '',
    activeProvider: str(c.active_provider),
    providers: arr(c.providers).map((p) => providerJson(obj(p), name)),
    searchBackend: name === 'web' ? str(c.active_search_backend) : null,
    extractBackend: name === 'web' ? str(c.active_extract_backend) : null,
    ...(bool(m.has_models)
      ? {
          models: {
            current: str(m.current),
            default: str(m.default),
            options: arr(m.models).map(obj).map((x) => ({ id: str(x.id) ?? '', name: str(x.display) ?? str(x.id) ?? '', speed: str(x.speed) ?? '', price: str(x.price) ?? '' })).filter((x) => x.id !== ''),
          },
        }
      : {}),
  };
}

/** The bots a change goes to: this one, or every bot (skipping those Hermes says lack the tool). */
async function eachBot(d: ControlDeps, bot: string, all: boolean | undefined, run: (b: string) => Promise<void>): Promise<void> {
  await run(bot);
  if (all !== true) return;
  for (const p of d.profiles.profiles) {
    if (p.botId === bot) continue;
    try {
      await run(p.botId);
    } catch (err) {
      // A tool only some profiles have (a plugin's): the others have nothing to change.
      if (!(err instanceof HttpProblem && (err.status === 400 || err.status === 404))) throw err;
    }
  }
}

/** `PUT /bots/{id}/tools/{toolset}/provider`: who provides the tool. Web search can pick search and extract apart. */
export async function setToolProvider(
  d: ControlDeps,
  bot: string,
  name: string,
  input: { provider: string; capability?: 'search' | 'extract'; allBots?: boolean },
): Promise<Record<string, unknown>> {
  await knownToolset(d, bot, name);
  const provider = input.provider.trim();
  if (provider === '' || provider.length > 200) throw new HttpProblem(400, 'validation_failed', 'provider is required');
  if (input.capability !== undefined && name !== 'web') throw new HttpProblem(400, 'validation_failed', 'only web search has separate search and extract providers');
  let needsSubscription = false;
  await eachBot(d, bot, input.allBots, async (b) => {
    const body: Obj = { provider, profile: b };
    if (input.capability !== undefined) body.capability = input.capability;
    const res = obj(await d.dashboard.put(`/api/tools/toolsets/${name}/provider`, { profile: b, body }));
    if (b === bot) needsSubscription = bool(res.needs_nous_auth);
  });
  return { provider, needsSubscription };
}

/** `PUT /bots/{id}/tools/{toolset}/keys`: a provider's keys; an empty value leaves a key as it is. */
export async function setToolKeys(d: ControlDeps, bot: string, name: string, input: { values: Record<string, string>; allBots?: boolean }): Promise<Record<string, unknown>> {
  await knownToolset(d, bot, name);
  const env: Record<string, string> = {};
  for (const [k, v] of Object.entries(input.values)) {
    if (!KEY.test(k)) throw new HttpProblem(400, 'validation_failed', `not a key name: ${k.slice(0, 40)}`);
    if (v.length > 4096 || /[\r\n]/.test(v)) throw new HttpProblem(400, 'validation_failed', `${k} must be one line, up to 4096 characters`);
    if (v.trim() !== '') env[k] = v.trim();
  }
  if (Object.keys(env).length === 0) throw new HttpProblem(400, 'validation_failed', 'nothing to save');
  let set: Record<string, boolean> = {};
  await eachBot(d, bot, input.allBots, async (b) => {
    const res = obj(await d.dashboard.put(`/api/tools/toolsets/${name}/env`, { profile: b, body: { env, profile: b } }));
    if (b === bot) set = Object.fromEntries(Object.entries(obj(res.is_set)).map(([k, v]) => [k, v === true]));
  });
  return { set };
}

/** `PUT /bots/{id}/tools/{toolset}/model`: the model image or video generation uses. */
export async function setToolModel(d: ControlDeps, bot: string, name: string, input: { model: string; allBots?: boolean }): Promise<void> {
  await knownToolset(d, bot, name);
  const model = input.model.trim();
  if (model === '' || model.length > 200) throw new HttpProblem(400, 'validation_failed', 'model is required');
  await eachBot(d, bot, input.allBots, async (b) => {
    await d.dashboard.put(`/api/tools/toolsets/${name}/model`, { profile: b, body: { model, profile: b } });
  });
}

/** `POST /bots/{id}/tools/{toolset}/setup`: starts a provider's install (a local browser, a voice model). */
export async function startToolSetup(d: ControlDeps, bot: string, name: string, key: string): Promise<Record<string, unknown>> {
  await knownToolset(d, bot, name);
  if (!/^[a-z0-9][a-z0-9_-]{0,63}$/.test(key)) throw new HttpProblem(400, 'validation_failed', 'not a setup step');
  await d.dashboard.post(`/api/tools/toolsets/${name}/post-setup`, { profile: bot, body: { key, profile: bot }, timeoutMs: 30_000 });
  return toolSetupStatus(d, bot, name);
}

/** `GET /bots/{id}/tools/{toolset}/setup`: whether the install still runs, and the end of its output. */
export async function toolSetupStatus(d: ControlDeps, bot: string, name: string): Promise<Record<string, unknown>> {
  requireBot(d, bot);
  if (!TOOLSET.test(name)) throw new HttpProblem(404, 'toolset_not_found', 'no tool with this name');
  const res = obj(await d.dashboard.get('/api/actions/tools-post-setup/status', { query: { lines: 40 } }));
  return {
    running: bool(res.running),
    exitCode: num(res.exit_code),
    lines: strings(res.lines).slice(-20).map((l) => redact(l) ?? ''),
  };
}
