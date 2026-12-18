import { HttpProblem } from '../http/errors.ts';
import { DEFAULT_BOT_ID } from '../hermes/profiles.ts';
import { expandEnv, type ControlDeps } from './deps.ts';
import { arr, bool, num, obj, str, type Obj } from './json.ts';
import { envStatus } from './secrets.ts';

/**
 * Models and providers. Keys stay in each profile's .env on the machine: the
 * app writes one (to every bot, since a profile reads keys only from its own
 * .env) and learns only whether it is set. Sign-in uses Hermes's device-code
 * flow: the phone opens the verification page, the dashboard holds the poll.
 */
interface ProviderDef {
  id: string;
  name: string;
  kind: 'endpoint' | 'key' | 'signin';
  keyName?: string;
}

const KNOWN: ProviderDef[] = [
  { id: 'custom', name: 'Local endpoint', kind: 'endpoint' },
  { id: 'openrouter', name: 'OpenRouter', kind: 'key', keyName: 'OPENROUTER_API_KEY' },
  { id: 'anthropic', name: 'Anthropic', kind: 'key', keyName: 'ANTHROPIC_API_KEY' },
  { id: 'openai', name: 'OpenAI', kind: 'key', keyName: 'OPENAI_API_KEY' },
  { id: 'gemini', name: 'Google AI Studio', kind: 'key', keyName: 'GEMINI_API_KEY' },
  { id: 'nous', name: 'Nous Portal', kind: 'signin' },
  { id: 'openai-codex', name: 'ChatGPT', kind: 'signin' },
];
const SIGN_IN = new Set(['nous', 'openai-codex']);
const KEY_NAME = /^[A-Z][A-Z0-9_]{1,63}$/;
const NOT_SETTABLE = /^(API_SERVER_|HERMES_DASHBOARD|HERMES_HOME$)/;

export async function profileModels(d: ControlDeps): Promise<Map<string, { provider: string; model: string }>> {
  const res = obj(await d.dashboard.get('/api/profiles'));
  return new Map(
    arr(res.profiles)
      .map(obj)
      .filter((p) => str(p.name) !== null)
      .map((p) => [str(p.name) ?? '', { provider: str(p.provider) ?? '', model: expandEnv(d, str(p.model) ?? '') }]),
  );
}

export async function getModels(d: ControlDeps): Promise<Record<string, unknown>> {
  const [options, env, oauth, models, config] = await Promise.all([
    d.dashboard.get('/api/model/options', { profile: DEFAULT_BOT_ID }),
    d.dashboard.get('/api/env', { profile: DEFAULT_BOT_ID }),
    d.dashboard.get('/api/providers/oauth', { profile: DEFAULT_BOT_ID }),
    profileModels(d),
    d.dashboard.get('/api/config', { profile: DEFAULT_BOT_ID }),
  ]);
  const opts = obj(options);
  const keys = envStatus(env);
  const signIns = new Map(arr(obj(oauth).providers).map(obj).map((p) => [str(p.id) ?? '', obj(p.status)]));
  const optProviders = new Map(arr(opts.providers).map(obj).map((p) => [str(p.slug) ?? '', p]));
  const def = models.get(DEFAULT_BOT_ID) ?? { provider: '', model: '' };
  const defaultModel = str(opts.model) ?? def.model;
  const defaultProvider = str(opts.provider) ?? def.provider;
  const cron = obj(obj(config).cron);

  const rows: Obj[] = [];
  for (const p of KNOWN) {
    const o = optProviders.get(p.id);
    const modelsList = arr(o?.models).filter((m): m is string => typeof m === 'string');
    let status: string;
    if (p.kind === 'endpoint') status = o === undefined ? 'not_set_up' : bool(o.authenticated) ? 'connected' : 'unreachable';
    else if (p.kind === 'key') status = keys[p.keyName ?? '']?.isSet === true ? 'key_saved' : 'not_set_up';
    else status = signIns.get(p.id)?.logged_in === true ? 'signed_in' : 'not_signed_in';
    if (p.kind === 'endpoint' && o === undefined) continue;
    rows.push({ id: p.id, name: p.name, kind: p.kind, status, keyName: p.keyName ?? null, models: modelsList, isDefault: p.id === defaultProvider });
  }
  // Other providers Hermes already has working (a key in .env), so their models can be picked.
  for (const [slug, o] of optProviders) {
    if (KNOWN.some((k) => k.id === slug) || !bool(o.authenticated) || str(o.source) === 'canonical') continue;
    // A local model server (a `providers:` entry) is an endpoint; the app edits it under Local model servers.
    const endpoint = bool(o.is_user_defined);
    rows.push({ id: slug, name: str(o.name) ?? slug, kind: endpoint ? 'endpoint' : 'key', status: endpoint ? 'connected' : 'key_saved', keyName: null, models: arr(o.models).filter((m): m is string => typeof m === 'string'), isDefault: slug === defaultProvider });
  }

  const following: string[] = [];
  const other: Obj[] = [];
  for (const p of d.profiles.profiles) {
    const m = models.get(p.botId);
    if (p.botId === DEFAULT_BOT_ID || m === undefined || m.model === '' || (m.model === def.model && m.provider === def.provider)) following.push(p.botId);
    else other.push({ botId: p.botId, provider: m.provider, model: m.model });
  }
  const cronModel = str(cron.model) ?? '';
  return {
    default: { provider: defaultProvider, model: defaultModel, providerName: rows.find((r) => r.id === defaultProvider)?.name ?? defaultProvider, bots: following },
    scheduled: cronModel === '' ? { mode: 'default', provider: null, model: null } : { mode: 'pinned', provider: str(cron.model_provider) || null, model: cronModel },
    providers: rows,
    botsOnOtherModel: other,
  };
}

/** The default model; bots that followed it keep following. */
export async function setDefaultModel(d: ControlDeps, input: { provider: string; model: string }): Promise<Record<string, unknown>> {
  if (input.provider.trim() === '' || input.model.trim() === '') throw new HttpProblem(400, 'validation_failed', 'provider and model are required');
  const models = await profileModels(d);
  const def = models.get(DEFAULT_BOT_ID) ?? { provider: '', model: '' };
  const followers = d.profiles.profiles
    .map((p) => p.botId)
    .filter((id) => id !== DEFAULT_BOT_ID)
    .filter((id) => {
      const m = models.get(id);
      return m !== undefined && m.model !== '' && m.model === def.model && m.provider === def.provider;
    });
  for (const id of [DEFAULT_BOT_ID, ...followers]) {
    await d.dashboard.put(`/api/profiles/${encodeURIComponent(id)}/model`, { profile: id, body: { provider: input.provider, model: input.model } });
  }
  return getModels(d);
}

/** What scheduled tasks use when a task pins none: the default (cron.model "") or one pinned model, on every bot. */
export async function setScheduledModel(d: ControlDeps, input: { mode: 'default' | 'pinned'; provider?: string | null; model?: string | null }): Promise<Record<string, unknown>> {
  if (input.mode === 'pinned' && (input.model == null || input.model.trim() === '')) throw new HttpProblem(400, 'validation_failed', 'a pinned model needs model');
  const cron = input.mode === 'pinned' ? { model: input.model, model_provider: input.provider ?? '' } : { model: '', model_provider: '' };
  for (const p of d.profiles.profiles) await d.dashboard.put('/api/config', { profile: p.botId, body: { config: { cron } } });
  return getModels(d);
}

/** The machine's keys: whether each is set, never a value. */
export async function listKeys(d: ControlDeps): Promise<Record<string, unknown>[]> {
  const env = envStatus(await d.dashboard.get('/api/env', { profile: DEFAULT_BOT_ID }));
  return Object.entries(env)
    .filter(([name, e]) => !NOT_SETTABLE.test(name) && (e.isPassword || /KEY|TOKEN|SECRET/.test(name)))
    .map(([name, e]) => ({ name, isSet: e.isSet, description: e.description, provider: e.provider, url: e.url, advanced: e.advanced }))
    .sort((a, b) => Number(b.isSet) - Number(a.isSet) || a.name.localeCompare(b.name));
}

function checkKeyName(name: string): void {
  if (!KEY_NAME.test(name) || NOT_SETTABLE.test(name)) throw new HttpProblem(400, 'validation_failed', 'not a key the app may set');
}

export async function setKey(d: ControlDeps, name: string, value: string): Promise<{ name: string; isSet: boolean }> {
  checkKeyName(name);
  if (value.trim() === '' || value.length > 4096 || /[\r\n]/.test(value)) throw new HttpProblem(400, 'validation_failed', 'the key must be one line, up to 4096 characters');
  for (const p of d.profiles.profiles) await d.dashboard.put('/api/env', { profile: p.botId, body: { key: name, value: value.trim(), profile: p.botId } });
  return { name, isSet: true };
}

export async function deleteKey(d: ControlDeps, name: string): Promise<void> {
  checkKeyName(name);
  for (const p of d.profiles.profiles) {
    try {
      await d.dashboard.delete('/api/env', { profile: p.botId, body: { key: name, profile: p.botId } });
    } catch (err) {
      if (!(err instanceof HttpProblem && err.status === 404)) throw err;
    }
  }
}

export async function startSignIn(d: ControlDeps, provider: string): Promise<Record<string, unknown>> {
  if (!SIGN_IN.has(provider)) throw new HttpProblem(404, 'provider_not_found', 'this provider has no sign-in from the app');
  const res = obj(await d.dashboard.post(`/api/providers/oauth/${provider}/start`, { profile: DEFAULT_BOT_ID }));
  const sessionId = str(res.session_id);
  const url = str(res.verification_url);
  if (sessionId === null || url === null) throw new HttpProblem(502, 'hermes_error', 'Hermes did not start the sign-in');
  return { sessionId, userCode: str(res.user_code), verificationUrl: url, expiresIn: num(res.expires_in) ?? 900, pollInterval: Math.max(num(res.poll_interval) ?? 5, 2) };
}

export async function pollSignIn(d: ControlDeps, provider: string, sessionId: string): Promise<Record<string, unknown>> {
  if (!SIGN_IN.has(provider)) throw new HttpProblem(404, 'provider_not_found', 'this provider has no sign-in from the app');
  if (!/^[A-Za-z0-9_-]{4,200}$/.test(sessionId)) throw new HttpProblem(404, 'hermes_not_found', 'no such sign-in');
  const res = obj(await d.dashboard.get(`/api/providers/oauth/${provider}/poll/${sessionId}`, { profile: DEFAULT_BOT_ID }));
  const status = str(res.status) ?? 'error';
  return { status: ['pending', 'approved', 'expired', 'error', 'cancelled'].includes(status) ? status : 'error', error: str(res.error_message) };
}
