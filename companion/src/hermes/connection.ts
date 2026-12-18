import { randomBytes } from 'node:crypto';
import type { FastifyReply, FastifyRequest } from 'fastify';
import { deviceOf } from '../auth/hook.ts';
import type { Config } from '../config.ts';
import type { DashboardClient } from '../control/dashboard.ts';
import type { Handlers } from '../http/contract.ts';
import { HttpProblem } from '../http/errors.ts';
import { isConsent, type Consents } from './consents.ts';
import type { HermesGate } from './gate.ts';
import { DEFAULT_BOT_ID, type ProfileStore } from './profiles.ts';
import type { RemoteProfiles } from './remote-profiles.ts';
import type { HermesSignIn } from './signin.ts';

/**
 * "Your Hermes" (docs/design/existing-hermes.md): what the companion needs of
 * the Hermes it fronts, each as ok / missing / warn / unknown with a short
 * detail the app turns into plain-language fix steps; the features this Hermes
 * has (probed, not assumed from its version); sign-in; and the changes to an
 * existing install the companion makes only when asked.
 */

export const CHECK_IDS = ['reachable', 'web_access', 'signed_in', 'api_server', 'version', 'approvals', 'other_bots'] as const;
export type CheckId = (typeof CHECK_IDS)[number];
export type CheckStatus = 'ok' | 'missing' | 'warn' | 'unknown';

export interface Check {
  id: CheckId;
  status: CheckStatus;
  /** What was found (Hermes's words or a short fact); never a secret. */
  detail: string | null;
}

export const FEATURE_IDS = ['chat', 'approvals', 'management', 'tasks', 'local_models', 'files', 'library', 'messaging', 'integrations', 'webhooks', 'usage', 'voice'] as const;
export type FeatureId = (typeof FEATURE_IDS)[number];

export interface Feature {
  id: FeatureId;
  available: boolean;
  /** Why it is off, in a few words (for the app's "not available" line). */
  reason: string | null;
}

export interface ConnectionDeps {
  config: Pick<Config, 'hermesMode' | 'hermesUrl' | 'hermesRemote' | 'hermesDashboardUrl'>;
  gate: HermesGate;
  profiles: ProfileStore;
  dashboard: DashboardClient;
  consents: Consents;
  signIn?: HermesSignIn | undefined;
  remote?: RemoteProfiles | undefined;
  fetch?: typeof fetch;
  now?: () => number;
}

/** Features that need Hermes's management API (the dashboard, or a signed-in Web Access). */
const MANAGED: readonly FeatureId[] = ['management', 'tasks', 'local_models', 'files', 'library', 'messaging', 'integrations', 'webhooks', 'usage', 'voice'];

const PROBE_TIMEOUT_MS = 4000;
const FEATURES_TTL_MS = 5 * 60_000;

interface Answer {
  status: number;
  body: unknown;
}

function obj(v: unknown): Record<string, unknown> {
  return v !== null && typeof v === 'object' && !Array.isArray(v) ? (v as Record<string, unknown>) : {};
}

function reasonOf(err: unknown): string {
  if (err instanceof HttpProblem) return err.detail ?? err.code;
  const cause = (err as { cause?: { code?: unknown; message?: unknown } }).cause;
  if (typeof cause?.code === 'string') return cause.code;
  if ((err as { name?: unknown }).name === 'TimeoutError') return 'no answer in time';
  return err instanceof Error ? err.message : String(err);
}

export class HermesConnection {
  private readonly d: ConnectionDeps;
  private readonly fetchImpl: typeof fetch;
  private readonly now: () => number;
  private features: { at: number; list: Feature[] } | null = null;
  private probing: Promise<Feature[]> | null = null;

  constructor(d: ConnectionDeps) {
    this.d = d;
    this.fetchImpl = d.fetch ?? fetch;
    this.now = d.now ?? Date.now;
  }

  private async plain(url: string, bearer: string | null): Promise<Answer> {
    const res = await this.fetchImpl(url, { headers: { accept: 'application/json', ...(bearer === null ? {} : { authorization: `Bearer ${bearer}` }) }, signal: AbortSignal.timeout(PROBE_TIMEOUT_MS) });
    let body: unknown = null;
    try {
      body = await res.json();
    } catch {
      /* not JSON */
    }
    return { status: res.status, body };
  }

  private async web(path: string, profile?: string): Promise<Answer> {
    const res = await this.d.dashboard.fetchRaw('GET', path, { timeoutMs: PROBE_TIMEOUT_MS, ...(profile === undefined ? {} : { profile }) });
    let body: unknown = null;
    try {
      body = await res.json();
    } catch {
      /* not JSON */
    }
    return { status: res.status, body };
  }

  /** The features this Hermes has: cached for five minutes. */
  async currentFeatures(force = false): Promise<Feature[]> {
    if (!force && this.features !== null && this.now() - this.features.at < FEATURES_TTL_MS) return this.features.list;
    this.probing ??= this.probeFeatures().finally(() => { this.probing = null; });
    const list = await this.probing;
    this.features = { at: this.now(), list };
    return list;
  }

  /** Cached features without waiting (empty before the first probe); starts a probe in the background when they are old. */
  featuresNow(): Feature[] {
    if ((this.features === null || this.now() - this.features.at >= FEATURES_TTL_MS) && this.probing === null) {
      void this.currentFeatures().catch(() => undefined);
    }
    return this.features?.list ?? [];
  }

  private async probeFeatures(): Promise<Feature[]> {
    const key = this.d.profiles.keyFor(DEFAULT_BOT_ID);
    const out = new Map<FeatureId, Feature>();
    const set = (id: FeatureId, available: boolean, reason: string | null): void => { out.set(id, { id, available, reason: available ? null : reason }); };
    try {
      const caps = await this.plain(`${this.d.config.hermesUrl}/v1/capabilities`, key);
      if (caps.status === 200) {
        const f = obj(obj(caps.body).features);
        set('chat', f.run_submission !== false && f.session_chat_streaming !== false, 'this Hermes does not offer chat runs to apps');
        set('approvals', f.approval_events !== false && f.run_approval_response !== false, 'this Hermes cannot send approval requests to apps');
      } else {
        const why = caps.status === 401 ? 'Hermes refused the API key' : caps.status === 404 ? 'HERMES_URL is not Hermes\'s API server' : `the API server answered ${String(caps.status)}`;
        set('chat', false, why);
        set('approvals', false, why);
      }
    } catch (err) {
      set('chat', false, `the API server cannot be reached (${reasonOf(err)})`);
      set('approvals', false, 'the API server cannot be reached');
    }
    if (!this.d.dashboard.configured) {
      const why = this.d.config.hermesMode === 'remote' ? 'not signed in to Hermes' : 'Hermes management is not set up';
      for (const id of MANAGED) set(id, false, why);
    } else {
      // Each screen's own read route: present (2xx) or not (404 on a Hermes without it).
      const routes: [FeatureId, string][] = [
        ['management', '/api/profiles'],
        ['tasks', '/api/cron/jobs'],
        ['local_models', '/api/providers/custom-endpoints'],
        ['messaging', '/api/messaging/platforms/signature'],
        ['integrations', '/api/mcp/servers'],
        ['webhooks', '/api/webhooks'],
        ['usage', '/api/analytics/usage?days=1'],
        ['voice', '/api/audio/voice-config'],
      ];
      // The Library lists a bot's folders: from the mount (bundled) or Hermes's file listing (remote).
      if (this.d.config.hermesMode === 'remote') routes.push(['library', '/api/files']);
      else set('library', true, null);
      await Promise.all(
        routes.map(async ([id, path]) => {
          try {
            const a = await this.web(path, DEFAULT_BOT_ID);
            set(id, a.status >= 200 && a.status < 300, a.status === 404 ? 'this Hermes version does not have it' : a.status === 401 || a.status === 403 ? 'Hermes refused the sign-in' : `Hermes answered ${String(a.status)}`);
          } catch (err) {
            set(id, false, `Hermes cannot be reached (${reasonOf(err)})`);
          }
        }),
      );
      if (this.d.config.hermesMode === 'bundled') set('files', true, null);
      else {
        try {
          // No path: a 422/400 means the route is there; 404 means this Hermes has no file API.
          const a = await this.web('/api/files/download', DEFAULT_BOT_ID);
          set('files', a.status !== 404 && a.status !== 401 && a.status !== 403, a.status === 404 ? 'this Hermes version cannot send files' : 'Hermes refused the sign-in');
        } catch (err) {
          set('files', false, `Hermes cannot be reached (${reasonOf(err)})`);
        }
        // The Library opens its files the same way.
        const files = out.get('files');
        if (files?.available === false && out.get('library')?.available === true) set('library', false, files.reason);
      }
    }
    return FEATURE_IDS.map((id) => out.get(id) ?? { id, available: false, reason: 'not checked' });
  }

  /** Every requirement, checked now. */
  async checks(): Promise<Check[]> {
    const checks = new Map<CheckId, Check>();
    const put = (id: CheckId, status: CheckStatus, detail: string | null = null): void => { checks.set(id, { id, status, detail: detail === null ? null : detail.slice(0, 300) }); };
    const webUrl = this.d.dashboard.baseUrl;
    const remote = this.d.config.hermesMode === 'remote';

    // Reachable + web access: Hermes's own health route (public).
    let approvalsMode: string | null = this.d.remote?.remoteFacts.approvalsMode ?? null;
    if (webUrl === null) {
      put('reachable', 'unknown', 'Hermes management is not set up (HERMES_DASHBOARD_URL)');
      put('web_access', 'missing', 'no Web Access address configured');
    } else {
      try {
        const h = await this.plain(`${webUrl}/api/health`, null);
        put('reachable', 'ok', webUrl);
        if (h.status === 200 && obj(h.body).ok === true) {
          put('web_access', 'ok', obj(h.body).auth_required === true ? 'sign-in required' : 'no sign-in required (loopback)');
        } else if (h.status === 400) {
          put('web_access', 'missing', 'Hermes refused the address the companion uses (bind Web Access to 0.0.0.0)');
        } else {
          put('web_access', 'missing', `this address is not Hermes's Web Access (it answered ${String(h.status)})`);
        }
      } catch (err) {
        put('reachable', 'missing', reasonOf(err));
        put('web_access', 'unknown', null);
      }
    }

    // Signed in: the credential works.
    if (!this.d.dashboard.configured) {
      put('signed_in', 'missing', remote ? 'not signed in' : 'HERMES_DASHBOARD_TOKEN is not set');
    } else if (checks.get('reachable')?.status === 'missing') {
      put('signed_in', 'unknown', null);
    } else {
      try {
        const me = await this.web('/api/auth/me');
        if (me.status === 200) {
          const b = obj(me.body);
          put('signed_in', 'ok', typeof b.display_name === 'string' && b.display_name !== '' ? b.display_name : typeof b.provider === 'string' ? b.provider : null);
          if (!remote || approvalsMode === null) {
            const cfg = await this.web('/api/config', DEFAULT_BOT_ID).catch(() => null);
            const mode = obj(obj(cfg?.body).approvals).mode;
            if (typeof mode === 'string') approvalsMode = mode;
          }
        } else {
          put('signed_in', 'missing', me.status === 401 || me.status === 403 ? 'Hermes refused the sign-in' : `Hermes answered ${String(me.status)}`);
        }
      } catch (err) {
        put('signed_in', 'unknown', reasonOf(err));
      }
    }

    // API server: reachable, and the main bot's key accepted.
    try {
      const h = await this.plain(`${this.d.config.hermesUrl}/health`, null);
      if (h.status !== 200) {
        put('api_server', 'missing', `HERMES_URL answered ${String(h.status)} (is it the API server, port 8642 by default?)`);
      } else {
        const key = this.d.profiles.keyFor(DEFAULT_BOT_ID);
        if (key === null) {
          put('api_server', 'missing', this.d.profiles.profile(DEFAULT_BOT_ID)?.error ?? 'the companion has no API key for the main bot yet');
        } else {
          const caps = await this.plain(`${this.d.config.hermesUrl}/v1/capabilities`, key);
          put('api_server', caps.status === 200 ? 'ok' : 'missing', caps.status === 200 ? this.d.config.hermesUrl : caps.status === 401 ? 'Hermes refused the API key' : `answered ${String(caps.status)}`);
        }
      }
    } catch (err) {
      put('api_server', 'missing', `${this.d.config.hermesUrl}: ${reasonOf(err)}`);
    }

    // Version.
    const g = this.d.gate.status();
    if (g.unsupported) put('version', 'missing', g.version);
    else if (!g.checked) put('version', 'unknown', g.lastError);
    else put('version', g.standing === 'tested' ? 'ok' : 'warn', `${g.version ?? 'unknown'}${g.standing === 'tested' ? '' : ` (${g.standing ?? 'unknown'})`}`);

    // Approvals: manual or smart ask before risky commands; off does not.
    if (approvalsMode === null) put('approvals', 'unknown', null);
    else put('approvals', approvalsMode === 'manual' || approvalsMode === 'smart' ? 'ok' : 'warn', approvalsMode);

    // Other bots: served at /p/<name> only with gateway.multiplex_profiles.
    const facts = this.d.remote?.remoteFacts;
    if (!remote) put('other_bots', 'ok', null);
    else if (facts?.multiplex == null) put('other_bots', 'unknown', null);
    else if (facts.multiplex) put('other_bots', 'ok', null);
    else put('other_bots', facts.unserved.length > 0 ? 'warn' : 'ok', facts.unserved.length > 0 ? facts.unserved.join(', ') : null);

    return CHECK_IDS.map((id) => checks.get(id) ?? { id, status: 'unknown', detail: null });
  }

  /** The whole Your Hermes screen. */
  async report(): Promise<Record<string, unknown>> {
    const [checks, features, providers] = await Promise.all([
      this.checks(),
      this.currentFeatures(true),
      this.d.signIn?.providers() ?? Promise.resolve([]),
    ]);
    const remote = this.d.config.hermesRemote;
    const g = this.d.gate.status();
    return {
      mode: this.d.config.hermesMode,
      webUrl: this.d.dashboard.baseUrl,
      apiUrl: this.d.config.hermesUrl,
      version: g.version,
      versionStanding: g.standing,
      signIn: this.d.signIn === undefined
        ? null
        : { ...this.d.signIn.status(), providers, webPublicUrl: remote?.webPublicUrl ?? null },
      checks,
      features,
      bots: this.d.profiles.profiles.map((p) => ({ id: p.botId, ready: p.key !== null, problem: p.key === null ? (p.error ?? null) : null })),
      consents: this.d.consents.list(),
    };
  }

  // --- Changes to an existing Hermes, each only with confirm: true ---------

  private requireRemote(): RemoteProfiles {
    if (this.d.config.hermesMode !== 'remote' || this.d.remote === undefined) {
      throw new HttpProblem(409, 'not_remote', 'This companion runs its own Hermes; change it in deploy/hermes/config.yaml');
    }
    return this.d.remote;
  }

  async fix(name: string, confirm: boolean): Promise<{ restarting: boolean }> {
    const remote = this.requireRemote();
    if (!confirm) throw new HttpProblem(400, 'confirm_required', 'This changes your Hermes settings; send confirm: true after the user agreed');
    switch (name) {
      case 'approvals':
        await this.d.dashboard.put('/api/config', { profile: DEFAULT_BOT_ID, body: { config: { approvals: { mode: 'manual' } } } });
        await remote.load('approvals fixed');
        return { restarting: false };
      case 'multiplex':
        await this.d.dashboard.put('/api/config', { profile: DEFAULT_BOT_ID, body: { config: { gateway: { multiplex_profiles: true } } } });
        await this.restart();
        await remote.load('multiplex fixed');
        return { restarting: true };
      case 'api_server': {
        if (this.d.config.hermesRemote?.apiKey != null) throw new HttpProblem(409, 'api_key_from_env', 'HERMES_API_KEY is set: the API server key is managed by hand');
        const key = randomBytes(24).toString('hex');
        await this.d.dashboard.put('/api/env', { body: { key: 'API_SERVER_KEY', value: key, profile: DEFAULT_BOT_ID } });
        await this.d.dashboard.put('/api/env', { body: { key: 'API_SERVER_HOST', value: '0.0.0.0', profile: DEFAULT_BOT_ID } });
        remote.remember(DEFAULT_BOT_ID, key);
        await this.restart();
        await remote.load('api server fixed');
        return { restarting: true };
      }
      default:
        throw new HttpProblem(404, 'fix_not_found', 'no such fix');
    }
  }

  private async restart(): Promise<void> {
    try {
      await this.d.dashboard.post('/api/gateway/restart', { timeoutMs: 30_000 });
    } catch (err) {
      throw new HttpProblem(502, 'hermes_restart_failed', `The setting is saved; restart Hermes yourself to apply it (${reasonOf(err)})`, { cause: err });
    }
  }
}

/** The routes of Settings → Your Hermes (contract: /hermes/connection*). */
export function makeConnectionHandlers(c: HermesConnection, d: Pick<ConnectionDeps, 'signIn' | 'consents' | 'remote'>): Handlers {
  const signIn = (): HermesSignIn => {
    if (d.signIn === undefined) throw new HttpProblem(409, 'not_remote', 'This companion runs its own Hermes; it needs no sign-in');
    return d.signIn;
  };
  const after = async (): Promise<Record<string, unknown>> => {
    await d.remote?.load('signed in');
    return c.report();
  };
  return {
    getHermesConnection: async (_req: FastifyRequest, reply: FastifyReply) => {
      void reply.header('cache-control', 'no-store');
      return c.report();
    },
    setHermesToken: async (req: FastifyRequest, reply: FastifyReply) => {
      void reply.header('cache-control', 'no-store');
      await signIn().setToken((req.body as { token: string }).token);
      return after();
    },
    signInToHermes: async (req: FastifyRequest, reply: FastifyReply) => {
      void reply.header('cache-control', 'no-store');
      const b = req.body as { username: string; password: string; provider?: string };
      await signIn().signInPassword(b.username, b.password, b.provider);
      return after();
    },
    startHermesBrowserSignIn: async (req: FastifyRequest, reply: FastifyReply) => {
      void reply.header('cache-control', 'no-store');
      const b = req.body as { redirectUri: string; provider?: string };
      return signIn().startBrowser(b.redirectUri, b.provider);
    },
    completeHermesBrowserSignIn: async (req: FastifyRequest, reply: FastifyReply) => {
      void reply.header('cache-control', 'no-store');
      const b = req.body as { code: string; state: string };
      await signIn().completeBrowser(b.code, b.state);
      return after();
    },
    signOutOfHermes: async (_req: FastifyRequest, reply: FastifyReply) => {
      signIn().signOut();
      return reply.code(204).send();
    },
    setHermesConsent: async (req: FastifyRequest, reply: FastifyReply) => {
      void reply.header('cache-control', 'no-store');
      const { name } = req.params as { name: string };
      if (!isConsent(name)) throw new HttpProblem(404, 'consent_not_found', 'no such permission');
      if (d.signIn === undefined) throw new HttpProblem(409, 'not_remote', 'This companion runs its own Hermes; nothing needs a permission');
      d.consents.set(name, (req.body as { granted: boolean }).granted, deviceOf(req).id);
      return { consents: d.consents.list() };
    },
    fixHermes: async (req: FastifyRequest, reply: FastifyReply) => {
      void reply.header('cache-control', 'no-store');
      const { fix } = req.params as { fix: string };
      return c.fix(fix, (req.body as { confirm?: boolean }).confirm === true);
    },
  };
}
