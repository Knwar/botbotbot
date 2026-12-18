import { randomUUID } from 'node:crypto';
import type { Logger } from 'pino';
import type { Db } from '../db/db.ts';
import { parseScopes, type Clock } from '../devices/devices.ts';
import { decide, decideMessage, decidePairing, type PolicyDevice, type PolicyEvent, type PushIntent } from '../policy/decide.ts';
import { PREVIEWS, PushError, topicPath, type PushAction, type PushPayload, type PushProvider, type PushRegistration } from './provider.ts';
import { parseKeys, type WebPushKeys } from './webpush.ts';
import type { ActionTokenStore } from './tokens.ts';

export class RegistrationError extends Error {
  override name = 'RegistrationError';
  readonly code: 'push_not_configured' | 'invalid_endpoint' | 'invalid_webpush_keys';
  constructor(code: RegistrationError['code'], message: string) {
    super(message);
    this.code = code;
  }
}

export interface RegistrationInput {
  provider: 'unifiedpush' | 'none';
  endpoint?: string | undefined;
  webpushKeys?: WebPushKeys | undefined;
}

export interface PushServiceDeps {
  db: Db;
  provider: PushProvider;
  tokens: ActionTokenStore;
  /** The ntfy server as phones reach it; a registered endpoint must be on its host (SSRF guard). */
  ntfyPublicUrl: string | null;
  now?: Clock;
  log?: Pick<Logger, 'info' | 'warn'>;
}

interface RegRow {
  device_id: string;
  endpoint: string | null;
  webpush_keys: string | null;
}

/**
 * Registrations, the push log and the sender: turns the policy's intents into
 * pushes. Sending never throws into the caller: a failed push is logged and
 * the inbox item is still there in the app.
 */
export class PushService {
  private readonly deps: PushServiceDeps;
  private readonly now: Clock;
  private readonly publicHost: string | null;

  constructor(deps: PushServiceDeps) {
    this.deps = deps;
    this.now = deps.now ?? Date.now;
    this.publicHost = deps.ntfyPublicUrl === null ? null : new URL(deps.ntfyPublicUrl).host;
  }

  /** Stores (or with `none`, removes) a device's registration. Throws RegistrationError. */
  register(deviceId: string, input: RegistrationInput): void {
    const { db } = this.deps;
    if (input.provider === 'none') {
      db.prepare('DELETE FROM push_registrations WHERE device_id = ?').run(deviceId);
      return;
    }
    if (this.publicHost === null) throw new RegistrationError('push_not_configured', 'this server has no ntfy URL configured (NTFY_PUBLIC_URL)');
    let host: string;
    try {
      host = new URL(input.endpoint ?? '').host;
    } catch {
      throw new RegistrationError('invalid_endpoint', 'endpoint is not a URL');
    }
    // The SSRF guard: only the user's own ntfy host, and only a topic path.
    if (host !== this.publicHost) throw new RegistrationError('invalid_endpoint', 'endpoint must be on the configured ntfy server');
    if (topicPath(input.endpoint ?? '') === null) throw new RegistrationError('invalid_endpoint', 'endpoint must be an ntfy topic (/up…)');
    if (input.webpushKeys !== undefined) {
      try {
        parseKeys(input.webpushKeys);
      } catch (err) {
        throw new RegistrationError('invalid_webpush_keys', err instanceof Error ? err.message : 'invalid keys');
      }
    }
    db.prepare(
      `INSERT INTO push_registrations (device_id, provider, endpoint, webpush_keys, updated_at) VALUES (?, 'unifiedpush', ?, ?, ?)
       ON CONFLICT(device_id) DO UPDATE SET provider = excluded.provider, endpoint = excluded.endpoint,
         webpush_keys = excluded.webpush_keys, updated_at = excluded.updated_at`,
    ).run(deviceId, input.endpoint ?? null, input.webpushKeys === undefined ? null : JSON.stringify(input.webpushKeys), this.now());
  }

  registrationOf(deviceId: string): PushRegistration | null {
    const row = this.deps.db
      .prepare("SELECT device_id, endpoint, webpush_keys FROM push_registrations WHERE device_id = ? AND provider = 'unifiedpush' AND endpoint IS NOT NULL")
      .get(deviceId) as RegRow | undefined;
    return row === undefined ? null : toRegistration(row);
  }

  /** Records that the phone showed a push: the latency metric. Idempotent. */
  ack(deviceId: string, msgId: string): boolean {
    const res = this.deps.db
      .prepare('UPDATE push_log SET acked_at = COALESCE(acked_at, ?) WHERE msg_id = ? AND device_id = ?')
      .run(this.now(), msgId, deviceId);
    return res.changes > 0;
  }

  /** Sends a test push to one device. Throws PushError when it cannot be delivered. */
  async sendTest(deviceId: string): Promise<string> {
    const reg = this.registrationOf(deviceId);
    if (reg === null) throw new PushError('rejected', 'this device has no push registration');
    const payload = this.payload({ kind: 'test', botId: '', inboxItemId: null, runId: null, expiresAt: null });
    await this.deliver(reg, payload, 'default', null);
    return payload.msgId;
  }

  /**
   * The policy decides, then each intent is sent: approvals with a pair of
   * single-use tokens. Returns the intents it tried (for tests and logs).
   */
  async notify(event: PolicyEvent): Promise<PushIntent[]> {
    const intents = decide(event, this.devicesFor(event), this.now());
    await Promise.all(intents.map((i) => this.send(i, event)));
    return intents;
  }

  /**
   * A message Hermes sent on its own arrived: one default-priority push to
   * each device that may chat. Returns the devices it tried.
   */
  async notifyMessage(botId: string, messageId: number): Promise<string[]> {
    const ids = decideMessage(this.devicesFor({ kind: 'message.created', inboxItemId: null, botId, runId: null, answerable: false, expiresAt: null }));
    await Promise.all(
      ids.map(async (deviceId) => {
        const reg = this.registrationOf(deviceId);
        if (reg === null) return;
        const payload = { ...this.payload({ kind: 'message', botId, inboxItemId: null, runId: null, expiresAt: null }), messageId };
        try {
          await this.deliver(reg, payload, 'default', null);
        } catch (err) {
          this.deps.log?.warn({ deviceId, messageId, err: err instanceof Error ? err.message : String(err) }, 'push failed');
        }
      }),
    );
    return ids;
  }

  /**
   * A task's run has news (a result worth a look, or a failure): one push to
   * each device that may chat, like a message. `failed` uses the failure line.
   */
  async notifyTask(botId: string, taskId: string, failed: boolean): Promise<string[]> {
    const ids = decideMessage(this.devicesFor({ kind: 'message.created', inboxItemId: null, botId, runId: null, answerable: false, expiresAt: null }));
    await Promise.all(
      ids.map(async (deviceId) => {
        const reg = this.registrationOf(deviceId);
        if (reg === null) return;
        const payload = { ...this.payload({ kind: failed ? 'failure' : 'task', botId, inboxItemId: null, runId: null, expiresAt: null }), taskId };
        try {
          await this.deliver(reg, payload, 'default', null);
        } catch (err) {
          this.deps.log?.warn({ deviceId, taskId, err: err instanceof Error ? err.message : String(err) }, 'push failed');
        }
      }),
    );
    return ids;
  }

  /**
   * Someone asked to talk to a bot on a messaging platform: one push to each
   * device that may approve. The lock screen says only that; the app shows
   * who in Needs you.
   */
  async notifyPairing(botId: string): Promise<string[]> {
    const ids = decidePairing(this.devicesFor({ kind: 'pairing.requested', inboxItemId: null, botId, runId: null, answerable: true, expiresAt: null }));
    await Promise.all(
      ids.map(async (deviceId) => {
        const reg = this.registrationOf(deviceId);
        if (reg === null) return;
        const payload = this.payload({ kind: 'pairing', botId, inboxItemId: null, runId: null, expiresAt: null });
        try {
          await this.deliver(reg, payload, 'high', null);
        } catch (err) {
          this.deps.log?.warn({ deviceId, botId, err: err instanceof Error ? err.message : String(err) }, 'push failed');
        }
      }),
    );
    return ids;
  }

  private async send(intent: PushIntent, event: PolicyEvent): Promise<void> {
    const reg = this.registrationOf(intent.deviceId);
    if (reg === null) return;
    // devicesFor read the log before the awaits of other sends; look again.
    // No await lies between this check and deliver()'s insert.
    const dup = this.deps.db.prepare('SELECT 1 FROM push_log WHERE device_id = ? AND inbox_item_id = ?').get(intent.deviceId, intent.inboxItemId);
    if (dup !== undefined) return;
    const actions: PushAction[] | undefined = intent.actions
      ? this.deps.tokens
          .issue(intent.deviceId, intent.inboxItemId, event.expiresAt)
          .map((t) => ({ label: t.choice === 'once' ? 'Allow once' : 'Deny', choice: t.choice, token: t.token }))
      : undefined;
    const payload = this.payload({ kind: intent.kind, botId: event.botId, inboxItemId: intent.inboxItemId, runId: event.runId, expiresAt: event.expiresAt, actions });
    try {
      await this.deliver(reg, payload, intent.priority, intent.inboxItemId);
    } catch (err) {
      this.deps.log?.warn({ deviceId: intent.deviceId, inboxItemId: intent.inboxItemId, err: err instanceof Error ? err.message : String(err) }, 'push failed');
    }
  }

  /**
   * Logs first, so a push is never sent twice for one item and device even
   * when two events race (push_log's key is the message ID; the unique check
   * is the SELECT in devicesFor plus this single-threaded sender).
   */
  private async deliver(reg: PushRegistration, payload: PushPayload, priority: 'high' | 'default', itemId: string | null): Promise<void> {
    this.deps.db
      .prepare('INSERT INTO push_log (msg_id, device_id, inbox_item_id, sent_at) VALUES (?, ?, ?, ?)')
      .run(payload.msgId, reg.deviceId, itemId, this.now());
    try {
      await this.deps.provider.send(reg, payload, priority);
    } catch (err) {
      // Not delivered: the item may be pushed again.
      this.deps.db.prepare('DELETE FROM push_log WHERE msg_id = ?').run(payload.msgId);
      throw err;
    }
  }

  private payload(p: {
    kind: PushPayload['kind'];
    botId: string;
    inboxItemId: string | null;
    runId: string | null;
    expiresAt: number | null;
    actions?: PushAction[] | undefined;
  }): PushPayload {
    return {
      v: 1,
      msgId: randomUUID(),
      kind: p.kind,
      botId: p.botId,
      inboxItemId: p.inboxItemId,
      runId: p.runId,
      expiresAt: p.expiresAt === null ? null : new Date(p.expiresAt).toISOString(),
      preview: PREVIEWS[p.kind],
      ...(p.actions === undefined ? {} : { actions: p.actions }),
    };
  }

  private devicesFor(event: PolicyEvent): PolicyDevice[] {
    const rows = this.deps.db
      .prepare(
        `SELECT d.id, d.scopes, d.revoked_at,
                EXISTS (SELECT 1 FROM push_registrations r WHERE r.device_id = d.id AND r.provider = 'unifiedpush' AND r.endpoint IS NOT NULL) AS has_push,
                EXISTS (SELECT 1 FROM push_log l WHERE l.device_id = d.id AND l.inbox_item_id = ?) AS pushed
           FROM devices d`,
      )
      .all(event.inboxItemId) as { id: string; scopes: string; revoked_at: number | null; has_push: number; pushed: number }[];
    return rows.map((r) => ({
      id: r.id,
      scopes: parseScopes(r.scopes),
      revoked: r.revoked_at !== null,
      hasPush: r.has_push === 1,
      alreadyPushed: r.pushed === 1,
    }));
  }
}

function toRegistration(r: RegRow): PushRegistration {
  return {
    deviceId: r.device_id,
    provider: 'unifiedpush',
    endpoint: r.endpoint ?? '',
    webpushKeys: r.webpush_keys === null ? null : (JSON.parse(r.webpush_keys) as WebPushKeys),
  };
}
