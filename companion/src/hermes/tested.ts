import { readFileSync } from 'node:fs';
import { fileURLToPath } from 'node:url';

/**
 * The Hermes versions this companion is tested with, and the per-version
 * facts phase 0 measured (spec §5, ADR-8). P0-8 writes tested.json from the
 * spike results; until then it holds documented defaults with
 * `provisional: true`.
 */
export type ChatApprovals = 'run' | 'session' | 'none';
export type ChatTransport = 'chat_stream' | 'runs' | 'chat_stream_degraded';

export interface TestedHermes {
  /** True while the values are documented defaults, not phase 0 measurements. */
  provisional: boolean;
  source?: string;
  min: string;
  max: string;
  /** The oldest Hermes the companion works with at all; older is refused (not ready). Defaults to `min`. */
  supportedMin?: string;
  chatApprovals: ChatApprovals;
  /** Path templates (with {sid}, {rid}); only when chatApprovals is "session". */
  chatApprovalPath?: string;
  chatClarifyPath?: string;
  runsHonourSessionId: boolean;
}

export const TESTED_PATH = fileURLToPath(new URL('./tested.json', import.meta.url));

export class TestedError extends Error {
  override name = 'TestedError';
}

const TEMPLATE = /^[A-Za-z0-9_./{}-]+$/;

/** Validates a parsed tested.json; throws TestedError naming the first bad field. */
export function parseTested(value: unknown): TestedHermes {
  if (value === null || typeof value !== 'object' || Array.isArray(value)) throw new TestedError('tested.json must be an object');
  const v = value as Record<string, unknown>;
  const str = (k: string): string => {
    const s = v[k];
    if (typeof s !== 'string' || s.trim() === '') throw new TestedError(`tested.json: "${k}" must be a non-empty string`);
    return s.trim();
  };
  const bool = (k: string): boolean => {
    const b = v[k];
    if (typeof b !== 'boolean') throw new TestedError(`tested.json: "${k}" must be true or false`);
    return b;
  };
  const chatApprovals = v.chatApprovals;
  if (chatApprovals !== 'run' && chatApprovals !== 'session' && chatApprovals !== 'none') {
    throw new TestedError('tested.json: "chatApprovals" must be "run", "session" or "none"');
  }
  const tested: TestedHermes = {
    provisional: bool('provisional'),
    min: str('min'),
    max: str('max'),
    chatApprovals,
    runsHonourSessionId: bool('runsHonourSessionId'),
  };
  if (typeof v.source === 'string') tested.source = v.source;
  if (v.supportedMin !== undefined) tested.supportedMin = str('supportedMin');
  if (chatApprovals === 'session') {
    for (const k of ['chatApprovalPath', 'chatClarifyPath'] as const) {
      const p = str(k);
      if (!TEMPLATE.test(p) || p.startsWith('/') || p.includes('..')) throw new TestedError(`tested.json: "${k}" is not a relative path template`);
      tested[k] = p;
    }
  } else if (v.chatApprovalPath !== undefined || v.chatClarifyPath !== undefined) {
    throw new TestedError('tested.json: chatApprovalPath and chatClarifyPath are only for chatApprovals "session"');
  }
  return tested;
}

export function loadTested(path: string = TESTED_PATH): TestedHermes {
  let raw: unknown;
  try {
    raw = JSON.parse(readFileSync(path, 'utf8'));
  } catch (err) {
    throw new TestedError(`cannot read ${path}: ${err instanceof Error ? err.message : String(err)}`);
  }
  return parseTested(raw);
}

/** The transport the app must use for main-thread messages (§5 table, ADR-8). */
export function chatTransport(t: Pick<TestedHermes, 'chatApprovals' | 'runsHonourSessionId'>): ChatTransport {
  if (t.chatApprovals !== 'none') return 'chat_stream';
  return t.runsHonourSessionId ? 'runs' : 'chat_stream_degraded';
}

// --- Version comparison ---------------------------------------------------

const NUMERIC = /^v?(\d+(?:\.\d+)*)(?:[-+][0-9A-Za-z.+-]*)?$/;

/**
 * The dotted numeric parts of a version (`1.0.3`, `v2026.3.1`, `1.0.3-rc1`
 * → [1,0,3]), or null when it has none (e.g. a commit build `f6cd479`).
 */
export function numericParts(version: string): number[] | null {
  const m = NUMERIC.exec(version.trim());
  if (m?.[1] === undefined) return null;
  return m[1].split('.').map(Number);
}

/** -1, 0 or 1; missing trailing parts count as 0 (1.0 = 1.0.0). */
export function compareParts(a: number[], b: number[]): number {
  for (let i = 0; i < Math.max(a.length, b.length); i++) {
    const d = (a[i] ?? 0) - (b[i] ?? 0);
    if (d !== 0) return d < 0 ? -1 : 1;
  }
  return 0;
}

/**
 * Where a Hermes version stands (docs/design/existing-hermes.md §5):
 * - `tested`: within [min, max];
 * - `newer`: above max (runs, features probed);
 * - `older`: below supportedMin, or between supportedMin and min (`untested_older`);
 * - `unknown`: no numeric version (e.g. a commit build) that is not min or max.
 */
export type VersionStanding = 'tested' | 'newer' | 'untested_older' | 'older' | 'unknown';

export function versionStanding(version: string, t: Pick<TestedHermes, 'min' | 'max' | 'supportedMin'>): VersionStanding {
  if (inTestedRange(version, t)) return 'tested';
  const v = numericParts(version);
  const hi = numericParts(t.max);
  const lo = numericParts(t.supportedMin ?? t.min);
  if (v === null) return 'unknown';
  if (hi !== null && compareParts(v, hi) > 0) return 'newer';
  if (lo !== null && compareParts(v, lo) < 0) return 'older';
  return lo === null ? 'unknown' : 'untested_older';
}

/** Whether the companion runs against this standing (COMPANION_ALLOW_UNTESTED_HERMES lets every one through). */
export function standingRuns(standing: VersionStanding, allowUntested: boolean): boolean {
  return allowUntested || standing === 'tested' || standing === 'newer' || standing === 'untested_older';
}

/**
 * Whether `version` lies in [min, max] (§5). A version without numeric parts,
 * or a range with a non-numeric bound, only matches by exact equality with
 * min or max.
 */
export function inTestedRange(version: string, range: Pick<TestedHermes, 'min' | 'max'>): boolean {
  const v = numericParts(version);
  const lo = numericParts(range.min);
  const hi = numericParts(range.max);
  if (v === null || lo === null || hi === null) {
    const s = version.trim();
    return s === range.min || s === range.max;
  }
  return compareParts(v, lo) >= 0 && compareParts(v, hi) <= 0;
}
