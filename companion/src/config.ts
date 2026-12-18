import { isIP } from 'node:net';
import { join } from 'node:path';

/**
 * The companion's configuration, read once at boot from the environment.
 * Every value has a default that matches deploy/compose.yaml, so the container
 * runs with no configuration beyond what Compose sets.
 */
export interface Config {
  /** Listen address and port (Compose: 0.0.0.0:8080 on `backend`). */
  host: string;
  port: number;
  /** Writable data directory (the `companion-db` volume). */
  dataDir: string;
  /** SQLite file; defaults to `<dataDir>/companion.db`. */
  dbPath: string;
  /** Hermes API base URL, without a trailing slash. */
  hermesUrl: string;
  /** Hermes's data directory, mounted read-only (ADR-6). */
  hermesDataDir: string;
  logLevel: LogLevel;
  /**
   * Proxies whose X-Forwarded-For Fastify trusts: the TLS front only (§4).
   * IPs, CIDRs or Compose service names (resolved at run time). Empty =
   * trust no proxy.
   */
  trustProxy: string[];
  /** Largest accepted request body, in bytes. */
  bodyLimit: number;
  /** COMPANION_ALLOW_UNTESTED_HERMES=1: run against a Hermes outside tested.json (nightly test). */
  allowUntestedHermes: boolean;
  /** Oldest app version this companion supports (/capabilities). */
  minAppVersion: string;
  /** The companion's https URL as phones reach it (pairing QR codes, doctor's TLS check); null when unset. */
  publicUrl: string | null;
  /** ntfy on the internal network (doctor, push). */
  ntfyUrl: string;
  /** ntfy as phones reach it, shown by the app's push setup (/capabilities); null when unset. */
  ntfyPublicUrl: string | null;
  /** Password of the `companion` ntfy user (§7); null when unset. */
  ntfyCompanionPassword: string | null;
  /** The model endpoint Hermes uses (doctor only); null when unset. */
  modelBaseUrl: string | null;
  /**
   * The token Hermes sends with messages it delivers on its own (messages/ingress.ts);
   * null when unset, and then the delivery port does not listen.
   */
  hermesDeliveryToken: string | null;
  /** The delivery port, on `backend` only (never published). */
  deliveryPort: number;
  /**
   * Hermes's dashboard API (same container as the gateway, `HERMES_DASHBOARD=1`), for the
   * management routes (bots, tasks, models, config); null when unset, and then they answer 503.
   */
  hermesDashboardUrl: string | null;
  /** HERMES_DASHBOARD_SESSION_TOKEN, sent as a bearer token; null when unset. */
  hermesDashboardToken: string | null;
  /**
   * The model settings Hermes gets from Compose (MODEL_BASE_URL, MODEL_NAME, MODEL_API_KEY).
   * config.yaml refers to them as `${VAR}`, and a profile expands those only from its own
   * .env, so each new bot gets them there. Only the ones that are set.
   */
  hermesEnv: Record<string, string>;
  /** The machine's name in the app (MACHINE_NAME; Compose passes the tailnet host name). */
  machineName: string;
  /** Where HERMES_DATA_DIR is mounted inside the hermes container (HERMES_HOME): `MEDIA:` paths start with it. */
  hermesContainerHome: string;
  /**
   * Where outside services reach Hermes's webhook listener (port 8644 in the hermes container),
   * as a base URL: a webhook's URL is `<this>/webhooks/<name>`. null when unset: the stack's
   * front does not forward that port, so the app says how to publish it.
   */
  webhookPublicUrl: string | null;
}

export const LOG_LEVELS = ['fatal', 'error', 'warn', 'info', 'debug', 'trace', 'silent'] as const;
export type LogLevel = (typeof LOG_LEVELS)[number];

export class ConfigError extends Error {
  override name = 'ConfigError';
}

type Env = Record<string, string | undefined>;

function str(env: Env, key: string, fallback: string): string {
  const v = env[key]?.trim();
  return v === undefined || v === '' ? fallback : v;
}

function int(env: Env, key: string, fallback: number, min: number, max: number): number {
  const raw = env[key]?.trim();
  if (raw === undefined || raw === '') return fallback;
  if (!/^\d+$/.test(raw)) throw new ConfigError(`${key} must be an integer, got "${raw}"`);
  const n = Number(raw);
  if (n < min || n > max) throw new ConfigError(`${key} must be between ${String(min)} and ${String(max)}, got ${raw}`);
  return n;
}

function httpUrl(env: Env, key: string, fallback: string): string {
  const raw = str(env, key, fallback);
  let url: URL;
  try {
    url = new URL(raw);
  } catch {
    throw new ConfigError(`${key} is not a URL: "${raw}"`);
  }
  if (url.protocol !== 'http:' && url.protocol !== 'https:') {
    throw new ConfigError(`${key} must be http(s), got "${url.protocol}"`);
  }
  if (url.username !== '' || url.password !== '') {
    throw new ConfigError(`${key} must not carry credentials`);
  }
  return raw.replace(/\/+$/, '');
}

const HOSTNAME = /^(?=.{1,253}$)[A-Za-z0-9](?:[A-Za-z0-9-]{0,61}[A-Za-z0-9])?(?:\.[A-Za-z0-9](?:[A-Za-z0-9-]{0,61}[A-Za-z0-9])?)*$/;

function publicUrl(env: Env, key: string): string | null {
  const raw = str(env, key, '');
  if (raw === '') return null;
  let url: URL;
  try {
    url = new URL(raw);
  } catch {
    throw new ConfigError(`${key} is not a URL: "${raw}"`);
  }
  if (url.protocol !== 'https:') throw new ConfigError(`${key} must be https, got "${url.protocol}"`);
  if (url.username !== '' || url.password !== '' || url.search !== '' || url.hash !== '') {
    throw new ConfigError(`${key} must be a plain https origin or path`);
  }
  return raw.replace(/\/+$/, '');
}

function optionalUrl(env: Env, key: string, protocols: string[] = ['http:', 'https:']): string | null {
  if (str(env, key, '') === '') return null;
  const url = httpUrl(env, key, '');
  if (!protocols.includes(new URL(url).protocol)) {
    throw new ConfigError(`${key} must be ${protocols.map((p) => p.replace(':', '')).join(' or ')}, got "${url}"`);
  }
  return url;
}

function secret(env: Env, key: string, minLength: number): string | null {
  const v = str(env, key, '');
  if (v === '') return null;
  if (v.length < minLength || /\s/.test(v)) throw new ConfigError(`${key} must be at least ${String(minLength)} characters with no spaces`);
  return v;
}

function semver(env: Env, key: string, fallback: string): string {
  const v = str(env, key, fallback);
  if (!/^\d+\.\d+\.\d+$/.test(v)) throw new ConfigError(`${key} must look like 1.2.3, got "${v}"`);
  return v;
}

function proxyList(env: Env, key: string): string[] {
  const raw = str(env, key, '');
  if (raw === '') return [];
  return raw.split(',').map((entry) => {
    const e = entry.trim();
    // A Compose service name (e.g. `tailscale`), resolved at run time.
    if (HOSTNAME.test(e) && isIP(e) === 0 && !/^[\d.]+$/.test(e)) return e;
    const [addr, bits, ...rest] = e.split('/');
    const family = isIP(addr ?? '');
    const bitsOk =
      bits === undefined || (/^\d+$/.test(bits) && Number(bits) <= (family === 6 ? 128 : 32));
    if (family === 0 || !bitsOk || rest.length > 0) {
      throw new ConfigError(`${key}: "${e}" is not an IP address or CIDR`);
    }
    return e;
  });
}

export function loadConfig(env: Env = process.env): Config {
  const dataDir = str(env, 'DATA_DIR', '/var/lib/companion');
  const logLevel = str(env, 'LOG_LEVEL', 'info');
  if (!(LOG_LEVELS as readonly string[]).includes(logLevel)) {
    throw new ConfigError(`LOG_LEVEL must be one of ${LOG_LEVELS.join(', ')}, got "${logLevel}"`);
  }
  return {
    host: str(env, 'HOST', '0.0.0.0'),
    port: int(env, 'PORT', 8080, 0, 65535),
    dataDir,
    dbPath: str(env, 'DB_PATH', join(dataDir, 'companion.db')),
    hermesUrl: httpUrl(env, 'HERMES_URL', 'http://hermes:8642'),
    hermesDataDir: str(env, 'HERMES_DATA_DIR', '/hermes'),
    logLevel: logLevel as LogLevel,
    trustProxy: proxyList(env, 'TRUST_PROXY'),
    bodyLimit: int(env, 'BODY_LIMIT', 1024 * 1024, 1024, 64 * 1024 * 1024),
    allowUntestedHermes: str(env, 'COMPANION_ALLOW_UNTESTED_HERMES', '0') === '1',
    minAppVersion: semver(env, 'MIN_APP_VERSION', '0.0.1'),
    // Stricter than optionalUrl: no credentials, query or fragment (it goes in QR codes).
    publicUrl: publicUrl(env, 'PUBLIC_URL'),
    ntfyUrl: httpUrl(env, 'NTFY_URL', 'http://ntfy:80'),
    ntfyPublicUrl: optionalUrl(env, 'NTFY_PUBLIC_URL'),
    ntfyCompanionPassword: str(env, 'NTFY_COMPANION_PASSWORD', '') || null,
    modelBaseUrl: optionalUrl(env, 'MODEL_BASE_URL'),
    hermesDeliveryToken: secret(env, 'HERMES_DELIVERY_TOKEN', 32),
    deliveryPort: int(env, 'DELIVERY_PORT', 8090, 0, 65535),
    hermesDashboardUrl: optionalUrl(env, 'HERMES_DASHBOARD_URL'),
    hermesDashboardToken: secret(env, 'HERMES_DASHBOARD_TOKEN', 32),
    hermesEnv: Object.fromEntries(
      ['MODEL_BASE_URL', 'MODEL_NAME', 'MODEL_API_KEY'].map((k) => [k, str(env, k, '')] as const).filter(([, v]) => v !== ''),
    ),
    machineName: str(env, 'MACHINE_NAME', 'hermes').slice(0, 64),
    hermesContainerHome: str(env, 'HERMES_CONTAINER_HOME', '/opt/data'),
    webhookPublicUrl: optionalUrl(env, 'WEBHOOK_PUBLIC_URL'),
  };
}
