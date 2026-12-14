import { randomBytes } from 'node:crypto';
import type { Db } from '../db/db.ts';
import {
  newPairingCode,
  newToken,
  normalizePairingCode,
  PAIRING_CODE_PATTERN,
  sameHash,
  sha256,
  TOKEN_PATTERN,
} from '../auth/secrets.ts';

/** Device scopes (§4). `admin` manages devices; `approve` answers approvals. */
export const SCOPES = ['chat', 'approve', 'admin'] as const;
export type Scope = (typeof SCOPES)[number];

export const DEFAULT_PAIRING_TTL_MS = 10 * 60_000;
export const MAX_PAIRING_TTL_MS = 24 * 60 * 60_000;
/** How long the previous token stays valid after a rotation (§4). */
export const ROTATION_GRACE_MS = 60_000;
/** last_seen_at is written at most this often per device. */
const LAST_SEEN_RESOLUTION_MS = 60_000;

export type Clock = () => number;

export interface Device {
  id: string;
  name: string;
  platform: string;
  scopes: Scope[];
  createdAt: number;
  lastSeenAt: number | null;
  rotatedAt: number | null;
  revokedAt: number | null;
}

/** The device a request authenticated as. */
export interface AuthedDevice {
  id: string;
  scopes: ReadonlySet<Scope>;
  /** True when the request used the previous token, inside its rotation grace. */
  viaPreviousToken: boolean;
}

export type AuthResult =
  | { ok: true; device: AuthedDevice }
  | { ok: false; reason: 'missing' | 'malformed' | 'unknown' | 'revoked' };

export type PairResult =
  | { ok: true; deviceId: string; token: string; scopes: Scope[] }
  | { ok: false; reason: 'invalid' | 'expired' | 'used' };

interface DeviceRow {
  id: string;
  name: string;
  platform: string;
  scopes: string;
  token_hash: Buffer;
  prev_token_hash: Buffer | null;
  prev_valid_until: number | null;
  created_at: number;
  last_seen_at: number | null;
  rotated_at: number | null;
  revoked_at: number | null;
}

export function parseScopes(csv: string): Scope[] {
  const parts = csv.split(',').map((s) => s.trim()).filter(Boolean);
  for (const p of parts) {
    if (!(SCOPES as readonly string[]).includes(p)) throw new RangeError(`unknown scope "${p}" (want ${SCOPES.join(', ')})`);
  }
  // Canonical order, no duplicates.
  return SCOPES.filter((s) => parts.includes(s));
}

function toDevice(r: DeviceRow): Device {
  return {
    id: r.id,
    name: r.name,
    platform: r.platform,
    scopes: parseScopes(r.scopes),
    createdAt: r.created_at,
    lastSeenAt: r.last_seen_at,
    rotatedAt: r.rotated_at,
    revokedAt: r.revoked_at,
  };
}

/**
 * Devices, pairing codes and the audit log (§3, §4). Every write that changes
 * who may do what is audited in the same transaction. Used by the HTTP
 * handlers and by the CLI, on the same database file.
 */
export class DeviceStore {
  readonly db: Db;
  private readonly now: Clock;

  constructor(db: Db, now: Clock = Date.now) {
    this.db = db;
    this.now = now;
  }

  audit(action: string, actor: string | null, target: string | null, detail?: Record<string, unknown>): void {
    this.db
      .prepare('INSERT INTO audit_log (at, device_id, action, target, detail) VALUES (?, ?, ?, ?, ?)')
      .run(this.now(), actor, action, target, detail === undefined ? null : JSON.stringify(detail));
  }

  /** A new single-use pairing code. Only its hash is stored. */
  createPairingCode(opts: { scopes?: Scope[]; ttlMs?: number; label?: string } = {}): { code: string; expiresAt: number; scopes: Scope[] } {
    const scopes = opts.scopes ?? [...SCOPES];
    if (scopes.length === 0) throw new RangeError('a pairing code needs at least one scope');
    const ttl = opts.ttlMs ?? DEFAULT_PAIRING_TTL_MS;
    if (!Number.isInteger(ttl) || ttl <= 0 || ttl > MAX_PAIRING_TTL_MS) throw new RangeError('ttl must be between 1 ms and 24 h');
    const code = newPairingCode();
    const expiresAt = this.now() + ttl;
    this.db.transaction(() => {
      this.prunePairingCodes();
      this.db
        .prepare('INSERT INTO pairing_codes (code_hash, scopes, expires_at) VALUES (?, ?, ?)')
        .run(sha256(code), scopes.join(','), expiresAt);
      this.audit('pairing_code.created', null, null, { scopes, expiresAt, ...(opts.label === undefined ? {} : { label: opts.label }) });
    }).immediate();
    return { code, expiresAt, scopes };
  }

  /**
   * Redeems a pairing code for a new device and its token. The code is
   * consumed in the same transaction that creates the device, so it works
   * once even under concurrent requests.
   */
  pair(input: { code: string; deviceName: string; platform: string }, client?: string): PairResult {
    const code = normalizePairingCode(input.code);
    if (!PAIRING_CODE_PATTERN.test(code)) return this.failPair('invalid', client);
    const hash = sha256(code);
    const now = this.now();
    return this.db.transaction((): PairResult => {
      const row = this.db
        .prepare('SELECT code_hash, scopes, expires_at, used_at FROM pairing_codes WHERE code_hash = ?')
        .get(hash) as { code_hash: Buffer; scopes: string; expires_at: number; used_at: number | null } | undefined;
      if (row === undefined || !sameHash(row.code_hash, hash)) return this.failPair('invalid', client);
      if (row.used_at !== null) return this.failPair('used', client);
      if (row.expires_at <= now) return this.failPair('expired', client);
      this.db.prepare('UPDATE pairing_codes SET used_at = ? WHERE code_hash = ?').run(now, hash);
      const scopes = parseScopes(row.scopes);
      const deviceId = `dev_${randomBytes(12).toString('base64url')}`;
      const token = newToken();
      this.db
        .prepare('INSERT INTO devices (id, name, platform, scopes, token_hash, created_at, last_seen_at) VALUES (?, ?, ?, ?, ?, ?, ?)')
        .run(deviceId, input.deviceName, input.platform, scopes.join(','), sha256(token), now, now);
      this.audit('device.paired', deviceId, deviceId, { name: input.deviceName, platform: input.platform, scopes, ...(client === undefined ? {} : { client }) });
      return { ok: true, deviceId, token, scopes };
    }).immediate();
  }

  private failPair(reason: 'invalid' | 'expired' | 'used', client: string | undefined): PairResult {
    this.audit('pair.failed', null, null, { reason, ...(client === undefined ? {} : { client }) });
    return { ok: false, reason };
  }

  /**
   * Looks a bearer token up by its hash: the current token, or the previous
   * one while its rotation grace lasts. The stored hash is compared again in
   * constant time.
   */
  authenticate(authorization: string | undefined): AuthResult {
    if (authorization === undefined || authorization === '') return { ok: false, reason: 'missing' };
    const m = /^Bearer (\S+)$/i.exec(authorization.trim());
    const token = m?.[1];
    if (token === undefined || !TOKEN_PATTERN.test(token)) return { ok: false, reason: 'malformed' };
    const hash = sha256(token);
    const now = this.now();
    const row = this.db
      .prepare(
        `SELECT * FROM devices
          WHERE token_hash = @hash
             OR (prev_token_hash = @hash AND prev_valid_until > @now)
          LIMIT 1`,
      )
      .get({ hash, now }) as DeviceRow | undefined;
    if (row === undefined) return { ok: false, reason: 'unknown' };
    const current = sameHash(row.token_hash, hash);
    const previous = !current && row.prev_token_hash !== null && sameHash(row.prev_token_hash, hash) && (row.prev_valid_until ?? 0) > now;
    if (!current && !previous) return { ok: false, reason: 'unknown' };
    if (row.revoked_at !== null) return { ok: false, reason: 'revoked' };
    if (row.last_seen_at === null || now - row.last_seen_at >= LAST_SEEN_RESOLUTION_MS) {
      this.db.prepare('UPDATE devices SET last_seen_at = ? WHERE id = ?').run(now, row.id);
    }
    return { ok: true, device: { id: row.id, scopes: new Set(parseScopes(row.scopes)), viaPreviousToken: previous } };
  }

  list(): Device[] {
    return (this.db.prepare('SELECT * FROM devices ORDER BY created_at, rowid').all() as DeviceRow[]).map(toDevice);
  }

  get(id: string): Device | undefined {
    const row = this.db.prepare('SELECT * FROM devices WHERE id = ?').get(id) as DeviceRow | undefined;
    return row === undefined ? undefined : toDevice(row);
  }

  /**
   * Revokes a device: its tokens stop working at once, and its push
   * registration and action tokens are deleted. The row stays, for the audit
   * trail and the runs it created. Returns false for an unknown device;
   * revoking a revoked device changes nothing.
   */
  revoke(id: string, actor: string | null): { found: boolean; alreadyRevoked: boolean } {
    return this.db.transaction(() => {
      const row = this.db.prepare('SELECT revoked_at FROM devices WHERE id = ?').get(id) as { revoked_at: number | null } | undefined;
      if (row === undefined) return { found: false, alreadyRevoked: false };
      if (row.revoked_at !== null) return { found: true, alreadyRevoked: true };
      this.db
        .prepare('UPDATE devices SET revoked_at = ?, prev_token_hash = NULL, prev_valid_until = NULL WHERE id = ?')
        .run(this.now(), id);
      this.db.prepare('DELETE FROM push_registrations WHERE device_id = ?').run(id);
      this.db.prepare('DELETE FROM action_tokens WHERE device_id = ?').run(id);
      this.audit('device.revoked', actor, id);
      return { found: true, alreadyRevoked: false };
    }).immediate();
  }

  /**
   * Issues a new token. The current hash moves to prev_token_hash, valid for
   * ROTATION_GRACE_MS. A rotation made with the previous token (the app lost
   * the response to its first rotation) replaces the current token but keeps
   * the grace as it is, so the grace never grows.
   */
  rotate(device: AuthedDevice): { token: string } {
    const token = newToken();
    const now = this.now();
    this.db.transaction(() => {
      if (device.viaPreviousToken) {
        this.db.prepare('UPDATE devices SET token_hash = ?, rotated_at = ? WHERE id = ? AND revoked_at IS NULL').run(sha256(token), now, device.id);
      } else {
        this.db
          .prepare(
            `UPDATE devices SET prev_token_hash = token_hash, prev_valid_until = ?, token_hash = ?, rotated_at = ?
              WHERE id = ? AND revoked_at IS NULL`,
          )
          .run(now + ROTATION_GRACE_MS, sha256(token), now, device.id);
      }
      this.audit('device.rotated', device.id, device.id, { viaPreviousToken: device.viaPreviousToken });
    }).immediate();
    return { token };
  }

  /** IDs among `ids` that are revoked (for closing streams after a CLI revoke). */
  revokedAmong(ids: readonly string[]): string[] {
    if (ids.length === 0) return [];
    const rows = this.db
      .prepare(`SELECT id FROM devices WHERE revoked_at IS NOT NULL AND id IN (${ids.map(() => '?').join(',')})`)
      .all(...ids) as { id: string }[];
    return rows.map((r) => r.id);
  }

  /** Deletes used or expired pairing codes older than a day (§3 retention). */
  prunePairingCodes(): number {
    const cutoff = this.now() - 24 * 60 * 60_000;
    return this.db
      .prepare('DELETE FROM pairing_codes WHERE (used_at IS NOT NULL AND used_at < @cutoff) OR expires_at < @cutoff')
      .run({ cutoff }).changes;
  }
}
