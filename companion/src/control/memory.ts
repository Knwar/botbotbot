import { HttpProblem } from '../http/errors.ts';
import { hermesDetail } from './dashboard.ts';
import { requireBot, type ControlDeps } from './deps.ts';
import { arr, bool, num, obj, str, type Obj } from './json.ts';

/**
 * A bot's memory provider (Honcho, Mem0, Supermemory, Holographic, ...):
 * Hermes's memory settings, per profile (`/api/memory*?profile=<bot>`).
 * Providers come from plugins; each says whether it is ready, what it needs
 * installed, and its settings. A secret setting is write-only: it comes back
 * as set or not. Saving a provider's settings also makes it the one in use
 * (Hermes does both in one call); the built-in memory is provider `''`.
 */

const PROVIDER = /^[A-Za-z0-9][A-Za-z0-9_-]{0,63}$/;
const FIELD_KEY = /^[A-Za-z0-9_.-]{1,100}$/;
const KINDS = new Set(['text', 'secret', 'boolean', 'integer', 'number', 'select']);
const STATUSES = new Set(['ready', 'needs_config', 'unavailable', 'missing']);
const redact = (s: string | null): string | null => (s === null ? null : (hermesDetail(s) ?? null));

function checkProvider(name: string): void {
  if (!PROVIDER.test(name)) throw new HttpProblem(404, 'memory_provider_not_found', 'no memory provider with this name');
}

function setupSteps(setup: Obj): boolean {
  return arr(setup.pip_dependencies).length > 0 || arr(setup.external_dependencies).length > 0 || bool(setup.python_dependencies_declared);
}

/** `GET /bots/{id}/memory-providers`: the one in use, and every provider Hermes found. */
export async function listMemoryProviders(d: ControlDeps, bot: string): Promise<Record<string, unknown>> {
  requireBot(d, bot);
  const res = obj(await d.dashboard.get('/api/memory', { profile: bot, timeoutMs: 30_000 }));
  return {
    active: str(res.active) ?? '',
    providers: arr(res.providers)
      .map(obj)
      .filter((p) => str(p.name) !== null)
      .map((p) => {
        const setup = obj(p.setup);
        const status = str(p.status) ?? '';
        return {
          name: str(p.name) ?? '',
          description: str(p.description) ?? '',
          status: STATUSES.has(status) ? status : 'unavailable',
          configured: bool(p.configured),
          dependenciesInstalled: setup.dependencies_installed === undefined ? true : bool(setup.dependencies_installed),
          hasSetupSteps: setupSteps(setup),
          requiredEnv: arr(setup.required_env).map((e) => (typeof e === 'string' ? e : str(obj(e).name))).filter((e): e is string => e !== null),
        };
      }),
  };
}

const scalar = (x: unknown): string => (typeof x === 'string' ? x : typeof x === 'number' || typeof x === 'boolean' ? String(x) : '');

function fieldJson(f: Obj): Record<string, unknown> | null {
  const key = str(f.key);
  if (key === null) return null;
  const rawKind = str(f.kind) ?? 'text';
  const kind = KINDS.has(rawKind) ? rawKind : rawKind === 'bool' ? 'boolean' : 'text';
  const secret = kind === 'secret';
  const raw = f.value;
  const value = secret ? null : scalar(raw);
  const when = obj(f.when);
  return {
    key,
    label: str(f.label) ?? key,
    kind,
    description: str(f.description) ?? '',
    placeholder: str(f.placeholder) ?? '',
    required: bool(f.required),
    set: bool(f.is_set),
    value,
    url: str(f.url) || null,
    options: arr(f.options).map(obj).map((o) => ({ value: scalar(o.value), label: str(o.label) ?? scalar(o.value) })),
    // Shown only while these other settings have these values.
    showWhen: Object.entries(when).map(([k, v]) => ({ key: k, value: typeof v === 'string' ? v : JSON.stringify(v) })),
    minimum: num(f.minimum),
    maximum: num(f.maximum),
  };
}

/** `GET /bots/{id}/memory-providers/{name}`: a provider's settings, secrets as set or not. */
export async function getMemoryProvider(d: ControlDeps, bot: string, name: string): Promise<Record<string, unknown>> {
  requireBot(d, bot);
  checkProvider(name);
  const res = obj(await d.dashboard.get(`/api/memory/providers/${name}/config`, { profile: bot, timeoutMs: 30_000 }));
  return {
    name,
    label: str(res.label) ?? name,
    fields: arr(res.fields).map((f) => fieldJson(obj(f))).filter((f) => f !== null),
  };
}

function cleanValues(values: Record<string, string>): Record<string, string> {
  const out: Record<string, string> = {};
  for (const [k, v] of Object.entries(values)) {
    if (!FIELD_KEY.test(k)) throw new HttpProblem(400, 'validation_failed', `not a setting: ${k.slice(0, 40)}`);
    if (v.length > 8000) throw new HttpProblem(400, 'validation_failed', `${k} is too long`);
    out[k] = v;
  }
  return out;
}

/**
 * `PUT /bots/{id}/memory-providers/{name}`: saves its settings and makes it
 * the bot's memory. An empty secret keeps the saved one. Hermes refuses a
 * provider that is not ready (`hermes_rejected`, with its reason).
 */
export async function saveMemoryProvider(d: ControlDeps, bot: string, name: string, values: Record<string, string>): Promise<Record<string, unknown>> {
  requireBot(d, bot);
  checkProvider(name);
  const res = obj(await d.dashboard.put(`/api/memory/providers/${name}/config`, { profile: bot, body: { values: cleanValues(values) }, timeoutMs: 30_000 }));
  return { active: str(res.active) ?? name, restartRequired: true };
}

/** `POST /bots/{id}/memory-providers/{name}/setup`: installs what the provider needs (its Python packages, tools). Can take minutes. */
export async function setupMemoryProvider(d: ControlDeps, bot: string, name: string, values: Record<string, string>): Promise<Record<string, unknown>> {
  requireBot(d, bot);
  checkProvider(name);
  const res = obj(await d.dashboard.post(`/api/memory/providers/${name}/setup`, { profile: bot, body: { values: cleanValues(values) }, timeoutMs: 600_000 }));
  const status = str(obj(res.status).status) ?? '';
  return {
    ok: bool(res.ok),
    status: STATUSES.has(status) ? status : null,
    steps: arr(res.results)
      .map(obj)
      .map((r) => {
        const st = str(r.status) ?? '';
        const failed = st === 'failed';
        return {
          name: str(r.name) ?? '',
          kind: str(r.kind) ?? '',
          status: st,
          // Hermes's error output, short and without anything token-like, only for a failed step.
          detail: failed ? redact((str(r.stderr) ?? '').slice(-400)) : null,
        };
      }),
  };
}

/** `PUT /bots/{id}/memory-provider`: which provider the bot uses; `''` is Hermes's built-in memory. */
export async function setActiveMemoryProvider(d: ControlDeps, bot: string, provider: string): Promise<Record<string, unknown>> {
  requireBot(d, bot);
  if (provider !== '') checkProvider(provider);
  const res = obj(await d.dashboard.put('/api/memory/provider', { profile: bot, body: { provider } }));
  return { active: str(res.active) ?? provider, restartRequired: true };
}
