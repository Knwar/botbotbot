import { readFileSync } from 'node:fs';
import { join } from 'node:path';
import { HttpProblem } from '../http/errors.ts';
import { DEFAULT_BOT_ID, parseDotenv } from '../hermes/profiles.ts';
import type { ControlDeps } from './deps.ts';
import { setDefaultModel } from './models.ts';
import { arr, bool, obj, str, type Obj } from './json.ts';
import { SECRET_PLACEHOLDER } from './secrets.ts';

/**
 * Local model servers: OpenAI-compatible endpoints (oMLX, Ollama, LM Studio,
 * llama.cpp, vLLM, ...) kept as `providers.<id>` entries in config.yaml. A
 * profile reads only its own config and .env, so every endpoint is written to
 * every bot, and a new bot gets them too. Hermes keeps the key in the
 * profile's .env (`key_env`); the app learns only whether one is set.
 */

const PATH = '/api/providers/custom-endpoints';
const API_MODES = new Set(['', 'chat_completions', 'codex_responses', 'anthropic_messages']);
/** Ids a local server must not take: a provider Hermes already has would hide it in the pickers. */
const RESERVED = new Set(['custom', 'local', 'auto', 'openrouter', 'anthropic', 'openai', 'gemini', 'nous', 'openai-codex', 'ollama', 'lmstudio', 'vllm', 'llamacpp']);
/** Hermes probes `/models` with an 8 s timeout per candidate URL: a slower answer was a timeout, not a refusal. */
const PROBE_TIMEOUT_MS = 7_500;

interface HermesEndpoint {
  id: string;
  name: string;
  baseUrl: string;
  model: string;
  models: string[];
  apiMode: string;
  hasApiKey: boolean;
  /** `${VAR}` when the key is in .env (the only form the companion can copy). */
  keyEnv: string | null;
  isCurrent: boolean;
  source: string;
}

export interface EndpointSave {
  id?: string;
  name: string;
  baseUrl: string;
  model: string;
  models?: string[];
  /** Absent, null or the placeholder: keep the saved key. '': no key. */
  apiKey?: string | null;
  apiMode?: string;
  makeDefault?: boolean;
}

export interface EndpointTest {
  id?: string;
  baseUrl: string;
  apiKey?: string | null;
  apiMode?: string;
  model?: string;
}

function rowOf(x: unknown): HermesEndpoint | null {
  const o = obj(x);
  const id = str(o.id);
  const baseUrl = str(o.base_url);
  if (id === null || baseUrl === null) return null;
  const preview = str(o.api_key_preview) ?? '';
  const ref = /^\$\{([A-Za-z_][A-Za-z0-9_]*)\}$/.exec(preview);
  return {
    id,
    name: str(o.name) ?? id,
    baseUrl,
    model: str(o.model) ?? '',
    models: arr(o.models).filter((m): m is string => typeof m === 'string'),
    apiMode: API_MODES.has(str(o.api_mode) ?? '') ? (str(o.api_mode) ?? '') : '',
    hasApiKey: bool(o.has_api_key),
    keyEnv: ref?.[1] ?? null,
    isCurrent: bool(o.is_current),
    source: str(o.source) ?? 'providers',
  };
}

/** Each bot's endpoints, by bot id. */
async function perBot(d: ControlDeps): Promise<Map<string, HermesEndpoint[]>> {
  const bots = d.profiles.profiles.map((p) => p.botId);
  const lists = await Promise.all(bots.map(async (botId) => {
    const res = obj(await d.dashboard.get(PATH, { profile: botId }));
    return arr(res.endpoints).map(rowOf).filter((e): e is HermesEndpoint => e !== null);
  }));
  return new Map(bots.map((b, i) => [b, lists[i] ?? []]));
}

/** A host that means "this container" to Hermes: not the user's computer. */
export function isLoopbackUrl(url: string): boolean {
  let host: string;
  try {
    host = new URL(url).hostname.toLowerCase().replace(/^\[|\]$/g, '');
  } catch {
    return false;
  }
  return host === 'localhost' || host.endsWith('.localhost') || host === '0.0.0.0' || host === '::1' || host === '::' || /^127\./.test(host);
}

function json(e: HermesEndpoint, bots: string[], defaultProvider: string): Obj {
  return {
    id: e.id,
    name: e.name,
    baseUrl: e.baseUrl,
    model: e.model,
    models: e.models,
    apiMode: e.apiMode,
    hasApiKey: e.hasApiKey,
    isDefault: e.isCurrent || defaultProvider.toLowerCase().replace(/^custom:/, '') === e.id.toLowerCase(),
    // A bare `provider: custom` from deploy/.env (MODEL_BASE_URL) is not a providers entry Hermes can edit.
    editable: e.source !== 'direct-config',
    bots,
  };
}

async function defaultProvider(d: ControlDeps): Promise<string> {
  const res = obj(await d.dashboard.get('/api/profiles'));
  const def = arr(res.profiles).map(obj).find((p) => str(p.name) === DEFAULT_BOT_ID);
  return str(def?.provider) ?? '';
}

/** The machine's local model servers: the default bot's first, then any only other bots have. */
export async function listEndpoints(d: ControlDeps): Promise<Obj[]> {
  const [all, provider] = await Promise.all([perBot(d), defaultProvider(d)]);
  const order: string[] = [];
  const first = new Map<string, HermesEndpoint>();
  const bots = new Map<string, string[]>();
  for (const [botId, list] of all) {
    for (const e of list) {
      if (!first.has(e.id)) {
        first.set(e.id, e);
        order.push(e.id);
      }
      bots.set(e.id, [...(bots.get(e.id) ?? []), botId]);
    }
  }
  return order.map((id) => json(first.get(id) as HermesEndpoint, bots.get(id) ?? [], provider));
}

/**
 * One value from a bot's .env: read from the mounted folder (bundled), or
 * asked of Hermes (`/api/env/reveal`, remote; rate limited, so null when the
 * budget is spent). Never logged.
 */
async function envValue(d: ControlDeps, botId: string, name: string): Promise<string | null> {
  if (d.mode === 'remote') return (await d.remote?.revealEnv(botId, name)) ?? null;
  const file = botId === DEFAULT_BOT_ID ? join(d.hermesDataDir, '.env') : join(d.hermesDataDir, 'profiles', botId, '.env');
  try {
    const v = parseDotenv(readFileSync(file, 'utf8'))[name];
    return v === undefined || v === '' ? null : v;
  } catch {
    return null;
  }
}

/** The saved key of an endpoint, read from the .env of a bot that has it; null when there is none to copy. */
async function savedKey(d: ControlDeps, all: Map<string, HermesEndpoint[]>, id: string): Promise<string | null> {
  for (const [botId, list] of all) {
    const e = list.find((x) => x.id === id);
    if (e?.keyEnv == null) continue;
    const v = await envValue(d, botId, e.keyEnv);
    if (v !== null) return v;
  }
  return null;
}

function slug(name: string): string {
  return name.trim().replace(/[^A-Za-z0-9_-]+/g, '-').replace(/^[-_]+|[-_]+$/g, '').toLowerCase();
}

/** A new endpoint's id: from its name, never a built-in provider's or another endpoint's. */
async function newId(d: ControlDeps, name: string, all: Map<string, HermesEndpoint[]>): Promise<string> {
  const options = obj(await d.dashboard.get('/api/model/options', { profile: DEFAULT_BOT_ID }));
  const taken = new Set<string>([...all.values()].flat().map((e) => e.id.toLowerCase()));
  for (const p of arr(options.providers).map(obj)) {
    const s = str(p.slug);
    if (s !== null && !bool(p.is_user_defined)) taken.add(s.toLowerCase());
  }
  let base = slug(name);
  if (base === '') base = 'local';
  if (RESERVED.has(base) || taken.has(base)) base = `${base}-local`;
  let id = base;
  for (let n = 2; taken.has(id); n++) id = `${base}-${String(n)}`;
  return id.slice(0, 64);
}

function checkUrl(url: string): void {
  let u: URL;
  try {
    u = new URL(url);
  } catch {
    throw new HttpProblem(400, 'validation_failed', 'baseUrl must be a full http(s) URL, like http://192.168.1.20:8000/v1');
  }
  if ((u.protocol !== 'http:' && u.protocol !== 'https:') || u.hostname === '') {
    throw new HttpProblem(400, 'validation_failed', 'baseUrl must be a full http(s) URL, like http://192.168.1.20:8000/v1');
  }
}

/** Adds or changes an endpoint on every bot. */
export async function saveEndpoint(d: ControlDeps, input: EndpointSave): Promise<Obj> {
  const name = input.name.trim();
  const baseUrl = input.baseUrl.trim().replace(/\/+$/, '');
  const model = input.model.trim();
  if (name === '' || model === '') throw new HttpProblem(400, 'validation_failed', 'name and model are required');
  checkUrl(baseUrl);
  if (input.apiMode !== undefined && !API_MODES.has(input.apiMode)) throw new HttpProblem(400, 'validation_failed', 'unknown apiMode');
  const key = input.apiKey == null || input.apiKey === SECRET_PLACEHOLDER ? null : input.apiKey.trim();
  if (key !== null && (key.length > 4096 || /[\r\n]/.test(key))) throw new HttpProblem(400, 'validation_failed', 'the key must be one line, up to 4096 characters');

  const all = await perBot(d);
  const existing = input.id === undefined ? undefined : [...all.values()].flat().find((e) => e.id === input.id);
  if (input.id !== undefined && existing === undefined) throw new HttpProblem(404, 'endpoint_not_found', 'no local model server with this id');
  if (existing !== undefined && existing.source === 'direct-config') {
    throw new HttpProblem(409, 'endpoint_not_editable', 'this endpoint comes from MODEL_BASE_URL in deploy/.env; change it there');
  }
  const id = existing?.id ?? (await newId(d, name, all));
  const share = d.consents.granted('share_endpoints');
  const models = [...new Set([model, ...(input.models ?? []).map((m) => m.trim()).filter((m) => m !== '')])];
  // The default bot first: when it refuses, nothing else changed.
  const bots = [DEFAULT_BOT_ID, ...d.profiles.profiles.map((p) => p.botId).filter((b) => b !== DEFAULT_BOT_ID)];
  // Without the user's leave (an existing Hermes), the server goes to the main bot and the bots that have it already.
  const targets = bots.filter((b) => all.has(b) && (share || b === DEFAULT_BOT_ID || (all.get(b) ?? []).some((e) => e.id === id)));
  const copied = key === null && targets.some((b) => !(all.get(b) ?? []).some((e) => e.id === id)) ? await savedKey(d, all, id) : null;
  for (const botId of targets) {
    const has = (all.get(botId) ?? []).some((e) => e.id === id);
    const body: Obj = { id, name, base_url: baseUrl, model, models, discover_models: true, make_default: false };
    if (input.apiMode !== undefined) body.api_mode = input.apiMode;
    if (key !== null) body.api_key = key;
    else if (!has && copied !== null) body.api_key = copied;
    await d.dashboard.post(PATH, { profile: botId, body, timeoutMs: 30_000 });
  }
  if (input.makeDefault === true) await setDefaultModel(d, { provider: id, model });
  const saved = (await listEndpoints(d)).find((e) => e.id === id);
  if (saved === undefined) throw new HttpProblem(502, 'hermes_error', 'Hermes did not keep the endpoint');
  return saved;
}

/** Removes an endpoint from every bot; refused while a bot or scheduled tasks use it. */
export async function deleteEndpoint(d: ControlDeps, id: string): Promise<void> {
  const all = await perBot(d);
  const found = [...all.values()].flat().find((e) => e.id === id);
  if (found === undefined) throw new HttpProblem(404, 'endpoint_not_found', 'no local model server with this id');
  if (found.source === 'direct-config') throw new HttpProblem(409, 'endpoint_not_editable', 'this endpoint comes from MODEL_BASE_URL in deploy/.env; change it there');

  const names = new Set([id.toLowerCase(), found.name.toLowerCase(), found.name.toLowerCase().replace(/ /g, '-')]);
  const uses = (provider: string): boolean => names.has(provider.trim().toLowerCase().replace(/^custom:/, ''));
  const [profiles, config] = await Promise.all([d.dashboard.get('/api/profiles'), d.dashboard.get('/api/config', { profile: DEFAULT_BOT_ID })]);
  const using = arr(obj(profiles).profiles).map(obj).filter((p) => uses(str(p.provider) ?? '')).map((p) => str(p.name) ?? '');
  const cron = obj(obj(config).cron);
  if (using.length > 0 || ((str(cron.model) ?? '') !== '' && uses(str(cron.model_provider) ?? ''))) {
    const who = using.length > 0 ? `bots on its models: ${using.join(', ')}` : 'scheduled tasks are pinned to its model';
    throw new HttpProblem(409, 'endpoint_in_use', `Move them to another model first (${who})`);
  }
  for (const [botId, list] of all) {
    if (!list.some((e) => e.id === id)) continue;
    try {
      await d.dashboard.delete(`${PATH}/${encodeURIComponent(id)}`, { profile: botId });
    } catch (err) {
      if (!(err instanceof HttpProblem && err.status === 404)) throw err;
    }
  }
}

type Problem = 'loopback' | 'unreachable' | 'timeout' | 'auth' | 'not_found' | 'http_error' | 'not_openai' | 'no_models' | 'wrong_api';

/** Hermes's message as one of the app's plain-language hints. */
function problemOf(res: Obj, url: string, elapsedMs: number): Problem | null {
  if (bool(res.ok)) return null;
  const message = str(res.message) ?? '';
  if (res.reachable === false) {
    if (isLoopbackUrl(url)) return 'loopback';
    return elapsedMs >= PROBE_TIMEOUT_MS ? 'timeout' : 'unreachable';
  }
  if (/rejected the API key/i.test(message)) return 'auth';
  if (/HTTP 404\b/.test(message) && !/POST \//.test(message)) return 'not_found';
  if (/does not serve the/i.test(message)) return 'wrong_api';
  if (/advertised no models/i.test(message)) return 'no_models';
  if (/model list/i.test(message)) return 'not_openai';
  return 'http_error';
}

/** Asks Hermes (from inside its container, where the bots run) to reach the server and list its models. */
export async function testEndpoint(d: ControlDeps, input: EndpointTest): Promise<Obj> {
  const baseUrl = input.baseUrl.trim().replace(/\/+$/, '');
  checkUrl(baseUrl);
  if (input.apiMode !== undefined && !API_MODES.has(input.apiMode)) throw new HttpProblem(400, 'validation_failed', 'unknown apiMode');
  let key = input.apiKey == null || input.apiKey === SECRET_PLACEHOLDER ? null : input.apiKey.trim();
  if (key === null && input.id !== undefined) key = await savedKey(d, await perBot(d), input.id);
  const body: Obj = { name: 'test', base_url: baseUrl, model: input.model?.trim() ?? '' };
  if (key !== null && key !== '') body.api_key = key;
  if (input.apiMode !== undefined) body.api_mode = input.apiMode;
  const started = d.now();
  // Hermes tries `<url>/models` and `<url>/v1/models` (8 s each), then the chat route.
  const res = obj(await d.dashboard.post(`${PATH}/validate`, { profile: DEFAULT_BOT_ID, body, timeoutMs: 45_000 }));
  const elapsed = d.now() - started;
  const problem = problemOf(res, baseUrl, elapsed);
  const message = str(res.message);
  return {
    ok: problem === null,
    reachable: res.reachable !== false,
    problem,
    message: message === null || message === '' ? null : message.replace(/(sk-|key-|Bearer\s+)[A-Za-z0-9._-]{6,}/g, '$1…').slice(0, 500),
    models: arr(res.models).filter((m): m is string => typeof m === 'string'),
    baseUrl: str(res.resolved_base_url) ?? baseUrl,
  };
}

/** Gives a new bot the machine's endpoints, from the bot it was made from (or the default bot). */
export async function copyEndpointsTo(d: ControlDeps, botId: string, from: string = DEFAULT_BOT_ID): Promise<void> {
  const [source, target] = await Promise.all([d.dashboard.get(PATH, { profile: from }), d.dashboard.get(PATH, { profile: botId })]);
  const have = new Set(arr(obj(target).endpoints).map(rowOf).map((e) => e?.id));
  for (const e of arr(obj(source).endpoints).map(rowOf)) {
    if (e === null || have.has(e.id) || e.source === 'direct-config') continue;
    const body: Obj = { id: e.id, name: e.name, base_url: e.baseUrl, model: e.model, models: e.models, api_mode: e.apiMode, discover_models: true, make_default: false };
    const key = e.keyEnv === null ? null : await envValue(d, from, e.keyEnv);
    if (key !== null) body.api_key = key;
    await d.dashboard.post(PATH, { profile: botId, body, timeoutMs: 30_000 });
  }
}
