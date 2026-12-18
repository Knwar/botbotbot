import type { Logger } from 'pino';
import type { DashboardClient } from '../control/dashboard.ts';
import { HttpProblem } from '../http/errors.ts';
import {
  DEFAULT_APPROVALS_TIMEOUT_SEC,
  DEFAULT_BOT_ID,
  PROFILE_NAME,
  ProfileStore,
  type Profile,
  type ProfileSnapshot,
  type RemoteProfileSource,
} from './profiles.ts';

/**
 * Profiles of an existing Hermes, read over its Web Access API instead of its
 * data folder (docs/design/existing-hermes.md §1-2):
 * - the bots: `GET /api/profiles`;
 * - approvals.timeout and gateway.multiplex_profiles: `GET /api/config`;
 * - each bot's API_SERVER_KEY: `POST /api/env/reveal` (HERMES_API_KEY for the
 *   main bot when set). Keys stay in memory and never reach a log line.
 *
 * Hermes allows 5 reveals per 30 s per process: at most `revealsPerWindow`
 * are made per window, the rest on the next pass. Other profiles are served
 * at `/p/<name>` only with `gateway.multiplex_profiles: true`; without it the
 * companion offers the main bot only and says why.
 */
export interface RemoteProfilesOptions {
  dashboard: DashboardClient;
  /** HERMES_API_KEY: the main profile's key, when it is not in Hermes's .env. */
  apiKey: string | null;
  log?: Pick<Logger, 'info' | 'warn'> | undefined;
  now?: () => number;
  /** Re-read every this often (default 60 s); 0 = only on demand. */
  intervalMs?: number;
  revealsPerWindow?: number;
  revealWindowMs?: number;
}

export interface RemoteFacts {
  /** gateway.multiplex_profiles, or null before the first read. */
  multiplex: boolean | null;
  /** approvals.mode, or null when unknown. */
  approvalsMode: string | null;
  /** Profiles Hermes has that its API server does not serve here. */
  unserved: string[];
}

function obj(v: unknown): Record<string, unknown> {
  return v !== null && typeof v === 'object' && !Array.isArray(v) ? (v as Record<string, unknown>) : {};
}

export class RemoteProfiles implements RemoteProfileSource {
  readonly store: ProfileStore;
  private readonly o: RemoteProfilesOptions;
  private readonly now: () => number;
  private readonly keys = new Map<string, string>();
  private reveals: number[] = [];
  private running: Promise<ProfileSnapshot> | null = null;
  private again = false;
  private timer: NodeJS.Timeout | null = null;
  private later: NodeJS.Timeout | null = null;
  private stopped = false;
  private facts: RemoteFacts = { multiplex: null, approvalsMode: null, unserved: [] };
  /** Each bot's Hermes home as Hermes reports it (`path` in /api/profiles). */
  private homes = new Map<string, string>();

  constructor(opts: RemoteProfilesOptions) {
    this.o = opts;
    this.now = opts.now ?? Date.now;
    this.store = new ProfileStore('', { log: opts.log, now: this.now, remote: this });
  }

  get remoteFacts(): RemoteFacts {
    return { ...this.facts, unserved: [...this.facts.unserved] };
  }

  /** The bot's home folder on Hermes's machine (`~/.hermes`, `~/.hermes/profiles/<name>`), or null before Hermes said. */
  homeOf(botId: string): string | null {
    return this.homes.get(botId) ?? null;
  }

  start(): void {
    this.stopped = false;
    const every = this.o.intervalMs ?? 60_000;
    if (every > 0 && this.timer === null) {
      this.timer = setInterval(() => { this.refresh('interval'); }, every);
      this.timer.unref();
    }
  }

  stop(): void {
    this.stopped = true;
    if (this.timer !== null) clearInterval(this.timer);
    if (this.later !== null) clearTimeout(this.later);
    this.timer = null;
    this.later = null;
  }

  refresh(reason: string, staleBot?: string): void {
    if (staleBot !== undefined && !(staleBot === DEFAULT_BOT_ID && this.o.apiKey !== null)) this.keys.delete(staleBot);
    void this.load(reason).catch(() => undefined);
  }

  /** A key the companion just gave a bot it created (it knows it without asking). */
  remember(botId: string, key: string): void {
    this.keys.set(botId, key);
  }

  /** One read; concurrent callers share it, and a call during a read runs one more after it. */
  load(reason = 'load'): Promise<ProfileSnapshot> {
    if (this.running !== null) {
      this.again = true;
      return this.running;
    }
    this.running = this.loadOnce(reason).finally(() => {
      this.running = null;
      if (this.again && !this.stopped) {
        this.again = false;
        void this.load('again');
      }
    });
    return this.running;
  }

  /** One env value of a bot (a local model server's key), through the reveal budget; null when there is none or no budget left. */
  async revealEnv(botId: string, name: string): Promise<string | null> {
    if (!this.o.dashboard.configured || !this.takeReveal()) return null;
    try {
      const res = obj(await this.o.dashboard.post('/api/env/reveal', { profile: botId, body: { key: name } }));
      return typeof res.value === 'string' && res.value !== '' ? res.value : null;
    } catch {
      return null;
    }
  }

  private takeReveal(): boolean {
    const now = this.now();
    const windowMs = this.o.revealWindowMs ?? 30_000;
    this.reveals = this.reveals.filter((t) => t > now - windowMs);
    if (this.reveals.length >= (this.o.revealsPerWindow ?? 4)) return false;
    this.reveals.push(now);
    return true;
  }

  private retryLater(): void {
    if (this.later !== null || this.stopped) return;
    this.later = setTimeout(() => {
      this.later = null;
      this.refresh('reveal budget');
    }, (this.o.revealWindowMs ?? 30_000) + 500);
    this.later.unref();
  }

  private async keyOf(botId: string, errors: string[]): Promise<string | null> {
    if (botId === DEFAULT_BOT_ID && this.o.apiKey !== null) return this.o.apiKey;
    const known = this.keys.get(botId);
    if (known !== undefined) return known;
    if (!this.takeReveal()) {
      this.retryLater();
      errors.push(`${botId}: waiting to read its API key (Hermes allows a few reads every 30 s)`);
      return null;
    }
    try {
      const res = obj(await this.o.dashboard.post('/api/env/reveal', { profile: botId, body: { key: 'API_SERVER_KEY' } }));
      if (typeof res.value === 'string' && res.value.trim() !== '') {
        this.keys.set(botId, res.value.trim());
        return res.value.trim();
      }
    } catch (err) {
      if (err instanceof HttpProblem && err.status === 404) {
        errors.push(
          botId === DEFAULT_BOT_ID
            ? 'default: no API_SERVER_KEY in Hermes\'s .env (turn on the API server, or set HERMES_API_KEY)'
            : `${botId}: no API_SERVER_KEY in this profile's .env`,
        );
        return null;
      }
      // Rate limited (429), busy or unreachable: try again after the window.
      this.retryLater();
      errors.push(`${botId}: could not read its API key (${err instanceof Error ? err.message : String(err)})`);
      return null;
    }
    errors.push(`${botId}: Hermes returned no API key`);
    return null;
  }

  private async loadOnce(reason: string): Promise<ProfileSnapshot> {
    const errors: string[] = [];
    const profiles: Profile[] = [];
    let approvalsTimeoutSec = DEFAULT_APPROVALS_TIMEOUT_SEC;
    if (!this.o.dashboard.configured) {
      const key = this.o.apiKey ?? this.keys.get(DEFAULT_BOT_ID) ?? null;
      profiles.push({ botId: DEFAULT_BOT_ID, prefix: '', key, ...(key === null ? { error: 'default: sign in to Hermes so the companion can read its API key, or set HERMES_API_KEY' } : {}) });
      errors.push('not signed in to Hermes: bots other than the main one are not listed');
      return this.publish({ profiles, approvalsTimeoutSec, errors, loadedAt: this.now() }, reason);
    }
    try {
      const [list, config] = await Promise.all([this.o.dashboard.get('/api/profiles'), this.o.dashboard.get('/api/config', { profile: DEFAULT_BOT_ID })]);
      const cfg = obj(config);
      const approvals = obj(cfg.approvals);
      const t = approvals.timeout;
      if (typeof t === 'number' && Number.isInteger(t) && t > 0) approvalsTimeoutSec = t;
      const multiplex = obj(cfg.gateway).multiplex_profiles === true;
      const listed = Array.isArray(obj(list).profiles) ? (obj(list).profiles as unknown[]).map(obj) : [];
      const homes = new Map<string, string>();
      for (const p of listed) {
        if (typeof p.name === 'string' && typeof p.path === 'string' && p.path.startsWith('/')) homes.set(p.name, p.path.replace(/\/+$/, ''));
      }
      this.homes = homes;
      const names = listed
        .map((p) => p.name)
        .filter((n): n is string => typeof n === 'string')
        .sort((a, b) => (a === DEFAULT_BOT_ID ? -1 : b === DEFAULT_BOT_ID ? 1 : a.localeCompare(b)));
      if (!names.includes(DEFAULT_BOT_ID)) names.unshift(DEFAULT_BOT_ID);
      const unserved: string[] = [];
      for (const name of names) {
        if (name !== DEFAULT_BOT_ID && !PROFILE_NAME.test(name)) {
          errors.push(`${name}: ignored (profile names are letters, digits, - and _)`);
          continue;
        }
        if (name !== DEFAULT_BOT_ID && !multiplex) {
          unserved.push(name);
          continue;
        }
        const keyErrors: string[] = [];
        const key = await this.keyOf(name, keyErrors);
        errors.push(...keyErrors);
        profiles.push({ botId: name, prefix: name === DEFAULT_BOT_ID ? '' : `/p/${name}`, key, ...(key === null ? { error: keyErrors[0] ?? `${name}: no key` } : {}) });
      }
      if (unserved.length > 0) errors.push(`only the main bot is served to API clients (turn on gateway.multiplex_profiles for: ${unserved.join(', ')})`);
      this.facts = { multiplex, approvalsMode: typeof approvals.mode === 'string' ? approvals.mode : null, unserved };
      for (const botId of [...this.keys.keys()]) if (!names.includes(botId)) this.keys.delete(botId);
      return this.publish({ profiles, approvalsTimeoutSec, errors, loadedAt: this.now() }, reason);
    } catch (err) {
      // Keep the bots we knew; say why they may be stale.
      const prev = this.store.snapshot;
      const why = err instanceof Error ? err.message : String(err);
      const kept = prev.profiles.length > 0 ? prev.profiles : [{ botId: DEFAULT_BOT_ID, prefix: '', key: this.o.apiKey ?? this.keys.get(DEFAULT_BOT_ID) ?? null }];
      return this.publish({ profiles: kept, approvalsTimeoutSec: prev.approvalsTimeoutSec, errors: [`could not read the bots from Hermes: ${why}`], loadedAt: this.now() }, reason);
    }
  }

  private publish(snap: ProfileSnapshot, reason: string): ProfileSnapshot {
    this.store.replace(snap);
    this.o.log?.info({ reason, bots: snap.profiles.map((p) => p.botId), withKey: snap.profiles.filter((p) => p.key !== null).length }, 'hermes profiles read from hermes');
    if (snap.errors.length > 0) this.o.log?.warn({ errors: snap.errors }, 'hermes profiles: problems found');
    return snap;
  }
}
