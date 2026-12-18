import type { Config } from '../config.ts';
import { openDb, type Db } from '../db/db.ts';
import { probeHermesVersion, type FetchFn } from '../hermes/gate.ts';
import { join } from 'node:path';
import { DashboardClient } from '../control/dashboard.ts';
import { readProfiles, type ProfileSnapshot } from '../hermes/profiles.ts';
import { RemoteProfiles } from '../hermes/remote-profiles.ts';
import { SECRET_KEY_FILE, SecretBox } from '../hermes/secretbox.ts';
import { HermesSignIn } from '../hermes/signin.ts';
import { chatTransport, loadTested, standingRuns, versionStanding, type TestedHermes } from '../hermes/tested.ts';

/**
 * `companion doctor` (spec §4): checks that Hermes is reachable, its version
 * is supported and its keys load (and are accepted; read over Hermes's API
 * with the companion's sign-in in HERMES_MODE=remote), that ntfy is reachable
 * and the `companion` user can publish, that the DB can be written, that the
 * public URL serves HTTPS, and that the model endpoint answers. One line per
 * check; exits non-zero on any FAIL. An empty NTFY_COMPANION_PASSWORD is a FAIL; SKIP (not configured) and WARN do not.
 */
export type CheckStatus = 'OK' | 'FAIL' | 'WARN' | 'SKIP';

export interface Check {
  name: string;
  status: CheckStatus;
  detail: string;
}

export interface DoctorDeps {
  config: Config;
  fetch?: FetchFn;
  tested?: TestedHermes;
  openDb?: (path: string) => Db;
  timeoutMs?: number;
}

/** The topic doctor publishes to: inside the `companion` user's `up*` write grant (§7). */
export const DOCTOR_TOPIC = 'upbotbotbotdoctor';

function reason(err: unknown): string {
  if (err instanceof Error) {
    if (err.name === 'TimeoutError') return 'timed out';
    const cause = err.cause;
    if (cause instanceof Error) {
      const code = (cause as { code?: unknown }).code;
      return typeof code === 'string' ? `${code}: ${cause.message}` : cause.message;
    }
    return err.message;
  }
  return String(err);
}

async function request(deps: DoctorDeps, url: string, init: RequestInit = {}): Promise<Response> {
  return (deps.fetch ?? fetch)(url, { ...init, signal: AbortSignal.timeout(deps.timeoutMs ?? 5000) });
}

/** HERMES_MODE=remote: the bots and keys come from Hermes's API with the companion's sign-in, not from a folder. */
async function remoteProfiles(deps: DoctorDeps, checks: Check[]): Promise<ProfileSnapshot> {
  const remote = deps.config.hermesRemote;
  if (remote === null) return readProfiles(deps.config.hermesDataDir);
  const db = (deps.openDb ?? ((p: string) => openDb(p)))(deps.config.dbPath);
  try {
    const signIn = new HermesSignIn({ remote, db, box: SecretBox.fromFile(join(deps.config.dataDir, SECRET_KEY_FILE)), ...(deps.fetch === undefined ? {} : { fetch: deps.fetch }) });
    const status = signIn.status();
    checks.push(
      status.signedIn
        ? { name: 'hermes sign-in', status: 'OK', detail: `${remote.webUrl} (${status.fromEnv ? 'HERMES_WEB_TOKEN' : `${status.kind}${status.user === null ? '' : `, ${status.user}`}`})` }
        : { name: 'hermes sign-in', status: 'FAIL', detail: `not signed in to ${remote.webUrl}: sign in from the app (Settings → Your Hermes)${remote.auth === 'token' ? ' or set HERMES_WEB_TOKEN' : ''}` },
    );
    const dashboard = new DashboardClient({ url: remote.webUrl, token: signIn, timeoutMs: deps.timeoutMs ?? 5000, ...(deps.fetch === undefined ? {} : { fetch: deps.fetch }) });
    const source = new RemoteProfiles({ dashboard, apiKey: remote.apiKey, intervalMs: 0 });
    try {
      return await source.load('doctor');
    } finally {
      source.stop();
    }
  } finally {
    db.close();
  }
}

async function checkHermes(deps: DoctorDeps, tested: TestedHermes): Promise<Check[]> {
  const { config } = deps;
  const checks: Check[] = [];
  const snap = await remoteProfiles(deps, checks);
  const rootKey = snap.profiles[0]?.key ?? null;

  const probe = await probeHermesVersion(config.hermesUrl, rootKey, { fetch: deps.fetch, timeoutMs: deps.timeoutMs });
  checks.push(
    probe.reachable
      ? { name: 'hermes reachable', status: 'OK', detail: config.hermesUrl }
      : { name: 'hermes reachable', status: 'FAIL', detail: `${config.hermesUrl}: ${probe.error ?? 'no answer'}` },
  );

  const range = `tested ${tested.min}–${tested.max}${tested.provisional ? ', provisional' : ''}`;
  if (!probe.reachable) {
    checks.push({ name: 'hermes version', status: 'FAIL', detail: `not checked: Hermes is unreachable (${range})` });
  } else if (probe.version === null) {
    checks.push({ name: 'hermes version', status: config.allowUntestedHermes ? 'WARN' : 'FAIL', detail: `Hermes reports no version (${probe.error ?? ''})` });
  } else {
    const standing = versionStanding(probe.version, tested);
    const runs = standingRuns(standing, config.allowUntestedHermes);
    const note: Record<typeof standing, string> = {
      tested: '',
      newer: ' is newer than tested; the companion uses the features it reports',
      untested_older: ' is older than tested but supported',
      older: ` is older than this companion supports (${tested.supportedMin ?? tested.min} or later)`,
      unknown: ' cannot be compared with the tested range',
    };
    checks.push({
      name: 'hermes version',
      status: standing === 'tested' ? 'OK' : runs ? 'WARN' : 'FAIL',
      detail: `${probe.version}${note[standing]} (${range})${!standingRuns(standing, false) && runs ? '; allowed by COMPANION_ALLOW_UNTESTED_HERMES=1' : ''}`,
    });
  }
  checks.push({
    name: 'tested.json',
    status: tested.provisional ? 'WARN' : 'OK',
    detail: `chatTransport ${chatTransport(tested)}${tested.provisional ? '; provisional defaults until phase 0 measures them' : ''}`,
  });

  for (const p of snap.profiles) {
    const name = `hermes key: ${p.botId}`;
    if (p.key === null) {
      checks.push({ name, status: 'FAIL', detail: p.error ?? 'no key' });
      continue;
    }
    if (!probe.reachable) {
      checks.push({ name, status: 'FAIL', detail: 'loaded, but not tried: Hermes is unreachable' });
      continue;
    }
    try {
      const res = await request(deps, `${config.hermesUrl}${p.prefix}/v1/models`, { headers: { authorization: `Bearer ${p.key}` } });
      await res.body?.cancel();
      checks.push(
        res.ok
          ? { name, status: 'OK', detail: `loaded and accepted on ${p.prefix || '/'}` }
          : { name, status: 'FAIL', detail: res.status === 401 || res.status === 403 ? `rejected by Hermes (HTTP ${String(res.status)}); restart or SIGHUP the companion after rotating keys` : `HTTP ${String(res.status)} from ${p.prefix}/v1/models` },
      );
    } catch (err) {
      checks.push({ name, status: 'FAIL', detail: reason(err) });
    }
  }
  const otherErrors = snap.errors.filter((e) => !snap.profiles.some((p) => p.error === e));
  for (const e of otherErrors) checks.push({ name: 'hermes data', status: 'WARN', detail: e });
  checks.push({ name: 'approvals.timeout', status: 'OK', detail: `${String(snap.approvalsTimeoutSec)} s` });
  return checks;
}

async function checkNtfy(deps: DoctorDeps): Promise<Check[]> {
  const { config } = deps;
  const checks: Check[] = [];
  let reachable = false;
  try {
    const res = await request(deps, `${config.ntfyUrl}/v1/health`);
    const body = (await res.json().catch(() => null)) as { healthy?: unknown } | null;
    reachable = true;
    checks.push(
      res.ok && body?.healthy === true
        ? { name: 'ntfy reachable', status: 'OK', detail: config.ntfyUrl }
        : { name: 'ntfy reachable', status: 'FAIL', detail: `${config.ntfyUrl}/v1/health: HTTP ${String(res.status)}, not healthy` },
    );
  } catch (err) {
    checks.push({ name: 'ntfy reachable', status: 'FAIL', detail: `${config.ntfyUrl}: ${reason(err)}` });
  }

  const name = 'ntfy publish (companion user)';
  if (config.ntfyCompanionPassword === null) {
    checks.push({ name, status: 'FAIL', detail: 'NTFY_COMPANION_PASSWORD is empty: set it in deploy/.env, the companion cannot send pushes without it' });
  } else if (!reachable) {
    checks.push({ name, status: 'FAIL', detail: 'not tried: ntfy is unreachable' });
  } else {
    try {
      const auth = Buffer.from(`companion:${config.ntfyCompanionPassword}`).toString('base64');
      // Cache: no — nothing is stored, and nobody subscribes to this topic.
      const res = await request(deps, `${config.ntfyUrl}/${DOCTOR_TOPIC}`, {
        method: 'POST',
        headers: { authorization: `Basic ${auth}`, cache: 'no', firebase: 'no', title: 'botbotbot doctor' },
        body: 'botbotbot doctor: publish check',
      });
      await res.body?.cancel();
      checks.push(
        res.ok
          ? { name, status: 'OK', detail: `published to ${DOCTOR_TOPIC}` }
          : { name, status: 'FAIL', detail: `HTTP ${String(res.status)}${res.status === 401 || res.status === 403 ? ': check the companion ntfy user and its write access on up*' : ''}` },
      );
    } catch (err) {
      checks.push({ name, status: 'FAIL', detail: reason(err) });
    }
  }
  return checks;
}

function checkDb(deps: DoctorDeps): Check {
  const { dbPath } = deps.config;
  let db: Db | undefined;
  try {
    db = (deps.openDb ?? ((p: string) => openDb(p)))(dbPath);
    // A write that is rolled back: fails on a read-only file or volume.
    db.transaction(() => {
      db?.exec('CREATE TABLE doctor_write_probe (x INTEGER)');
      throw new RollBack();
    })();
    return { name: 'database writable', status: 'OK', detail: dbPath };
  } catch (err) {
    if (err instanceof RollBack) return { name: 'database writable', status: 'OK', detail: dbPath };
    return { name: 'database writable', status: 'FAIL', detail: `${dbPath}: ${reason(err)}` };
  } finally {
    db?.close();
  }
}

class RollBack extends Error {}

async function checkTls(deps: DoctorDeps): Promise<Check> {
  const url = deps.config.publicUrl;
  const name = 'public URL serves HTTPS';
  if (url === null) return { name, status: 'SKIP', detail: 'PUBLIC_URL is not set' };
  try {
    // fetch verifies the certificate chain and host name.
    const res = await request(deps, `${url}/healthz`);
    await res.body?.cancel();
    return res.ok ? { name, status: 'OK', detail: `${url} (certificate valid)` } : { name, status: 'FAIL', detail: `${url}/healthz: HTTP ${String(res.status)}` };
  } catch (err) {
    return { name, status: 'FAIL', detail: `${url}: ${reason(err)}` };
  }
}

async function checkModel(deps: DoctorDeps): Promise<Check> {
  const base = deps.config.modelBaseUrl;
  const name = 'model endpoint';
  if (base === null) return { name, status: 'SKIP', detail: 'MODEL_BASE_URL is not set' };
  try {
    // Any HTTP answer below 500 means the server is up (it may want a key we do not hold).
    const res = await request(deps, `${base}/models`);
    await res.body?.cancel();
    return res.status < 500
      ? { name, status: 'OK', detail: `${base} answered HTTP ${String(res.status)}` }
      : { name, status: 'FAIL', detail: `${base}/models: HTTP ${String(res.status)}` };
  } catch (err) {
    return { name, status: 'FAIL', detail: `${base}: ${reason(err)}` };
  }
}

export async function runDoctor(deps: DoctorDeps): Promise<Check[]> {
  const tested = deps.tested ?? loadTested();
  const [hermes, ntfy, tls, model] = await Promise.all([checkHermes(deps, tested), checkNtfy(deps), checkTls(deps), checkModel(deps)]);
  return [...hermes, ...ntfy, checkDb(deps), tls, model];
}

export function formatChecks(checks: readonly Check[]): string {
  const width = Math.max(...checks.map((c) => c.name.length));
  return checks.map((c) => `${c.status.padEnd(4)}  ${c.name.padEnd(width)}  ${c.detail}`).join('\n');
}

export function doctorExitCode(checks: readonly Check[]): number {
  return checks.some((c) => c.status === 'FAIL') ? 1 : 0;
}
