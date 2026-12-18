import { parse } from 'yaml';
import { HttpProblem } from '../http/errors.ts';
import { DEFAULT_BOT_ID } from '../hermes/profiles.ts';
import { botsFor } from './capabilities.ts';
import { expandEnv, requireBot, type ControlDeps } from './deps.ts';
import { arr, bool, obj, str, type Obj } from './json.ts';

/**
 * The models a bot falls back to, in order, when its own fails
 * (`fallback_providers` in config.yaml), and how OpenRouter picks the
 * provider behind a model (`provider_routing`: sort, only, ignore, order,
 * require_parameters, data_collection). Both are plain config keys, written
 * with structured `PUT /api/config` (never raw YAML).
 *
 * Hermes re-reads the fallback list for each new turn; provider routing is
 * read when the gateway starts, so it takes a restart.
 */

const SORTS = new Set(['price', 'throughput', 'latency']);
const SLUG = /^[A-Za-z0-9][A-Za-z0-9._/:@-]{0,127}$/;
/**
 * Fields of a fallback entry the companion keeps as they are (an endpoint and its key), but never
 * sends to the phone. They are read from the raw file, so a `${VAR}` stays a reference.
 */
const KEPT = ['base_url', 'key_env', 'api_key_env', 'api_key', 'api_mode', 'reasoning_echo', 'reasoning_effort'] as const;

function fallbacksOf(cfg: Obj): Obj[] {
  const raw = cfg.fallback_providers;
  const list = Array.isArray(raw) ? raw : raw !== null && typeof raw === 'object' ? [raw] : [];
  return list.map(obj).filter((f) => str(f.provider) !== null && str(f.model) !== null);
}

const list = (x: unknown): string[] => arr(x).filter((t): t is string => typeof t === 'string' && t.trim() !== '');

function routingJson(cfg: Obj): Record<string, unknown> {
  const pr = obj(cfg.provider_routing);
  const sort = str(pr.sort);
  const dc = str(pr.data_collection);
  return {
    sort: sort !== null && SORTS.has(sort) ? sort : '',
    only: list(pr.only),
    ignore: list(pr.ignore),
    order: list(pr.order),
    requireParameters: bool(pr.require_parameters),
    denyDataCollection: dc === 'deny',
  };
}

/** `GET /models/routing`: a bot's fallback models and OpenRouter routing (the default bot when none is named). */
export async function getRouting(d: ControlDeps, bot: string | undefined): Promise<Record<string, unknown>> {
  const b = bot ?? DEFAULT_BOT_ID;
  requireBot(d, b);
  const cfg = obj(await d.dashboard.get('/api/config', { profile: b }));
  return {
    bot: b,
    fallbacks: fallbacksOf(cfg).map((f) => ({
      provider: str(f.provider) ?? '',
      model: expandEnv(d, str(f.model) ?? ''),
      custom: str(f.base_url) !== null && str(f.base_url) !== '',
    })),
    routing: routingJson(cfg),
  };
}

/** The fallback entries as config.yaml spells them (`GET /api/config` expands `${VAR}`s into values). */
async function rawFallbacks(d: ControlDeps, bot: string): Promise<Obj[]> {
  const raw = str(obj(await d.dashboard.get('/api/config/raw', { profile: bot })).yaml) ?? '';
  let doc: unknown;
  try {
    doc = parse(raw);
  } catch {
    throw new HttpProblem(409, 'config_unreadable', 'config.yaml does not parse; fix it in the config editor first');
  }
  return fallbacksOf(obj(doc));
}

export interface FallbackInput {
  fallbacks: { provider: string; model: string }[];
  bots?: string[];
}

/** `PUT /models/fallbacks`: the fallback list, in order, for some bots or all. An entry kept from before keeps its endpoint settings. */
export async function setFallbacks(d: ControlDeps, input: FallbackInput): Promise<Record<string, unknown>> {
  const seen = new Set<string>();
  for (const f of input.fallbacks) {
    if (!SLUG.test(f.provider.trim()) || f.model.trim() === '' || f.model.length > 200) throw new HttpProblem(400, 'validation_failed', 'each fallback needs a provider and a model');
    const id = `${f.provider.trim()}\u0000${f.model.trim()}`;
    if (seen.has(id)) throw new HttpProblem(400, 'validation_failed', `${f.model} is listed twice`);
    seen.add(id);
  }
  const bots = botsFor(d, input.bots);
  for (const b of bots) {
    const before = await rawFallbacks(d, b);
    const next = input.fallbacks.map((f) => {
      const provider = f.provider.trim();
      const model = f.model.trim();
      const old = before.find((o) => str(o.provider) === provider && (str(o.model) === model || expandEnv(d, str(o.model) ?? '') === model));
      const entry: Obj = { provider, model: old === undefined ? model : (str(old.model) ?? model) };
      if (old !== undefined) for (const k of KEPT) if (old[k] !== undefined) entry[k] = old[k];
      return entry;
    });
    // A list replaces the old one whole (the config merge only merges maps); the legacy single entry goes.
    await d.dashboard.put('/api/config', { profile: b, body: { config: { fallback_providers: next }, unset: [['fallback_model']] } });
  }
  return { restartRequired: false };
}

export interface RoutingInput {
  sort?: 'price' | 'throughput' | 'latency' | '';
  only?: string[];
  ignore?: string[];
  order?: string[];
  requireParameters?: boolean;
  denyDataCollection?: boolean;
  bots?: string[];
}

function slugs(xs: string[] | undefined, what: string): string[] | undefined {
  if (xs === undefined) return undefined;
  const out = [...new Set(xs.map((x) => x.trim()).filter((x) => x !== ''))];
  for (const x of out) if (!SLUG.test(x)) throw new HttpProblem(400, 'validation_failed', `not a provider name in ${what}: ${x.slice(0, 40)}`);
  return out;
}

/** `PUT /models/routing`: OpenRouter's provider routing, for some bots or all. Empty lists and no sort take a setting out. */
export async function setRouting(d: ControlDeps, input: RoutingInput): Promise<Record<string, unknown>> {
  const only = slugs(input.only, 'only');
  const ignore = slugs(input.ignore, 'ignore');
  const order = slugs(input.order, 'order');
  const set: Obj = {};
  const unset: string[][] = [];
  const put = (key: string, value: unknown, empty: boolean): void => {
    if (empty) unset.push(['provider_routing', key]);
    else set[key] = value;
  };
  if (input.sort !== undefined) put('sort', input.sort, input.sort === '');
  if (only !== undefined) put('only', only, only.length === 0);
  if (ignore !== undefined) put('ignore', ignore, ignore.length === 0);
  if (order !== undefined) put('order', order, order.length === 0);
  if (input.requireParameters !== undefined) put('require_parameters', true, !input.requireParameters);
  if (input.denyDataCollection !== undefined) put('data_collection', 'deny', !input.denyDataCollection);
  for (const b of botsFor(d, input.bots)) {
    await d.dashboard.put('/api/config', { profile: b, body: { config: Object.keys(set).length === 0 ? {} : { provider_routing: set }, unset } });
  }
  return { restartRequired: true };
}
