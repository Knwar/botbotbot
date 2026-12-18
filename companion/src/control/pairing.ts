import { HttpProblem } from '../http/errors.ts';
import { isDefault, requireBot, type ControlDeps } from './deps.ts';
import { arr, isoOf, num, obj, str, type Obj } from './json.ts';
import { INTERNAL_PLATFORMS } from './messaging.ts';

/**
 * DM pairing: when someone the bot does not know messages it on a platform
 * (Telegram, WhatsApp, ...), Hermes answers with a code and keeps a pending
 * request in the profile's pairing store (`/api/pairing?profile=<bot>`). An
 * approved user may talk to the bot from then on.
 *
 * Hermes has no event for a new request, so the watcher polls each bot's store
 * and records what it finds in `pairing_requests`: a new request is pushed to
 * the phones once and shows in Needs you. Hermes has no per-request deny
 * either; Deny is the companion's: the request leaves Needs you and is never
 * approved, and Hermes drops it when it expires (an hour).
 */

const PLATFORM = /^[a-z0-9][a-z0-9_]{0,63}$/;
const REQUEST_ID = /^[A-Za-z0-9_-]{1,128}$/;

interface Row {
  bot_id: string;
  platform: string;
  request_id: string;
  user_id: string;
  user_name: string;
  first_seen_at: number;
  last_seen_at: number;
  status: 'pending' | 'approved' | 'denied' | 'gone';
}

const rowJson = (r: Row): Record<string, unknown> => ({
  botId: r.bot_id,
  platform: r.platform,
  requestId: r.request_id,
  userId: r.user_id,
  userName: r.user_name === '' ? null : r.user_name,
  firstSeenAt: new Date(r.first_seen_at).toISOString(),
});

function pendingOf(res: Obj): { platform: string; requestId: string; userId: string; userName: string; ageMinutes: number }[] {
  return arr(res.pending)
    .map(obj)
    .map((p) => ({
      platform: str(p.platform) ?? '',
      requestId: str(p.request_id) ?? '',
      userId: str(p.user_id) ?? '',
      userName: str(p.user_name) ?? '',
      ageMinutes: num(p.age_minutes) ?? 0,
    }))
    // Legacy entries (before request IDs) cannot be approved by ID: only by the code the user relays.
    .filter((p) => PLATFORM.test(p.platform) && !INTERNAL_PLATFORMS.has(p.platform) && REQUEST_ID.test(p.requestId));
}

/** How long a Hermes without a pairing store is left alone before asking again. */
const NO_PAIRING_RETRY_MS = 30 * 60_000;

export class PairingWatcher {
  private timer: NodeJS.Timeout | null = null;
  private running: Promise<void> | null = null;
  /** Until when passes are skipped (a Hermes without a pairing store). */
  private quietUntil = 0;
  private readonly d: ControlDeps;
  private readonly intervalMs: number;

  constructor(d: ControlDeps, intervalMs = 20_000) {
    this.d = d;
    this.intervalMs = intervalMs;
  }

  start(): void {
    // Started whatever the sign-in: an existing Hermes (remote mode) is signed in to later, from the app.
    if (this.timer !== null) return;
    this.timer = setInterval(() => { void this.tick(); }, this.intervalMs);
    this.timer.unref();
    void this.tick();
  }

  stop(): void {
    if (this.timer !== null) clearInterval(this.timer);
    this.timer = null;
  }

  /** One pass over every bot's pairing store; a pass already running is joined, not doubled. */
  tick(): Promise<void> {
    if (!this.d.dashboard.configured) return Promise.resolve();
    this.running ??= this.pass().finally(() => { this.running = null; });
    return this.running;
  }

  private async pass(): Promise<void> {
    if (this.d.now() < this.quietUntil) return;
    for (const p of this.d.profiles.profiles) {
      try {
        this.record(p.botId, obj(await this.d.dashboard.get('/api/pairing', { profile: p.botId })));
      } catch (err) {
        if (err instanceof HttpProblem && err.status === 404 && err.code === 'hermes_not_found' && isDefault(p.botId)) {
          // A Hermes without DM pairing: ask again in a while, without a warning every pass.
          this.quietUntil = this.d.now() + NO_PAIRING_RETRY_MS;
          this.d.log?.info({}, 'pairing watch: this Hermes has no pairing store; checking again later');
          return;
        }
        this.d.log?.warn({ botId: p.botId, err: err instanceof Error ? err.message : String(err) }, 'pairing watch: pass failed');
      }
    }
  }

  /** Brings the bot's rows in line with what Hermes lists now; pushes and announces what is new. */
  record(botId: string, res: Obj): void {
    const { db } = this.d;
    const now = this.d.now();
    const pending = pendingOf(res);
    let changed = false;
    const fresh: string[] = [];
    for (const p of pending) {
      const known = db.prepare('SELECT status FROM pairing_requests WHERE bot_id = ? AND platform = ? AND request_id = ?').get(botId, p.platform, p.requestId) as { status: string } | undefined;
      if (known === undefined) {
        db.prepare(
          `INSERT INTO pairing_requests (bot_id, platform, request_id, user_id, user_name, first_seen_at, last_seen_at, status) VALUES (?, ?, ?, ?, ?, ?, ?, 'pending')`,
        ).run(botId, p.platform, p.requestId, p.userId.slice(0, 200), p.userName.slice(0, 200), now - p.ageMinutes * 60_000, now);
        fresh.push(p.requestId);
        changed = true;
      } else {
        db.prepare('UPDATE pairing_requests SET last_seen_at = ? WHERE bot_id = ? AND platform = ? AND request_id = ?').run(now, botId, p.platform, p.requestId);
      }
    }
    // Pending here but no longer in Hermes: expired, or approved from somewhere else.
    const listed = new Set(pending.map((p) => `${p.platform}\u0000${p.requestId}`));
    const open = db.prepare("SELECT platform, request_id FROM pairing_requests WHERE bot_id = ? AND status = 'pending'").all(botId) as { platform: string; request_id: string }[];
    for (const o of open) {
      if (listed.has(`${o.platform}\u0000${o.request_id}`)) continue;
      db.prepare("UPDATE pairing_requests SET status = 'gone', closed_at = ? WHERE bot_id = ? AND platform = ? AND request_id = ?").run(now, botId, o.platform, o.request_id);
      changed = true;
    }
    // Long-closed rows are of no use: Hermes's requests live an hour.
    db.prepare("DELETE FROM pairing_requests WHERE status != 'pending' AND closed_at IS NOT NULL AND closed_at < ?").run(now - 7 * 24 * 60 * 60 * 1000);
    if (changed) this.d.bus.publish('pairing.changed', botId, null, {});
    if (fresh.length > 0) {
      this.d.push.notifyPairing(botId).catch((err: unknown) => {
        this.d.log?.warn({ botId, err: err instanceof Error ? err.message : String(err) }, 'pairing push failed');
      });
    }
  }

  /** Every bot's requests waiting on the user (Needs you), newest first. */
  open(): Record<string, unknown>[] {
    const known = new Set(this.d.profiles.profiles.map((p) => p.botId));
    const rows = this.d.db.prepare("SELECT * FROM pairing_requests WHERE status = 'pending' ORDER BY first_seen_at DESC").all() as Row[];
    return rows.filter((r) => known.has(r.bot_id)).map(rowJson);
  }

  close(botId: string, platform: string, requestId: string, status: 'approved' | 'denied' | 'gone', deviceId: string | null): void {
    const now = this.d.now();
    this.d.db
      .prepare(
        `INSERT INTO pairing_requests (bot_id, platform, request_id, user_id, user_name, first_seen_at, last_seen_at, status, closed_at, closed_by_device)
         VALUES (?, ?, ?, '', '', ?, ?, ?, ?, ?)
         ON CONFLICT (bot_id, platform, request_id) DO UPDATE SET status = excluded.status, closed_at = excluded.closed_at, closed_by_device = excluded.closed_by_device`,
      )
      .run(botId, platform, requestId, now, now, status, now, deviceId);
    this.d.bus.publish('pairing.changed', botId, null, {});
  }

  /** Requests the user denied in the app (Hermes still lists them until they expire). */
  denied(botId: string): Set<string> {
    const rows = this.d.db.prepare("SELECT platform, request_id FROM pairing_requests WHERE bot_id = ? AND status = 'denied'").all(botId) as { platform: string; request_id: string }[];
    return new Set(rows.map((r) => `${r.platform}\u0000${r.request_id}`));
  }
}

function checkPair(platform: string, id: string, what: string): void {
  if (!PLATFORM.test(platform)) throw new HttpProblem(400, 'validation_failed', 'not a platform');
  if (id.trim() === '' || id.length > 200) throw new HttpProblem(400, 'validation_failed', `not a ${what}`);
}

/** `GET /bots/{id}/messaging/access`: who asked and who may talk to the bot. */
export async function getAccess(d: ControlDeps, w: PairingWatcher, botId: string): Promise<Record<string, unknown>> {
  requireBot(d, botId);
  const res = obj(await d.dashboard.get('/api/pairing', { profile: botId }));
  w.record(botId, res);
  const denied = w.denied(botId);
  const now = d.now();
  return {
    pending: pendingOf(res)
      .filter((p) => !denied.has(`${p.platform}\u0000${p.requestId}`))
      .map((p) => ({
        botId,
        platform: p.platform,
        requestId: p.requestId,
        userId: p.userId,
        userName: p.userName === '' ? null : p.userName,
        firstSeenAt: new Date(now - p.ageMinutes * 60_000).toISOString(),
      })),
    approved: arr(res.approved)
      .map(obj)
      .map((u) => ({ platform: str(u.platform) ?? '', userId: str(u.user_id) ?? '', userName: str(u.user_name) || null, approvedAt: isoOf(u.approved_at) }))
      .filter((u) => u.platform !== '' && u.userId !== '' && !INTERNAL_PLATFORMS.has(u.platform)),
  };
}

export async function approve(d: ControlDeps, w: PairingWatcher, botId: string, platform: string, requestId: string, deviceId: string | null): Promise<void> {
  requireBot(d, botId);
  checkPair(platform, requestId, 'request');
  if (!REQUEST_ID.test(requestId)) throw new HttpProblem(400, 'validation_failed', 'not a request');
  try {
    await d.dashboard.post('/api/pairing/approve', { profile: botId, body: { platform, request_id: requestId, profile: botId } });
  } catch (err) {
    if (err instanceof HttpProblem && err.status === 404) {
      w.close(botId, platform, requestId, 'gone', null);
      throw new HttpProblem(410, 'expired', 'this request has expired; ask them to message the bot again');
    }
    throw err;
  }
  w.close(botId, platform, requestId, 'approved', deviceId);
  d.log?.info({ botId, platform, deviceId }, 'pairing approved');
}

export function deny(d: ControlDeps, w: PairingWatcher, botId: string, platform: string, requestId: string, deviceId: string | null): void {
  requireBot(d, botId);
  checkPair(platform, requestId, 'request');
  if (!REQUEST_ID.test(requestId)) throw new HttpProblem(400, 'validation_failed', 'not a request');
  w.close(botId, platform, requestId, 'denied', deviceId);
}

export async function revoke(d: ControlDeps, botId: string, platform: string, userId: string): Promise<void> {
  requireBot(d, botId);
  checkPair(platform, userId, 'user');
  await d.dashboard.post('/api/pairing/revoke', { profile: botId, body: { platform, user_id: userId, profile: botId } });
  d.bus.publish('pairing.changed', botId, null, {});
}
