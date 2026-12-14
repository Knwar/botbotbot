// Model setup for the eval profile, read from evals/.env (see .env.example).
//
// The harness never talks to a model itself: Hermes does, choosing the model per request from the
// `model` alias via platforms.api_server.extra.model_routes. These values fill in the eval profile's
// config (deploy/hermes/profiles/eval/config.yaml, rendered by `node run.ts --write-profile`), name
// the real model in the results, and let `--list-models` ask the server what it serves.
import { chmodSync, mkdirSync, readFileSync, writeFileSync } from 'node:fs';
import { join } from 'node:path';
import { isMap, isScalar, parseDocument, visit } from 'yaml';
import type { Provider } from './runner.ts';

/** One OpenAI-compatible endpoint. */
export interface ModelTarget {
  /** e.g. http://studio.example.ts.net:8000/v1 (ends at /v1, like the OpenAI SDK's base_url). */
  baseUrl: string;
  /** The model id as the server lists it under GET {baseUrl}/models. */
  model: string;
  /** Empty when the server needs no key. */
  apiKey: string;
}

export interface ModelConfig {
  local: ModelTarget | null;
  /** Off unless EVAL_FALLBACK_BASE_URL and EVAL_FALLBACK_MODEL are both set. */
  fallback: ModelTarget | null;
}

export const ALIASES = { local: 'eval-local', fallback: 'eval-fallback' } as const;

const val = (env: NodeJS.ProcessEnv, k: string): string => (env[k] ?? '').trim();

function target(env: NodeJS.ProcessEnv, prefix: 'EVAL_LOCAL' | 'EVAL_FALLBACK'): ModelTarget | null {
  const baseUrl = val(env, `${prefix}_BASE_URL`).replace(/\/+$/, '');
  const model = val(env, `${prefix}_MODEL`);
  if (!baseUrl || !model) return null;
  return { baseUrl, model, apiKey: val(env, `${prefix}_API_KEY`) };
}

export function readModelConfig(env: NodeJS.ProcessEnv): ModelConfig {
  return { local: target(env, 'EVAL_LOCAL'), fallback: target(env, 'EVAL_FALLBACK') };
}

/**
 * Providers to run when none are given on the command line: always the local model, plus the
 * fallback when it is configured. `notConfigured` names the ones left out, for the results table.
 */
export function defaultProviders(cfg: ModelConfig): { providers: Provider[]; notConfigured: string[] } {
  const providers: Provider[] = [{ name: 'local', model: ALIASES.local }];
  if (cfg.fallback) providers.push({ name: 'fallback', model: ALIASES.fallback });
  return { providers, notConfigured: cfg.fallback ? [] : ['fallback'] };
}

/** The real model id behind a provider name, when the config knows it. */
export function modelIdFor(cfg: ModelConfig, providerName: string): string | null {
  if (providerName === 'local') return cfg.local?.model ?? null;
  if (providerName === 'fallback') return cfg.fallback?.model ?? null;
  return null;
}

/** GET {baseUrl}/models and return the model ids, sorted. */
export async function listModels(t: Pick<ModelTarget, 'baseUrl' | 'apiKey'>, fetchFn: typeof fetch = fetch): Promise<string[]> {
  const res = await fetchFn(`${t.baseUrl}/models`, {
    headers: t.apiKey ? { authorization: `Bearer ${t.apiKey}` } : {},
    signal: AbortSignal.timeout(15_000),
  });
  if (!res.ok) throw new Error(`GET ${t.baseUrl}/models: HTTP ${String(res.status)}`);
  const body = (await res.json()) as { data?: { id?: unknown }[] };
  if (!Array.isArray(body.data)) throw new Error(`GET ${t.baseUrl}/models: no "data" list in the reply`);
  return body.data.map((m) => m.id).filter((id): id is string => typeof id === 'string').sort();
}

const PLACEHOLDER = /^\$\{([A-Z0-9_]+)\}$/;

/**
 * Render the eval profile template: every scalar that is exactly `${VAR}` takes VAR from env.
 * The fallback route is dropped when the fallback is not configured, and empty api_key entries
 * are dropped. Throws when the local model is not configured or a placeholder has no value.
 */
export function renderProfile(template: string, env: NodeJS.ProcessEnv): string {
  const cfg = readModelConfig(env);
  if (!cfg.local) throw new Error('EVAL_LOCAL_BASE_URL and EVAL_LOCAL_MODEL must be set (see evals/.env.example)');
  const doc = parseDocument(template);

  const routes = doc.getIn(['platforms', 'api_server', 'extra', 'model_routes']);
  if (!cfg.fallback && isMap(routes)) routes.delete(ALIASES.fallback);

  const missing = new Set<string>();
  visit(doc, {
    Pair(_, pair) {
      if (!isScalar(pair.value) || typeof pair.value.value !== 'string') return undefined;
      const m = PLACEHOLDER.exec(pair.value.value);
      if (!m) return undefined;
      const name = m[1] as string;
      // Base URLs without a trailing slash, the same as readModelConfig.
      const v = name.endsWith('_BASE_URL') ? val(env, name).replace(/\/+$/, '') : val(env, name);
      if (v) {
        pair.value.value = v;
        return undefined;
      }
      if (isScalar(pair.key) && pair.key.value === 'api_key') return visit.REMOVE;
      missing.add(name);
      return undefined;
    },
  });
  if (missing.size) throw new Error(`no value for ${[...missing].join(', ')} (see evals/.env.example)`);
  return doc.toString();
}

/** Write the rendered profile as <dir>/config.yaml, readable only by its owner (it may hold keys). */
export function writeProfile(templatePath: string, dir: string, env: NodeJS.ProcessEnv): string {
  const out = renderProfile(readFileSync(templatePath, 'utf8'), env);
  mkdirSync(dir, { recursive: true });
  const path = join(dir, 'config.yaml');
  writeFileSync(path, out, { mode: 0o600 });
  chmodSync(path, 0o600);
  return path;
}
