import { encryptWebPush, type WebPushKeys } from './webpush.ts';

/** Where a push goes: a row of `push_registrations` (§3). */
export interface PushRegistration {
  deviceId: string;
  provider: 'unifiedpush';
  /** The endpoint as the phone gave it (the ntfy server as phones reach it). */
  endpoint: string;
  webpushKeys: WebPushKeys | null;
}

export type PushKindName = 'approval' | 'clarify' | 'failure' | 'message' | 'task' | 'pairing' | 'test';

export interface PushAction {
  label: string;
  choice: 'once' | 'deny';
  token: string;
}

/**
 * What the phone receives (spec §7, `PushPayload` in the contract). It is
 * the lock-screen text and nothing else: no command, no question, no error.
 * The details are fetched from the companion once the app is opened.
 */
export interface PushPayload {
  v: 1;
  msgId: string;
  kind: PushKindName;
  botId: string;
  inboxItemId: string | null;
  runId: string | null;
  /** ISO 8601; when the item stops being answerable. */
  expiresAt: string | null;
  /** The generic lock-screen line: it never includes a command. */
  preview: string;
  actions?: PushAction[];
  /** On `message`: the message's ID, which the app fetches with GET /messages. */
  messageId?: number;
  /** On `task`: the task (Hermes job) whose run has news; the app opens its thread. */
  taskId?: string;
}

export const MAX_PAYLOAD_BYTES = 3072;

/** The fixed lock-screen lines, by kind. Nothing from the item goes in. */
export const PREVIEWS: Readonly<Record<PushKindName, string>> = {
  approval: 'Needs your approval',
  clarify: 'Has a question for you',
  failure: 'A task did not finish',
  message: 'Sent you a message',
  task: 'A task has news',
  pairing: 'Someone asked to talk to your bot',
  test: 'Test notification',
};

export type PushPriority = 'high' | 'default';

export class PushError extends Error {
  override name = 'PushError';
  /** `unsupported`; `rejected` (the server said no); `unreachable`; `too_large`. */
  readonly reason: 'unsupported' | 'rejected' | 'unreachable' | 'too_large';
  constructor(reason: PushError['reason'], message: string, opts: { cause?: unknown } = {}) {
    super(message, opts.cause === undefined ? undefined : { cause: opts.cause });
    this.reason = reason;
  }
}

export interface PushProvider {
  send(reg: PushRegistration, payload: PushPayload, priority: PushPriority): Promise<void>;
}

/** Phase 1.5 (store flavour): not available yet. */
export class StorePushProvider implements PushProvider {
  send(): Promise<void> {
    return Promise.reject(new PushError('unsupported', 'push through the app stores is not available'));
  }
}

export interface UnifiedPushOptions {
  /** ntfy on the internal network, e.g. `http://ntfy:80`. */
  ntfyUrl: string;
  /** Password of the write-only `companion` ntfy user; null: no authorization header. */
  password: string | null;
  fetch?: typeof fetch;
  timeoutMs?: number;
}

/** A UnifiedPush endpoint is a topic like `/up<random>`. */
export const TOPIC_PATH = /^\/up[A-Za-z0-9_-]{1,128}$/;

/**
 * The endpoint's topic path, or null when it is not one. The caller has
 * already checked the host: only the path is trusted from here on. The ntfy
 * Android app hands out endpoints as `/up<random>?up=1`; that one query is
 * allowed and dropped, any other is refused.
 */
export function topicPath(endpoint: string): string | null {
  try {
    const u = new URL(endpoint);
    return TOPIC_PATH.test(u.pathname) && (u.search === '' || u.search === '?up=1') && u.hash === '' ? u.pathname : null;
  } catch {
    return null;
  }
}

/**
 * UnifiedPush through the user's own ntfy: an HTTP POST to the device's topic
 * on the internal ntfy URL (the registered public host is never contacted).
 * The body is WebPush-encrypted (RFC 8291) when the app registered keys,
 * plain JSON otherwise.
 */
export class UnifiedPushProvider implements PushProvider {
  private readonly base: URL;
  private readonly authorization: string | null;
  private readonly doFetch: typeof fetch;
  private readonly timeoutMs: number;

  constructor(opts: UnifiedPushOptions) {
    this.base = new URL(opts.ntfyUrl);
    this.authorization = opts.password === null ? null : `Basic ${Buffer.from(`companion:${opts.password}`).toString('base64')}`;
    this.doFetch = opts.fetch ?? fetch;
    this.timeoutMs = opts.timeoutMs ?? 5000;
  }

  async send(reg: PushRegistration, payload: PushPayload, priority: PushPriority): Promise<void> {
    const json = Buffer.from(JSON.stringify(payload), 'utf8');
    if (json.length > MAX_PAYLOAD_BYTES) throw new PushError('too_large', `push payload is ${String(json.length)} bytes (max ${String(MAX_PAYLOAD_BYTES)})`);
    const path = topicPath(reg.endpoint);
    if (path === null) throw new PushError('rejected', 'the registered endpoint is not an ntfy topic');
    const url = new URL(path, this.base);

    const headers: Record<string, string> = {
      priority: priority === 'high' ? 'high' : 'default',
      // The topic is the only routing; cache it so an offline phone gets it later (ntfy cache-duration).
      'content-type': reg.webpushKeys === null ? 'application/json' : 'application/octet-stream',
    };
    if (this.authorization !== null) headers.authorization = this.authorization;
    let body: Buffer = json;
    if (reg.webpushKeys !== null) {
      body = encryptWebPush(json, reg.webpushKeys);
      headers['content-encoding'] = 'aes128gcm';
    }

    let res: Response;
    try {
      res = await this.doFetch(url, { method: 'POST', headers, body: new Uint8Array(body), signal: AbortSignal.timeout(this.timeoutMs), redirect: 'error' });
    } catch (err) {
      throw new PushError('unreachable', 'ntfy did not answer', { cause: err });
    }
    // Drain so the connection is reusable.
    await res.arrayBuffer().catch(() => undefined);
    if (!res.ok) throw new PushError(res.status >= 500 ? 'unreachable' : 'rejected', `ntfy answered ${String(res.status)}`);
  }
}
