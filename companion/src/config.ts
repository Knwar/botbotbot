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
   * Addresses (IPs or CIDRs) whose X-Forwarded-For Fastify trusts: the
   * Tailscale sidecar only (§4). Empty = trust no proxy.
   */
  trustProxy: string[];
  /** Largest accepted request body, in bytes. */
  bodyLimit: number;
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

function proxyList(env: Env, key: string): string[] {
  const raw = str(env, key, '');
  if (raw === '') return [];
  return raw.split(',').map((entry) => {
    const e = entry.trim();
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
  };
}
