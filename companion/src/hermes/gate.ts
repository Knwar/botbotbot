import type { Logger } from 'pino';
import { HttpProblem } from '../http/errors.ts';
import { standingRuns, versionStanding, type TestedHermes, type VersionStanding } from './tested.ts';

/**
 * The Hermes version gate (spec §5, docs/design/existing-hermes.md §5). At
 * boot the companion reads Hermes's version and places it against tested.json:
 * tested and newer versions pass (newer ones with their features probed);
 * versions older than `supportedMin` (or with no numeric version) do not, and
 * routes that need Hermes answer 503 `hermes_unsupported` while the companion
 * keeps running and re-checks, so an upgrade of Hermes is picked up.
 * COMPANION_ALLOW_UNTESTED_HERMES=1 lets every version through. If Hermes
 * cannot be reached the companion still starts and retries every 10 s; until
 * the check passes, routes answer 503 `hermes_unavailable` with `Retry-After: 10`.
 */

export const RETRY_AFTER_SEC = 10;

export type FetchFn = typeof fetch;

export interface VersionProbe {
  reachable: boolean;
  version: string | null;
  /** Where the version came from, e.g. "/health". */
  from?: string;
  error?: string;
}

/** Fields we look for, in order, in Hermes's /health and /v1/capabilities bodies (P0-3 confirms which). */
function findVersion(body: unknown): string | null {
  if (body === null || typeof body !== 'object') return null;
  const b = body as Record<string, unknown>;
  for (const k of ['version', 'hermes_version', 'server_version', 'hermesVersion']) {
    const v = b[k];
    if (typeof v === 'string' && v.trim() !== '' && v.length <= 128) return v.trim();
  }
  for (const k of ['server', 'hermes', 'gateway']) {
    const nested = findVersion(b[k]);
    if (nested !== null) return nested;
  }
  return null;
}

async function getJson(fetchFn: FetchFn, url: string, headers: Record<string, string>, timeoutMs: number): Promise<{ status: number; body: unknown }> {
  const res = await fetchFn(url, { headers: { accept: 'application/json', ...headers }, signal: AbortSignal.timeout(timeoutMs) });
  let body: unknown = null;
  try {
    body = await res.json();
  } catch {
    /* not JSON */
  }
  return { status: res.status, body };
}

/**
 * Reads Hermes's version: GET /health first (no key), then GET
 * /v1/capabilities with the default profile's key. `reachable` is true when
 * Hermes answered HTTP at all.
 */
export async function probeHermesVersion(
  hermesUrl: string,
  key: string | null,
  opts: { fetch?: FetchFn | undefined; timeoutMs?: number | undefined } = {},
): Promise<VersionProbe> {
  const fetchFn = opts.fetch ?? fetch;
  const timeoutMs = opts.timeoutMs ?? 3000;
  let reachable = false;
  const notes: string[] = [];
  const attempts: [string, Record<string, string>][] = [
    ['/health', {}],
    ['/v1/capabilities', key === null ? {} : { authorization: `Bearer ${key}` }],
  ];
  for (const [path, headers] of attempts) {
    try {
      const { status, body } = await getJson(fetchFn, `${hermesUrl}${path}`, headers, timeoutMs);
      reachable = true;
      const version = status >= 200 && status < 300 ? findVersion(body) : null;
      if (version !== null) return { reachable, version, from: path };
      notes.push(`${path}: ${status >= 200 && status < 300 ? 'no version field' : `HTTP ${String(status)}`}`);
    } catch (err) {
      notes.push(`${path}: ${err instanceof Error ? (err.cause instanceof Error ? err.cause.message : err.message) : String(err)}`);
    }
  }
  return { reachable, version: null, error: notes.join('; ') };
}

export interface HermesStatus {
  /** Hermes answered at the last probe. */
  reachable: boolean;
  /** The version check passed (in range, or out of range with the override). */
  checked: boolean;
  version: string | null;
  inRange: boolean | null;
  /** Where the version stands against tested.json; null until Hermes reported one. */
  standing: VersionStanding | null;
  /** The version is too old (or unknown) for this companion and the override is off. */
  unsupported: boolean;
  lastError: string | null;
}

export interface HermesGateOptions {
  hermesUrl: string;
  tested: TestedHermes;
  allowUntested: boolean;
  /** The default profile's key, for /v1/capabilities (read at each probe). */
  defaultKey: () => string | null;
  log?: Pick<Logger, 'info' | 'warn' | 'error'> | undefined;
  fetch?: FetchFn | undefined;
  /** Retry while unchecked (default 10 s). */
  retryMs?: number | undefined;
  /** Reachability probe once checked (default 30 s). */
  probeMs?: number | undefined;
  timeoutMs?: number | undefined;
}

export class HermesGate {
  private state: HermesStatus = { reachable: false, checked: false, version: null, inRange: null, standing: null, unsupported: false, lastError: null };
  private timer: NodeJS.Timeout | null = null;
  private stopped = false;
  private running: Promise<HermesStatus> | null = null;
  private readonly opts: HermesGateOptions;

  constructor(opts: HermesGateOptions) {
    this.opts = opts;
  }

  status(): HermesStatus {
    return { ...this.state };
  }

  get ready(): boolean {
    return this.state.checked;
  }

  /** For routes that need Hermes: 503 hermes_unavailable, Retry-After 10, until the check passed. */
  assertReady(): void {
    if (!this.state.checked && this.state.unsupported) {
      const { min } = this.opts.tested;
      const supportedMin = this.opts.tested.supportedMin ?? min;
      throw new HttpProblem(
        503,
        'hermes_unsupported',
        this.state.standing === 'unknown'
          ? `Hermes reports version "${this.state.version ?? '?'}", which this companion cannot place; it needs ${supportedMin} or newer (tested ${min})`
          : `Hermes ${this.state.version ?? '?'} is older than this companion supports (${supportedMin} or newer); update Hermes`,
        { retryAfter: 30 },
      );
    }
    if (!this.state.checked) {
      throw new HttpProblem(503, 'hermes_unavailable', 'Hermes has not passed the version check yet', { retryAfter: RETRY_AFTER_SEC });
    }
  }

  /** Starts checking now, then every retryMs until it passes, then probes every probeMs. */
  start(): void {
    this.stopped = false;
    void this.tick();
  }

  stop(): void {
    this.stopped = true;
    if (this.timer !== null) clearTimeout(this.timer);
    this.timer = null;
  }

  private async tick(): Promise<void> {
    await this.check();
    if (this.stopped) return;
    const delay = this.state.checked || this.state.unsupported ? (this.opts.probeMs ?? 30_000) : (this.opts.retryMs ?? RETRY_AFTER_SEC * 1000);
    this.timer = setTimeout(() => void this.tick(), delay);
    this.timer.unref();
  }

  /** One probe (concurrent calls share it). Exposed for tests and doctor. */
  check(): Promise<HermesStatus> {
    this.running ??= this.checkOnce().finally(() => {
      this.running = null;
    });
    return this.running;
  }

  private async checkOnce(): Promise<HermesStatus> {
    const { hermesUrl, tested, allowUntested, log } = this.opts;
    const probe = await probeHermesVersion(hermesUrl, this.opts.defaultKey(), { fetch: this.opts.fetch, timeoutMs: this.opts.timeoutMs });
    const wasReachable = this.state.reachable;
    this.state.reachable = probe.reachable;
    this.state.lastError = probe.error ?? null;

    if (this.state.checked) {
      // The check happens once; afterwards only reachability is tracked.
      if (wasReachable !== probe.reachable) {
        if (probe.reachable) log?.info('hermes reachable again');
        else log?.warn({ error: probe.error }, 'hermes unreachable');
      }
      if (probe.version !== null && probe.version !== this.state.version) {
        log?.warn({ was: this.state.version, now: probe.version }, 'hermes version changed; restart the companion to re-check it');
      }
      return this.status();
    }

    if (probe.version === null) {
      if (probe.reachable && allowUntested) {
        this.pass('unknown', 'unknown');
        log?.warn({ error: probe.error }, 'hermes reports no version; continuing because COMPANION_ALLOW_UNTESTED_HERMES=1');
      } else {
        log?.warn({ error: probe.error, retryInSec: (this.opts.retryMs ?? RETRY_AFTER_SEC * 1000) / 1000 }, probe.reachable ? 'hermes reports no version; will retry' : 'hermes unreachable; will retry');
      }
      return this.status();
    }

    const standing = versionStanding(probe.version, tested);
    const range = { min: tested.min, max: tested.max, supportedMin: tested.supportedMin ?? tested.min, provisional: tested.provisional };
    if (!standingRuns(standing, allowUntested)) {
      if (!this.state.unsupported || this.state.version !== probe.version) {
        log?.error({ version: probe.version, standing, tested: range }, 'hermes version is not supported by this companion; Hermes routes answer 503 until it is updated');
      }
      this.state.version = probe.version;
      this.state.inRange = false;
      this.state.standing = standing;
      this.state.unsupported = true;
      return this.status();
    }
    this.pass(probe.version, standing);
    if (standing === 'tested') log?.info({ version: probe.version, from: probe.from, tested: range }, 'hermes version check passed');
    else if (standing === 'newer') log?.warn({ version: probe.version, tested: range }, 'hermes is newer than the tested range; continuing with the features it reports');
    else log?.warn({ version: probe.version, standing, tested: range }, `hermes version is untested; continuing${allowUntested ? ' because COMPANION_ALLOW_UNTESTED_HERMES=1' : ''} (assuming the facts for ${tested.max})`);
    return this.status();
  }

  private pass(version: string, standing: VersionStanding): void {
    this.state.checked = true;
    this.state.unsupported = false;
    this.state.version = version;
    this.state.standing = standing;
    this.state.inRange = standing === 'tested';
  }
}
