/** Settings, all from the environment (README.md lists them). */
export interface Config {
  host: string;
  port: number;
  /** Where the relay keeps its one file, `installs.json`. */
  dataDir: string;
  /** ntfy as phones reach it: a registered endpoint must be on this origin. */
  ntfyPublicUrl: URL;
  /** ntfy as the relay reaches it (the same server, often on an inner network). */
  ntfyUrl: URL;
  /** Basic auth for posting to ntfy; null when ntfy needs none. */
  ntfyAuth: string | null;
  /** When set, /register and /unregister need `Authorization: Bearer <token>`. */
  registerToken: string | null;
  /** Largest message sent to a phone, in bytes (ntfy's own limit is 4096). */
  maxMessageBytes: number;
  maxInstalls: number;
  maxEndpointsPerInstall: number;
  /** How long one post to ntfy may take. */
  forwardTimeoutMs: number;
}

type Env = Record<string, string | undefined>;

export class ConfigError extends Error {
  override name = 'ConfigError';
}

function url(env: Env, name: string, fallback?: URL): URL {
  const raw = env[name]?.trim();
  if (!raw) {
    if (fallback) return fallback;
    throw new ConfigError(`${name} is required`);
  }
  let u: URL;
  try {
    u = new URL(raw);
  } catch {
    throw new ConfigError(`${name} is not a URL`);
  }
  if (u.protocol !== 'https:' && u.protocol !== 'http:') throw new ConfigError(`${name} must be http:// or https://`);
  return u;
}

function int(env: Env, name: string, fallback: number, min: number, max: number): number {
  const raw = env[name]?.trim();
  if (!raw) return fallback;
  const n = Number(raw);
  if (!Number.isInteger(n) || n < min || n > max) throw new ConfigError(`${name} must be a whole number from ${String(min)} to ${String(max)}`);
  return n;
}

export function loadConfig(env: Env): Config {
  const ntfyPublicUrl = url(env, 'NTFY_PUBLIC_URL');
  const user = env.NTFY_USER?.trim() ?? '';
  const password = env.NTFY_PASSWORD ?? '';
  if ((user === '') !== (password === '')) throw new ConfigError('set both NTFY_USER and NTFY_PASSWORD, or neither');
  return {
    host: env.HOST?.trim() || '0.0.0.0',
    port: int(env, 'PORT', 8088, 1, 65535),
    dataDir: env.DATA_DIR?.trim() || '/var/lib/relay',
    ntfyPublicUrl,
    ntfyUrl: url(env, 'NTFY_URL', ntfyPublicUrl),
    ntfyAuth: user === '' ? null : `Basic ${Buffer.from(`${user}:${password}`).toString('base64')}`,
    registerToken: env.REGISTER_TOKEN?.trim() || null,
    maxMessageBytes: int(env, 'MAX_MESSAGE_BYTES', 4096, 1024, 65536),
    maxInstalls: int(env, 'MAX_INSTALLS', 10000, 1, 1_000_000),
    maxEndpointsPerInstall: int(env, 'MAX_ENDPOINTS_PER_INSTALL', 16, 1, 1000),
    forwardTimeoutMs: int(env, 'FORWARD_TIMEOUT_MS', 10000, 100, 60000),
  };
}
