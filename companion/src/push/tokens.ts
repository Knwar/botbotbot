import { randomBytes } from 'node:crypto';
import { sha256 } from '../auth/secrets.ts';
import type { Db } from '../db/db.ts';
import type { Clock } from '../devices/devices.ts';

/** Action tokens (spec §7): single-use credentials for the buttons on a push. */

export type ActionChoice = 'once' | 'deny';
/** "Always allow" is never offered on a notification. */
export const ACTION_CHOICES: readonly ActionChoice[] = ['once', 'deny'];

/** Longest life of a token, whatever the item's own expiry. */
export const MAX_TOKEN_TTL_MS = 15 * 60_000;

/** 32 random bytes, base64url (43 chars). */
export const ACTION_TOKEN_PATTERN = /^[A-Za-z0-9_-]{43}$/;

export interface IssuedToken {
  choice: ActionChoice;
  token: string;
}

export type ClaimResult =
  | { ok: true; deviceId: string; inboxItemId: string; choice: ActionChoice; claimedAt: number }
  /** No such token, or its device is revoked. */
  | { ok: false; reason: 'unknown' | 'used' | 'expired' };

interface TokenRow {
  device_id: string;
  inbox_item_id: string;
  choice: ActionChoice;
  expires_at: number;
  used_at: number | null;
  revoked_at: number | null;
}

export class ActionTokenStore {
  private readonly db: Db;
  private readonly now: Clock;

  constructor(db: Db, now: Clock = Date.now) {
    this.db = db;
    this.now = now;
  }

  /**
   * One token per choice for a (device, item). Valid until the earlier of the
   * item's expiry and now + 15 min. Only the SHA-256 is stored.
   */
  issue(deviceId: string, inboxItemId: string, itemExpiresAt: number | null): IssuedToken[] {
    const now = this.now();
    const expiresAt = Math.min(now + MAX_TOKEN_TTL_MS, itemExpiresAt ?? Infinity);
    const insert = this.db.prepare('INSERT INTO action_tokens (token_hash, device_id, inbox_item_id, choice, expires_at) VALUES (?, ?, ?, ?, ?)');
    return this.db.transaction(() =>
      ACTION_CHOICES.map((choice) => {
        const token = randomBytes(32).toString('base64url');
        insert.run(sha256(token), deviceId, inboxItemId, choice, expiresAt);
        return { choice, token };
      }),
    )();
  }

  /**
   * Spends a token, atomically: the first caller wins, and its sibling (the
   * other choice for the same device and item) is spent with it. An expired
   * token is never spent.
   */
  claim(token: string): ClaimResult {
    const hash = sha256(token);
    const now = this.now();
    return this.db
      .transaction((): ClaimResult => {
        const row = this.db
          .prepare(
            `SELECT t.device_id, t.inbox_item_id, t.choice, t.expires_at, t.used_at, d.revoked_at
               FROM action_tokens t JOIN devices d ON d.id = t.device_id WHERE t.token_hash = ?`,
          )
          .get(hash) as TokenRow | undefined;
        if (row === undefined || row.revoked_at !== null) return { ok: false, reason: 'unknown' };
        if (row.used_at !== null) return { ok: false, reason: 'used' };
        if (row.expires_at <= now) return { ok: false, reason: 'expired' };
        this.db
          .prepare('UPDATE action_tokens SET used_at = ? WHERE device_id = ? AND inbox_item_id = ? AND used_at IS NULL')
          .run(now, row.device_id, row.inbox_item_id);
        return { ok: true, deviceId: row.device_id, inboxItemId: row.inbox_item_id, choice: row.choice, claimedAt: now };
      })
      .immediate();
  }

  /**
   * Gives a claimed pair back after a failure that changed nothing (Hermes or
   * the resolver was unreachable), so the user can press again. Only when the
   * pair was claimed by this call (`claimedAt` = its time).
   */
  release(deviceId: string, inboxItemId: string, claimedAt: number): void {
    this.db.prepare('UPDATE action_tokens SET used_at = NULL WHERE device_id = ? AND inbox_item_id = ? AND used_at = ?').run(deviceId, inboxItemId, claimedAt);
  }

  /** The item is answered (by anyone): no token for it works any more. */
  spendAll(inboxItemId: string): void {
    this.db.prepare('UPDATE action_tokens SET used_at = ? WHERE inbox_item_id = ? AND used_at IS NULL').run(this.now(), inboxItemId);
  }

  /** Deletes tokens past their expiry (housekeeping). */
  prune(): number {
    return this.db.prepare('DELETE FROM action_tokens WHERE expires_at < ?').run(this.now() - MAX_TOKEN_TTL_MS).changes;
  }
}
