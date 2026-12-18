import { randomBytes } from 'node:crypto';
import { readFileSync } from 'node:fs';
import { join } from 'node:path';
import { randomSeed } from '../appearance/store.ts';
import { defaultColor, defaultDisplayName, listBots, type Bot } from '../bots.ts';
import { HttpProblem } from '../http/errors.ts';
import { DEFAULT_BOT_ID, PROFILE_NAME, parseDotenv } from '../hermes/profiles.ts';
import { copyEndpointsTo } from './endpoints.ts';
import { expandEnv, gateway, isDefault, requireBot, type ControlDeps } from './deps.ts';
import { arr, bool, isoOf, obj, str } from './json.ts';

/** The tools the New bot screen offers, by Hermes toolset name. */
export const BOT_TOOLSETS = [
  { name: 'web', label: 'Web search' },
  { name: 'browser', label: 'Browser' },
  { name: 'memory', label: 'Memory' },
  { name: 'file', label: 'Files' },
  { name: 'terminal', label: 'Terminal' },
] as const;
const TOOLSET_NAMES: ReadonlySet<string> = new Set(BOT_TOOLSETS.map((t) => t.name));

const HEX = /^#[0-9A-Fa-f]{6}$/;
const AVATAR = /^(face:[a-z]+|https:\/\/\S{1,500})$/;
/** Keys a new profile must not inherit from the root .env: its own gateway identity. */
const NOT_COPIED = /^(API_SERVER_|HERMES_DASHBOARD)/;

export interface BotModel {
  provider: string;
  model: string;
}

export interface BotCreate {
  id: string;
  displayName: string;
  role?: string | null;
  description?: string | null;
  color?: string | null;
  avatar?: string | null;
  /** The seed of its generated picture; absent: a random one. */
  avatarSeed?: string | null;
  soul?: string | null;
  cloneFrom?: string | null;
  /** null or absent: the same model as Hermes (the default bot). */
  model?: string | null;
  modelProvider?: string | null;
  /** The New bot screen's tool choices; absent: all on. */
  toolsets?: string[];
  messageOtherBots?: boolean;
}

export interface BotUpdate {
  displayName?: string;
  role?: string | null;
  color?: string;
  avatar?: string | null;
  hidden?: boolean;
}

export interface SetupUpdate {
  description?: string;
  /** null: back to the default model. */
  model?: string | null;
  modelProvider?: string | null;
  toolsets?: string[];
  messageOtherBots?: boolean;
}

function botOf(d: ControlDeps, id: string): Bot {
  const bot = listBots(d.profiles.profiles, d.db, { includeHidden: true }).find((b) => b.id === id);
  if (bot === undefined) throw new HttpProblem(404, 'bot_not_found', 'no bot with this ID');
  return bot;
}

function checkMeta(input: { color?: string | null | undefined; avatar?: string | null | undefined; displayName?: string | undefined; role?: string | null | undefined }): void {
  if (input.color != null && !HEX.test(input.color)) throw new HttpProblem(400, 'validation_failed', 'color must look like #RRGGBB');
  if (input.avatar != null && !AVATAR.test(input.avatar)) throw new HttpProblem(400, 'validation_failed', 'avatar must be face:<name> or an https URL');
  if (input.displayName !== undefined && input.displayName.trim() === '') throw new HttpProblem(400, 'validation_failed', 'displayName must not be empty');
}

function checkToolsets(toolsets: string[] | undefined): void {
  for (const t of toolsets ?? []) if (!TOOLSET_NAMES.has(t)) throw new HttpProblem(400, 'validation_failed', `unknown tool: ${t}`);
}

/** Root .env keys a new profile needs (provider keys), without the root's own gateway key. */
function providerKeys(d: ControlDeps): Record<string, string> {
  let env: Record<string, string>;
  try {
    env = parseDotenv(readFileSync(join(d.hermesDataDir, '.env'), 'utf8'));
  } catch {
    env = {};
  }
  const out: Record<string, string> = {};
  for (const [k, v] of Object.entries(env)) if (!NOT_COPIED.test(k) && v !== '') out[k] = v;
  for (const [k, v] of Object.entries(d.hermesEnv)) if (out[k] === undefined && !(k === 'MODEL_API_KEY' && v === 'none')) out[k] = v;
  return out;
}

/** The profile's model as Hermes reports it, and the default bot's, to tell whether it follows the default. */
async function modelsOf(d: ControlDeps): Promise<Map<string, BotModel>> {
  const res = obj(await d.dashboard.get('/api/profiles'));
  const out = new Map<string, BotModel>();
  for (const p of arr(res.profiles)) {
    const o = obj(p);
    const name = str(o.name);
    if (name !== null) out.set(name, { provider: str(o.provider) ?? '', model: expandEnv(d, str(o.model) ?? '') });
  }
  return out;
}

async function setToolsets(d: ControlDeps, botId: string, toolsets: string[] | undefined, messageOtherBots: boolean | undefined): Promise<void> {
  const agent: Record<string, unknown> = {};
  if (toolsets !== undefined) {
    // Off = agent.disabled_toolsets (applies to every surface, keeps Hermes's other defaults);
    // the dashboard's own toggle writes platform_toolsets.cli, which phone sessions ignore.
    const current = obj(obj(await d.dashboard.get('/api/config', { profile: botId })).agent);
    const others = arr(current.disabled_toolsets).filter((t): t is string => typeof t === 'string' && !TOOLSET_NAMES.has(t));
    agent.disabled_toolsets = [...others, ...BOT_TOOLSETS.map((t) => t.name).filter((n) => !toolsets.includes(n))];
  }
  if (messageOtherBots !== undefined) agent.bot_mode_protocol = messageOtherBots;
  if (Object.keys(agent).length > 0) await d.dashboard.put('/api/config', { profile: botId, body: { config: { agent } } });
}

/** Marks the profile as a managed bot (ui_meta.hermes-bots), which "Message other bots" needs. */
async function markManaged(d: ControlDeps, botId: string, title: string): Promise<void> {
  try {
    await d.socket.call('profiles.configure', { name: botId, ui_meta: { 'hermes-bots': { title } } });
  } catch (err) {
    d.log?.warn({ botId, err: err instanceof Error ? err.message : String(err) }, 'could not mark the bot as managed');
  }
}

/** Waits until the gateway serves the new profile with its key (it picks new profiles up at once). */
async function waitServed(d: ControlDeps, botId: string): Promise<boolean> {
  for (let i = 0; i < 20; i++) {
    d.profiles.reload(`bot ${botId} created`);
    if (d.profiles.keyFor(botId) !== null) {
      try {
        await gateway(d, botId, 'GET', '/v1/models');
        return true;
      } catch {
        // not yet
      }
    }
    await new Promise((r) => setTimeout(r, 500));
  }
  return false;
}

/** The always-on conversation, created once per bot (title exactly "Bot Chat"). */
export async function ensureBotChat(d: ControlDeps, botId: string): Promise<string> {
  const found = obj(await gateway(d, botId, 'GET', '/api/sessions?title=Bot%20Chat&include_hidden=true&limit=1'));
  const first = obj(arr(found.data)[0]);
  const id = str(first.id);
  if (id !== null) return id;
  const created = obj(await gateway(d, botId, 'POST', '/api/sessions', { title: 'Bot Chat' }));
  const sid = str(obj(created.session).id) ?? str(created.id);
  if (sid === null) throw new HttpProblem(502, 'hermes_error', 'Hermes did not return the new session');
  return sid;
}

export interface ArchivedSession {
  id: string;
  title: string | null;
  lastActive: string | null;
}

/**
 * The bot's archived chats. Hermes's gateway session list leaves them out, so
 * they come from the dashboard's session list (`archived=only`), chats made
 * through the API only.
 */
export async function listArchivedSessions(d: ControlDeps, botId: string): Promise<{ sessions: ArchivedSession[] }> {
  requireBot(d, botId);
  const res = obj(
    await d.dashboard.get('/api/profiles/sessions', {
      profile: botId,
      query: { archived: 'only', source: 'api_server', limit: 200, order: 'recent' },
    }),
  );
  const sessions: ArchivedSession[] = [];
  for (const raw of arr(res.sessions)) {
    const s = obj(raw);
    const id = str(s.id) ?? str(s.session_id);
    // Pinned live chats are back-filled into this view: only archived rows count.
    if (id === null || !bool(s.archived)) continue;
    sessions.push({ id, title: str(s.title), lastActive: isoOf(s.last_active ?? s.started_at) });
  }
  return { sessions };
}

export async function createBot(d: ControlDeps, input: BotCreate): Promise<Bot> {
  if (!PROFILE_NAME.test(input.id) || input.id === DEFAULT_BOT_ID) {
    throw new HttpProblem(400, 'validation_failed', 'id must be letters, digits, - and _ (up to 64), and not "default"');
  }
  checkMeta(input);
  checkToolsets(input.toolsets);
  if (d.profiles.profile(input.id) !== undefined) throw new HttpProblem(409, 'bot_exists', 'a bot with this ID already exists');
  if (d.remote?.remoteFacts.multiplex === false) {
    // The profile would exist in Hermes, but its API server would not serve it to the app.
    throw new HttpProblem(409, 'hermes_single_profile', 'This Hermes serves only its main bot to apps. Turn on gateway.multiplex_profiles in its config.yaml, restart it, then add bots.');
  }
  if (input.cloneFrom != null) requireBot(d, input.cloneFrom);

  const body: Record<string, unknown> = { name: input.id };
  if (input.description != null && input.description.trim() !== '') body.description = input.description.trim();
  if (input.soul != null && input.soul.trim() !== '') body.soul = input.soul;
  if (input.cloneFrom != null) body.clone_from = input.cloneFrom;
  if (input.model != null && input.model !== '') {
    body.model = input.model;
    if (input.modelProvider != null && input.modelProvider !== '') body.provider = input.modelProvider;
  }
  await d.dashboard.post('/api/profiles', { body, timeoutMs: 60_000 });

  // A profile reads keys only from its own .env: give it a gateway key and the provider keys.
  const key = randomBytes(20).toString('hex');
  await d.dashboard.put('/api/env', { body: { key: 'API_SERVER_KEY', value: key, profile: input.id } });
  d.remote?.remember(input.id, key);
  if (d.mode === 'remote') {
    // An existing Hermes copies the main profile's keys into a new profile itself (its
    // "Share keys" default); the companion copies nothing of its own there.
  } else if (input.cloneFrom == null) {
    for (const [k, v] of Object.entries(providerKeys(d))) {
      await d.dashboard.put('/api/env', { body: { key: k, value: v, profile: input.id } });
    }
  } else {
    // A clone has the source's .env already; the model settings may still be missing (the root reads them from Compose).
    for (const [k, v] of Object.entries(d.hermesEnv)) {
      if (k === 'MODEL_API_KEY' && v === 'none') continue;
      await d.dashboard.put('/api/env', { body: { key: k, value: v, profile: input.id } });
    }
  }
  // Local model servers live in each profile's config.yaml: a new bot needs them to run on one
  // (on an existing Hermes, only when the user allowed sharing them with every bot).
  if (d.consents.granted('share_endpoints')) {
    await copyEndpointsTo(d, input.id, input.cloneFrom ?? DEFAULT_BOT_ID).catch((err: unknown) => {
      d.log?.warn({ botId: input.id, err: err instanceof Error ? err.message : String(err) }, 'could not copy the local model servers');
    });
  }
  await setToolsets(d, input.id, input.toolsets, input.messageOtherBots);

  const displayName = input.displayName.trim();
  d.db
    .prepare('INSERT INTO bots (id, display_name, color, avatar, hidden, role) VALUES (?, ?, ?, ?, 0, ?) ON CONFLICT(id) DO UPDATE SET display_name = excluded.display_name, color = excluded.color, avatar = excluded.avatar, hidden = 0, role = excluded.role')
    .run(input.id, displayName, input.color ?? defaultColor(input.id), input.avatar ?? null, input.role?.trim() || null);
  // A new bot (or one made again with a deleted bot's ID) starts with its own picture.
  await d.appearance.forget(input.id);
  d.appearance.init(input.id, input.avatarSeed ?? randomSeed());
  await markManaged(d, input.id, displayName);
  if (await waitServed(d, input.id)) {
    await ensureBotChat(d, input.id).catch((err: unknown) => {
      d.log?.warn({ botId: input.id, err: err instanceof Error ? err.message : String(err) }, 'could not open the Bot Chat');
    });
  } else {
    d.log?.warn({ botId: input.id }, 'the gateway does not serve the new bot yet');
  }
  return botOf(d, input.id);
}

export async function duplicateBot(d: ControlDeps, from: string, input: { id: string; displayName: string }): Promise<Bot> {
  const source = botOf(d, from);
  return createBot(d, { id: input.id, displayName: input.displayName, role: source.role, color: source.color, avatar: source.avatar, cloneFrom: from });
}

export function updateBot(d: ControlDeps, id: string, input: BotUpdate): Bot {
  const bot = botOf(d, id);
  checkMeta(input);
  const next = {
    displayName: input.displayName?.trim() ?? bot.displayName,
    color: input.color ?? bot.color,
    avatar: input.avatar === undefined ? bot.avatar : input.avatar,
    hidden: input.hidden ?? bot.hidden,
    role: input.role === undefined ? bot.role : input.role?.trim() || null,
  };
  d.db
    .prepare('INSERT INTO bots (id, display_name, color, avatar, hidden, role) VALUES (?, ?, ?, ?, ?, ?) ON CONFLICT(id) DO UPDATE SET display_name = excluded.display_name, color = excluded.color, avatar = excluded.avatar, hidden = excluded.hidden, role = excluded.role')
    .run(id, next.displayName === defaultDisplayName(id) && input.displayName === undefined ? null : next.displayName, next.color, next.avatar, next.hidden ? 1 : 0, next.role);
  if (input.displayName !== undefined && d.dashboard.configured) void markManaged(d, id, next.displayName);
  return botOf(d, id);
}

export async function deleteBot(d: ControlDeps, id: string): Promise<void> {
  requireBot(d, id);
  if (isDefault(id)) throw new HttpProblem(409, 'bot_is_default', 'the main Hermes bot cannot be deleted');
  await d.dashboard.delete(`/api/profiles/${encodeURIComponent(id)}`, { profile: id, timeoutMs: 60_000 });
  d.db.transaction(() => {
    d.db.prepare('DELETE FROM bots WHERE id = ?').run(id);
    d.db.prepare('DELETE FROM task_prefs WHERE bot_id = ?').run(id);
    d.db.prepare('DELETE FROM task_runs WHERE bot_id = ?').run(id);
    d.db.prepare('DELETE FROM scheduler_pauses WHERE bot_id = ?').run(id);
  })();
  await d.appearance.forget(id);
  d.profiles.reload(`bot ${id} deleted`);
}

export async function getSetup(d: ControlDeps, id: string): Promise<Record<string, unknown>> {
  const bot = botOf(d, id);
  const [models, toolsets, config, jobs, sessions, graph, skills, mcp] = await Promise.all([
    modelsOf(d),
    gateway(d, id, 'GET', '/v1/toolsets').catch(() => null),
    d.dashboard.get('/api/config', { profile: id }),
    d.dashboard.get('/api/cron/jobs', { profile: id }),
    gateway(d, id, 'GET', '/api/sessions?limit=200').catch(() => null),
    d.dashboard.get('/api/learning/graph', { profile: id }).catch(() => null),
    d.dashboard.get('/api/skills', { profile: id }).catch(() => null),
    d.dashboard.get('/api/mcp/servers', { profile: id }).catch(() => null),
  ]);
  const own = models.get(id) ?? { provider: '', model: '' };
  const def = models.get(DEFAULT_BOT_ID) ?? { provider: '', model: '' };
  // A profile with no model of its own uses the default's.
  const effective = own.model === '' ? def : own;
  const agent = obj(obj(config).agent);
  const disabled = new Set(arr(agent.disabled_toolsets).filter((t): t is string => typeof t === 'string'));
  const enabledByGateway = new Map(arr(obj(toolsets).data).map((t) => [str(obj(t).name) ?? '', bool(obj(t).enabled)]));
  const profiles = obj(await d.dashboard.get('/api/profiles'));
  const description = str(obj(arr(profiles.profiles).find((p) => str(obj(p).name) === id)).description) ?? '';
  const threads = arr(obj(sessions).data).filter((s) => str(obj(s).source) !== 'cron' && obj(s).is_internal_child !== true).length;
  return {
    bot,
    description,
    model: { provider: effective.provider, model: effective.model, followsDefault: isDefault(id) || (effective.provider === def.provider && effective.model === def.model) },
    toolsets: BOT_TOOLSETS.map((t) => ({ name: t.name, label: t.label, enabled: !disabled.has(t.name) && (enabledByGateway.get(t.name) ?? true) })),
    messageOtherBots: agent.bot_mode_protocol !== false,
    counts: { tasks: arr(jobs).length, threads, memories: arr(obj(graph).memory).length },
    skillsOn: arr(skills).filter((s) => bool(obj(s).enabled)).length,
    mcpServers: arr(obj(mcp).servers).filter((s) => obj(s).enabled !== false).length,
  };
}

export async function updateSetup(d: ControlDeps, id: string, input: SetupUpdate): Promise<Record<string, unknown>> {
  requireBot(d, id);
  checkToolsets(input.toolsets);
  if (input.description !== undefined) {
    await d.dashboard.put(`/api/profiles/${encodeURIComponent(id)}/description`, { profile: id, body: { description: input.description } });
  }
  if (input.model !== undefined) {
    let model: BotModel;
    if (input.model === null || input.model === '') {
      const def = (await modelsOf(d)).get(DEFAULT_BOT_ID);
      if (def === undefined || def.model === '') throw new HttpProblem(409, 'no_default_model', 'Hermes has no default model to follow');
      model = def;
    } else {
      model = { provider: input.modelProvider ?? '', model: input.model };
    }
    await d.dashboard.put(`/api/profiles/${encodeURIComponent(id)}/model`, { profile: id, body: { provider: model.provider, model: model.model } });
  }
  await setToolsets(d, id, input.toolsets, input.messageOtherBots);
  return getSetup(d, id);
}

export async function getPersona(d: ControlDeps, id: string): Promise<{ content: string }> {
  requireBot(d, id);
  const res = obj(await d.dashboard.get(`/api/profiles/${encodeURIComponent(id)}/soul`, { profile: id }));
  return { content: str(res.content) ?? '' };
}

export async function putPersona(d: ControlDeps, id: string, content: string): Promise<{ content: string }> {
  requireBot(d, id);
  await d.dashboard.put(`/api/profiles/${encodeURIComponent(id)}/soul`, { profile: id, body: { content } });
  return { content };
}

/** The bot's built-in memory entries (MEMORY.md, then USER.md), with Hermes's node ids for edits. */
export async function listMemories(d: ControlDeps, id: string): Promise<Record<string, unknown>[]> {
  requireBot(d, id);
  const graph = obj(await d.dashboard.get('/api/learning/graph', { profile: id }));
  return arr(graph.memory).map((m, i) => {
    const o = obj(m);
    const source = str(o.source) === 'profile' ? 'profile' : 'memory';
    return {
      id: `memory:${source}:${String(i)}:${str(o.fingerprint) ?? ''}`,
      about: source === 'profile' ? 'user' : 'bot',
      title: str(o.title) ?? '',
      body: str(o.body) ?? '',
      updatedAt: typeof o.timestamp === 'number' ? new Date(o.timestamp * 1000).toISOString() : null,
    };
  });
}

const MEMORY_ID = /^memory:(memory|profile):\d+(:[A-Za-z0-9]*)?$/;

export async function editMemory(d: ControlDeps, id: string, memoryId: string, content: string): Promise<void> {
  requireBot(d, id);
  if (!MEMORY_ID.test(memoryId)) throw new HttpProblem(400, 'validation_failed', 'not a memory id');
  await d.dashboard.put('/api/learning/node', { profile: id, body: { id: memoryId, content, profile: id } });
}

export async function deleteMemory(d: ControlDeps, id: string, memoryId: string): Promise<void> {
  requireBot(d, id);
  if (!MEMORY_ID.test(memoryId)) throw new HttpProblem(400, 'validation_failed', 'not a memory id');
  await d.dashboard.delete('/api/learning/node', { profile: id, body: { id: memoryId, profile: id } });
}

