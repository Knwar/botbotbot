import { readdirSync, readFileSync } from 'node:fs';
import { join } from 'node:path';
import type { Logger } from 'pino';
import { parse as parseYaml } from 'yaml';

/**
 * Per-profile Hermes keys and approvals.timeout, read from Hermes's data
 * directory mounted read-only at /hermes (spec §5, ADR-6):
 * - `/hermes/.env` API_SERVER_KEY → bot `default`, prefix "" (the root);
 * - `/hermes/profiles/<name>/.env` API_SERVER_KEY → bot `<name>`, prefix `/p/<name>`;
 * - `/hermes/config.yaml` approvals.timeout (seconds; 300 when absent).
 * Re-read on SIGHUP and when Hermes answers 401 (see `onUnauthorized`).
 * Keys never reach a log line or an error message.
 */
export interface Profile {
  /** Bot id: `default` for the root profile, else the profile directory name. */
  botId: string;
  /** Path prefix on Hermes: "" or `/p/<name>`. */
  prefix: string;
  /** API_SERVER_KEY, or null when it could not be read. */
  key: string | null;
  /** Why the key is null (no secret in it). */
  error?: string;
}

export interface ProfileSnapshot {
  profiles: Profile[];
  approvalsTimeoutSec: number;
  /** Problems found while loading (missing or unreadable files), for /health and doctor. */
  errors: string[];
  loadedAt: number;
}

export const DEFAULT_BOT_ID = 'default';
export const DEFAULT_APPROVALS_TIMEOUT_SEC = 300;
/** Profile directory names we accept: they become URL path segments. */
export const PROFILE_NAME = /^[A-Za-z0-9][A-Za-z0-9_-]{0,63}$/;

/** A minimal dotenv parser: KEY=value, `export`, quotes, # comments. */
export function parseDotenv(text: string): Record<string, string> {
  const out: Record<string, string> = {};
  for (const raw of text.split(/\r?\n/)) {
    const line = raw.trim();
    if (line === '' || line.startsWith('#')) continue;
    const m = /^(?:export\s+)?([A-Za-z_][A-Za-z0-9_]*)\s*=\s*(.*)$/.exec(line);
    if (m === null) continue;
    const [, key = '', rest = ''] = m;
    let value: string;
    const q = rest[0];
    if ((q === '"' || q === "'") && rest.indexOf(q, 1) > 0) {
      value = rest.slice(1, rest.indexOf(q, 1));
    } else {
      value = rest.replace(/\s+#.*$/, '').trim();
    }
    out[key] = value;
  }
  return out;
}

function errorText(err: unknown): string {
  const code = (err as { code?: unknown }).code;
  if (code === 'ENOENT') return 'missing';
  if (code === 'EACCES' || code === 'EPERM') return 'not readable (check the companion runs as Hermes\'s UID, 10000)';
  return typeof code === 'string' ? code : 'unreadable';
}

function readKey(envFile: string): { key: string | null; error?: string } {
  let text: string;
  try {
    text = readFileSync(envFile, 'utf8');
  } catch (err) {
    return { key: null, error: `${envFile}: ${errorText(err)}` };
  }
  const key = parseDotenv(text).API_SERVER_KEY;
  if (key === undefined || key === '') return { key: null, error: `${envFile}: no API_SERVER_KEY` };
  return { key };
}

function readApprovalsTimeout(configFile: string, errors: string[]): number {
  let text: string;
  try {
    text = readFileSync(configFile, 'utf8');
  } catch (err) {
    if ((err as { code?: unknown }).code !== 'ENOENT') errors.push(`${configFile}: ${errorText(err)}`);
    return DEFAULT_APPROVALS_TIMEOUT_SEC;
  }
  try {
    const doc = parseYaml(text) as { approvals?: { timeout?: unknown } } | null;
    const t = doc?.approvals?.timeout;
    const n = typeof t === 'string' && /^\d+$/.test(t.trim()) ? Number(t) : t;
    if (typeof n === 'number' && Number.isInteger(n) && n > 0) return n;
    if (t !== undefined) errors.push(`${configFile}: approvals.timeout is not a positive integer; using ${String(DEFAULT_APPROVALS_TIMEOUT_SEC)} s`);
  } catch {
    errors.push(`${configFile}: not valid YAML; using approvals.timeout ${String(DEFAULT_APPROVALS_TIMEOUT_SEC)} s`);
  }
  return DEFAULT_APPROVALS_TIMEOUT_SEC;
}

/** Reads the whole snapshot from `dir` (synchronously: small files, at boot and on reload). */
export function readProfiles(dir: string, now: number = Date.now()): ProfileSnapshot {
  const errors: string[] = [];
  const profiles: Profile[] = [];

  const root = readKey(join(dir, '.env'));
  profiles.push({ botId: DEFAULT_BOT_ID, prefix: '', ...root });

  const profilesDir = join(dir, 'profiles');
  let names: string[] = [];
  try {
    names = readdirSync(profilesDir, { withFileTypes: true })
      .filter((e) => e.isDirectory())
      .map((e) => e.name)
      .sort();
  } catch (err) {
    if ((err as { code?: unknown }).code !== 'ENOENT') errors.push(`${profilesDir}: ${errorText(err)}`);
  }
  for (const name of names) {
    if (!PROFILE_NAME.test(name) || name === DEFAULT_BOT_ID) {
      errors.push(`${join(profilesDir, name)}: ignored (profile names are letters, digits, - and _, and not "default")`);
      continue;
    }
    profiles.push({ botId: name, prefix: `/p/${name}`, ...readKey(join(profilesDir, name, '.env')) });
  }
  for (const p of profiles) if (p.error !== undefined) errors.push(p.error);

  return { profiles, approvalsTimeoutSec: readApprovalsTimeout(join(dir, 'config.yaml'), errors), errors, loadedAt: now };
}

/**
 * Where profiles come from when there is no data folder to read (an existing
 * Hermes, remote mode): the source reads them over Hermes's API in the
 * background and hands each snapshot to `ProfileStore.replace`.
 */
export interface RemoteProfileSource {
  /** Re-read soon. `staleBot`: Hermes refused that bot's key, read it again. */
  refresh(reason: string, staleBot?: string): void;
}

export interface ProfileStoreOptions {
  log?: Pick<Logger, 'info' | 'warn'> | undefined;
  /** A 401 triggers at most one reload per this interval (default 5 s). */
  minReloadIntervalMs?: number | undefined;
  now?: () => number;
  /** Remote mode: no files are read; this source fills the store. */
  remote?: RemoteProfileSource | undefined;
}

export class ProfileStore {
  readonly dir: string;
  private snap: ProfileSnapshot;
  private readonly log: Pick<Logger, 'info' | 'warn'> | undefined;
  private readonly minReloadIntervalMs: number;
  private readonly now: () => number;
  private readonly remote: RemoteProfileSource | undefined;
  private lastUnauthorized = 0;

  constructor(dir: string, opts: ProfileStoreOptions = {}) {
    this.dir = dir;
    this.log = opts.log;
    this.minReloadIntervalMs = opts.minReloadIntervalMs ?? 5000;
    this.now = opts.now ?? Date.now;
    this.remote = opts.remote;
    this.snap =
      this.remote === undefined
        ? this.read('boot')
        : { profiles: [], approvalsTimeoutSec: DEFAULT_APPROVALS_TIMEOUT_SEC, errors: ['not read from Hermes yet'], loadedAt: this.now() };
  }

  /** Remote mode: a snapshot read over the API replaces the old one whole. */
  replace(snap: ProfileSnapshot): void {
    this.snap = snap;
  }

  private read(reason: string): ProfileSnapshot {
    const snap = readProfiles(this.dir, this.now());
    this.log?.info(
      { reason, bots: snap.profiles.map((p) => p.botId), withKey: snap.profiles.filter((p) => p.key !== null).length, approvalsTimeoutSec: snap.approvalsTimeoutSec },
      'hermes profiles loaded',
    );
    if (snap.errors.length > 0) this.log?.warn({ errors: snap.errors }, 'hermes profiles: problems found');
    return snap;
  }

  /** Re-reads every file (SIGHUP). The new snapshot replaces the old one whole. Remote: asks the source to re-read soon. */
  reload(reason = 'reload'): ProfileSnapshot {
    if (this.remote !== undefined) {
      this.remote.refresh(reason);
      return this.snap;
    }
    this.snap = this.read(reason);
    return this.snap;
  }

  /**
   * Hermes answered 401 for `botId`: the key may have been rotated. Reloads
   * unless a reload happened within the last `minReloadIntervalMs`. Returns
   * whether the bot's key changed, so the caller can retry once.
   */
  onUnauthorized(botId: string): boolean {
    if (this.remote !== undefined) {
      // The key is read again in the background; the caller's next try uses it.
      if (this.now() - this.lastUnauthorized >= this.minReloadIntervalMs) {
        this.lastUnauthorized = this.now();
        this.remote.refresh(`401 from hermes for ${botId}`, botId);
      }
      return false;
    }
    if (this.now() - this.snap.loadedAt < this.minReloadIntervalMs) return false;
    const before = this.keyFor(botId);
    this.reload(`401 from hermes for ${botId}`);
    const after = this.keyFor(botId);
    return after !== null && after !== before;
  }

  get snapshot(): ProfileSnapshot {
    return this.snap;
  }

  get profiles(): readonly Profile[] {
    return this.snap.profiles;
  }

  get approvalsTimeoutSec(): number {
    return this.snap.approvalsTimeoutSec;
  }

  profile(botId: string): Profile | undefined {
    return this.snap.profiles.find((p) => p.botId === botId);
  }

  keyFor(botId: string): string | null {
    return this.profile(botId)?.key ?? null;
  }
}
