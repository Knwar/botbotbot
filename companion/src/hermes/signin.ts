import { createHash, randomBytes } from 'node:crypto';
import type { Logger } from 'pino';
import type { HermesAuthKind, HermesRemote } from '../config.ts';
import type { Db } from '../db/db.ts';
import { HttpProblem } from '../http/errors.ts';
import type { SecretBox } from './secretbox.ts';

/**
 * How the companion signs in to an existing Hermes's Web Access listener
 * (docs/design/existing-hermes.md §4), the way Hermes's desktop app does:
 *
 * - `token`: a deployment session token (HERMES_DASHBOARD_SESSION_TOKEN on
 *   the Hermes side), from HERMES_WEB_TOKEN or entered in the app.
 * - `password`: RFC 8252 native sign-in, run entirely here against a
 *   username/password provider: `/auth/native/authorize` → `/auth/password-login`
 *   (its JSON `next` carries the one-time code) → `/auth/native/token`.
 * - `browser`: the same native flow for OIDC / Nous, with the phone as the
 *   loopback: the app opens the sign-in page, catches the redirect on
 *   127.0.0.1 and hands the code back; the PKCE verifier never leaves here.
 *
 * Tokens are sealed (secretbox.ts) in `hermes_auth`; access tokens are renewed
 * a minute before they expire and once on a 401. Nothing here is logged with
 * its value.
 */

export interface TokenSource {
  /** The bearer to send now, or null when signed out (no I/O). */
  current(): string | null;
  /** The bearer, renewed first when it is about to expire. */
  fresh(): Promise<string | null>;
  /** Hermes refused the bearer: renew it if that is possible; true when there is a new one. */
  renew(): Promise<boolean>;
}

export interface SignInStatus {
  kind: HermesAuthKind;
  signedIn: boolean;
  /** The token came from HERMES_WEB_TOKEN (the app cannot change or remove it). */
  fromEnv: boolean;
  user: string | null;
  provider: string | null;
  expiresAt: string | null;
}

export interface AuthProvider {
  name: string;
  displayName: string;
  password: boolean;
}

interface Stored {
  accessToken: string;
  refreshToken: string | null;
}

interface Row {
  kind: HermesAuthKind;
  sealed: string;
  user_name: string | null;
  provider: string | null;
  expires_at: number | null;
  updated_at: number;
}

interface Pending {
  verifier: string;
  redirectUri: string;
  expiresAt: number;
}

/** The redirect the native flow needs; Hermes never calls it in the password flow (the code comes back in JSON). */
const UNUSED_LOOPBACK = 'http://127.0.0.1:9/hermes-companion';
const RENEW_BEFORE_MS = 60_000;
const PENDING_TTL_MS = 10 * 60_000;
const LOOPBACK_REDIRECT = /^http:\/\/(127\.0\.0\.1|\[::1\]):(\d{1,5})(\/[A-Za-z0-9._~/-]*)?$/;

export function pkcePair(): { verifier: string; challenge: string } {
  const verifier = randomBytes(32).toString('base64url');
  return { verifier, challenge: createHash('sha256').update(verifier, 'ascii').digest('base64url') };
}

function cookiesOf(res: Response): string {
  return res.headers
    .getSetCookie()
    .map((c) => c.split(';', 1)[0]?.trim() ?? '')
    .filter((c) => c.includes('='))
    .join('; ');
}

function detailOf(body: unknown): string | null {
  if (body !== null && typeof body === 'object') {
    const d = (body as { detail?: unknown; error?: unknown }).detail ?? (body as { error?: unknown }).error;
    if (typeof d === 'string') return d.slice(0, 300);
  }
  return null;
}

export interface HermesSignInOptions {
  remote: HermesRemote;
  db: Db;
  box: SecretBox;
  fetch?: typeof fetch;
  now?: () => number;
  log?: Pick<Logger, 'info' | 'warn'> | undefined;
  /** Called after every sign-in, sign-out and refused renewal (profiles re-read, socket reopened). */
  onChange?: () => void;
}

export class HermesSignIn implements TokenSource {
  private readonly o: HermesSignInOptions;
  private readonly fetchImpl: typeof fetch;
  private readonly now: () => number;
  private cached: { row: Row; stored: Stored } | null | undefined;
  private renewing: Promise<boolean> | null = null;
  private readonly pending = new Map<string, Pending>();
  private readonly listeners = new Set<() => void>();

  constructor(opts: HermesSignInOptions) {
    this.o = opts;
    this.fetchImpl = opts.fetch ?? fetch;
    this.now = opts.now ?? Date.now;
  }

  /** Also called after every sign-in and sign-out (not renewals); returns the remover. */
  onChange(fn: () => void): () => void {
    this.listeners.add(fn);
    return () => { this.listeners.delete(fn); };
  }

  private changed(): void {
    this.o.onChange?.();
    for (const fn of this.listeners) fn();
  }

  get kind(): HermesAuthKind {
    return this.o.remote.auth;
  }

  private load(): { row: Row; stored: Stored } | null {
    if (this.cached !== undefined) return this.cached;
    const row = this.o.db.prepare('SELECT kind, sealed, user_name, provider, expires_at, updated_at FROM hermes_auth WHERE id = 1').get() as Row | undefined;
    let found: { row: Row; stored: Stored } | null = null;
    if (row !== undefined && row.kind === this.kind) {
      const text = this.o.box.open(row.sealed);
      try {
        const stored = text === null ? null : (JSON.parse(text) as Stored);
        if (stored !== null && typeof stored.accessToken === 'string') found = { row, stored };
      } catch {
        found = null;
      }
      if (found === null) this.o.log?.warn('hermes sign-in: the stored credential cannot be opened (another secret.key?); sign in again');
    }
    this.cached = found;
    return found;
  }

  /** `renewed`: the same sign-in with new tokens (nothing for others to redo). */
  private save(kind: HermesAuthKind, stored: Stored, meta: { user?: string | null; provider?: string | null; expiresAt?: number | null }, renewed = false): void {
    this.o.db
      .prepare(
        'INSERT INTO hermes_auth (id, kind, sealed, user_name, provider, expires_at, updated_at) VALUES (1, ?, ?, ?, ?, ?, ?) ON CONFLICT(id) DO UPDATE SET kind = excluded.kind, sealed = excluded.sealed, user_name = excluded.user_name, provider = excluded.provider, expires_at = excluded.expires_at, updated_at = excluded.updated_at',
      )
      .run(kind, this.o.box.seal(JSON.stringify(stored)), meta.user ?? null, meta.provider ?? null, meta.expiresAt ?? null, this.now());
    this.cached = undefined;
    if (!renewed) this.changed();
  }

  current(): string | null {
    if (this.kind === 'token' && this.o.remote.token !== null) return this.o.remote.token;
    return this.load()?.stored.accessToken ?? null;
  }

  async fresh(): Promise<string | null> {
    const found = this.kind === 'token' ? null : this.load();
    if (found?.row.expires_at != null) {
      // A minute early, or half way for short-lived tokens.
      const early = Math.min(RENEW_BEFORE_MS, Math.max(0, (found.row.expires_at - found.row.updated_at) / 2));
      if (found.row.expires_at - early <= this.now()) await this.renew();
    }
    return this.current();
  }

  renew(): Promise<boolean> {
    if (this.kind === 'token') return Promise.resolve(false);
    this.renewing ??= this.renewOnce().finally(() => { this.renewing = null; });
    return this.renewing;
  }

  private async renewOnce(): Promise<boolean> {
    const found = this.load();
    if (found?.stored.refreshToken == null) return false;
    let res: Response;
    try {
      res = await this.post('/auth/native/refresh', { refresh_token: found.stored.refreshToken, provider: found.row.provider ?? '' });
    } catch (err) {
      this.o.log?.warn({ err: err instanceof Error ? err.message : String(err) }, 'hermes sign-in: could not renew (Hermes unreachable)');
      return false;
    }
    if (res.status === 401 || res.status === 400) {
      this.o.log?.warn('hermes sign-in: Hermes refused to renew the sign-in; sign in again from the app');
      this.forget();
      return false;
    }
    if (!res.ok) return false;
    this.store(this.kind, await res.json(), found.row.user_name, true);
    return true;
  }

  status(): SignInStatus {
    const fromEnv = this.kind === 'token' && this.o.remote.token !== null;
    const found = fromEnv ? null : this.load();
    return {
      kind: this.kind,
      signedIn: fromEnv || found !== null,
      fromEnv,
      user: found?.row.user_name ?? null,
      provider: fromEnv ? 'session-token' : (found?.row.provider ?? null),
      expiresAt: found?.row.expires_at == null ? null : new Date(found.row.expires_at).toISOString(),
    };
  }

  /** Token mode: the session token entered in the app (checked against Hermes first). */
  async setToken(token: string): Promise<void> {
    if (this.kind !== 'token') throw new HttpProblem(409, 'wrong_sign_in', `this companion signs in with ${this.kind} (HERMES_AUTH)`);
    if (this.o.remote.token !== null) throw new HttpProblem(409, 'token_from_env', 'the token comes from HERMES_WEB_TOKEN; change it there');
    const t = token.trim();
    if (t.length < 16 || /\s/.test(t)) throw new HttpProblem(400, 'validation_failed', 'the token is at least 16 characters with no spaces');
    const res = await this.get('/api/auth/me', t);
    if (res.status === 401 || res.status === 403) throw new HttpProblem(400, 'hermes_sign_in_refused', 'Hermes did not accept this token');
    if (!res.ok) throw new HttpProblem(502, 'hermes_error', `Hermes answered ${String(res.status)}`);
    this.save('token', { accessToken: t, refreshToken: null }, { provider: 'session-token' });
  }

  /** The sign-in options Hermes offers (`/api/auth/providers`, public). Empty when it has none or cannot be reached. */
  async providers(): Promise<AuthProvider[]> {
    try {
      const res = await this.get('/api/auth/providers', null);
      if (!res.ok) return [];
      const body = (await res.json()) as { providers?: unknown };
      return (Array.isArray(body.providers) ? body.providers : []).flatMap((p: unknown) => {
        const o = (p ?? {}) as Record<string, unknown>;
        return typeof o.name === 'string' ? [{ name: o.name, displayName: typeof o.display_name === 'string' ? o.display_name : o.name, password: o.supports_password === true }] : [];
      });
    } catch {
      return [];
    }
  }

  /** Password mode: the whole native flow here; the password is used once and never stored. */
  async signInPassword(username: string, password: string, provider?: string): Promise<void> {
    if (this.kind !== 'password') throw new HttpProblem(409, 'wrong_sign_in', `this companion signs in with ${this.kind} (HERMES_AUTH)`);
    const chosen = provider ?? (await this.providers()).find((p) => p.password)?.name;
    if (chosen === undefined) throw new HttpProblem(409, 'no_password_sign_in', 'Hermes offers no username and password sign-in');
    const { verifier, challenge } = pkcePair();
    const state = randomBytes(16).toString('base64url');
    const authorize = new URL('/auth/native/authorize', `${this.o.remote.webUrl}/`);
    for (const [k, v] of Object.entries({ provider: chosen, code_challenge: challenge, code_challenge_method: 'S256', redirect_uri: UNUSED_LOOPBACK, state, public_host_hop: '1' })) {
      authorize.searchParams.set(k, v);
    }
    const start = await this.send(authorize, { redirect: 'manual' });
    if (start.status !== 302 && start.status !== 303) throw this.refusal(start.status, await start.json().catch(() => null), 'Hermes did not start the sign-in');
    const cookie = cookiesOf(start);
    const login = await this.post('/auth/password-login', { provider: chosen, username, password, next: '' }, cookie);
    if (login.status === 401) throw new HttpProblem(400, 'hermes_sign_in_refused', 'Hermes did not accept this username and password');
    if (login.status === 429) throw new HttpProblem(429, 'rate_limited', 'Too many sign-in attempts; try again shortly', { retryAfter: 30 });
    if (!login.ok) throw this.refusal(login.status, await login.json().catch(() => null), 'Hermes refused the sign-in');
    const next = ((await login.json()) as { next?: unknown }).next;
    const code = typeof next === 'string' ? new URL(next).searchParams.get('code') : null;
    if (code === null) throw new HttpProblem(502, 'hermes_error', 'Hermes did not return a sign-in code');
    await this.redeem(code, verifier, username);
  }

  /** Browser mode: where the phone opens Hermes's sign-in. `redirectUri` is the app's own loopback listener. */
  startBrowser(redirectUri: string, provider?: string): { authorizeUrl: string; state: string } {
    if (this.kind !== 'browser') throw new HttpProblem(409, 'wrong_sign_in', `this companion signs in with ${this.kind} (HERMES_AUTH)`);
    const m = LOOPBACK_REDIRECT.exec(redirectUri);
    if (m === null || Number(m[2]) < 1 || Number(m[2]) > 65535) {
      throw new HttpProblem(400, 'validation_failed', 'redirectUri must be http://127.0.0.1:<port>/… (the app\'s own listener)');
    }
    const now = this.now();
    for (const [k, p] of this.pending) if (p.expiresAt < now) this.pending.delete(k);
    if (this.pending.size >= 16) throw new HttpProblem(429, 'rate_limited', 'Too many sign-ins in progress; try again in a few minutes', { retryAfter: 60 });
    const { verifier, challenge } = pkcePair();
    const state = randomBytes(24).toString('base64url');
    this.pending.set(state, { verifier, redirectUri, expiresAt: now + PENDING_TTL_MS });
    const url = new URL('/auth/native/authorize', `${this.o.remote.webPublicUrl}/`);
    for (const [k, v] of Object.entries({ code_challenge: challenge, code_challenge_method: 'S256', redirect_uri: redirectUri, state })) url.searchParams.set(k, v);
    if (provider !== undefined && provider !== '') url.searchParams.set('provider', provider);
    return { authorizeUrl: url.toString(), state };
  }

  async completeBrowser(code: string, state: string): Promise<void> {
    const p = this.pending.get(state);
    this.pending.delete(state);
    if (p === undefined || p.expiresAt < this.now()) throw new HttpProblem(400, 'sign_in_expired', 'This sign-in expired or was already used; start again');
    await this.redeem(code, p.verifier, null);
  }

  /** Forgets the stored credential (HERMES_WEB_TOKEN stays: it is configuration). */
  signOut(): void {
    this.forget();
  }

  private forget(): void {
    this.o.db.prepare('DELETE FROM hermes_auth').run();
    this.cached = undefined;
    this.changed();
  }

  private async redeem(code: string, verifier: string, user: string | null): Promise<void> {
    const res = await this.post('/auth/native/token', { code, code_verifier: verifier });
    if (!res.ok) throw this.refusal(res.status, await res.json().catch(() => null), 'Hermes did not accept the sign-in code');
    this.store(this.kind, await res.json(), user);
  }

  private store(kind: HermesAuthKind, body: unknown, user: string | null, renewed = false): void {
    const b = (body ?? {}) as Record<string, unknown>;
    if (typeof b.access_token !== 'string' || b.access_token === '') throw new HttpProblem(502, 'hermes_error', 'Hermes returned no access token');
    const expires = typeof b.expires_at === 'number' && b.expires_at > 0 ? b.expires_at * 1000 : null;
    this.save(
      kind,
      { accessToken: b.access_token, refreshToken: typeof b.refresh_token === 'string' && b.refresh_token !== '' ? b.refresh_token : null },
      { user: typeof b.user_id === 'string' && b.user_id !== '' ? b.user_id : user, provider: typeof b.provider === 'string' ? b.provider : null, expiresAt: expires },
      renewed,
    );
    this.o.log?.info({ kind, provider: b.provider }, renewed ? 'hermes sign-in renewed' : 'signed in to hermes');
  }

  private refusal(status: number, body: unknown, fallback: string): HttpProblem {
    const detail = detailOf(body) ?? fallback;
    if (status >= 400 && status < 500) return new HttpProblem(400, 'hermes_sign_in_refused', detail);
    return new HttpProblem(502, 'hermes_error', detail);
  }

  private send(url: URL, init: RequestInit): Promise<Response> {
    return this.fetchImpl(url, { ...init, signal: AbortSignal.timeout(15_000) }).catch((err: unknown) => {
      throw new HttpProblem(502, 'hermes_unavailable', 'Hermes cannot be reached', { cause: err, retryAfter: 10 });
    });
  }

  private get(path: string, bearer: string | null): Promise<Response> {
    return this.send(new URL(path, `${this.o.remote.webUrl}/`), { headers: { accept: 'application/json', ...(bearer === null ? {} : { authorization: `Bearer ${bearer}` }) } });
  }

  private post(path: string, body: unknown, cookie?: string): Promise<Response> {
    return this.send(new URL(path, `${this.o.remote.webUrl}/`), {
      method: 'POST',
      redirect: 'manual',
      headers: { accept: 'application/json', 'content-type': 'application/json', ...(cookie === undefined || cookie === '' ? {} : { cookie }) },
      body: JSON.stringify(body),
    });
  }
}

/** A fixed token (bundled mode: HERMES_DASHBOARD_TOKEN). */
export function staticToken(token: string | null): TokenSource {
  return { current: () => token, fresh: () => Promise.resolve(token), renew: () => Promise.resolve(false) };
}
