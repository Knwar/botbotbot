/**
 * Posting to a phone's UnifiedPush endpoint on the user's ntfy.
 *
 * Only endpoints on the configured ntfy, with a `/up…` topic path, are taken
 * (otherwise the relay would post wherever a caller asks). The post goes to
 * the same topic on the relay's own ntfy address, with the relay's ntfy login.
 */
export const TOPIC_PATH = /^\/up[A-Za-z0-9_-]{1,128}$/;

/** The endpoint in a normal form, or null when it is not a topic on our ntfy. */
export function checkEndpoint(raw: unknown, publicUrl: URL): string | null {
  if (typeof raw !== 'string' || raw.length > 512) return null;
  let u: URL;
  try {
    u = new URL(raw);
  } catch {
    return null;
  }
  if (u.origin !== publicUrl.origin || u.username !== '' || u.password !== '' || u.hash !== '') return null;
  // The ntfy app hands out `/up<random>?up=1`; that one query is allowed.
  if (!TOPIC_PATH.test(u.pathname) || (u.search !== '' && u.search !== '?up=1')) return null;
  return u.origin + u.pathname + u.search;
}

/** sent: ntfy took it. gone: the topic no longer exists (404, 410). failed: anything else. */
export type Outcome = 'sent' | 'gone' | 'failed';

export interface Forwarder {
  post(endpoint: string, text: string): Promise<{ outcome: Outcome; status: number | null }>;
}

export function ntfyForwarder(opts: { ntfyUrl: URL; auth: string | null; timeoutMs: number }): Forwarder {
  return {
    async post(endpoint, text) {
      const u = new URL(endpoint);
      const target = new URL(u.pathname + u.search, opts.ntfyUrl);
      const headers: Record<string, string> = { 'content-type': 'application/json' };
      if (opts.auth !== null) headers.authorization = opts.auth;
      let res: Response;
      try {
        res = await fetch(target, { method: 'POST', headers, body: text, redirect: 'error', signal: AbortSignal.timeout(opts.timeoutMs) });
      } catch {
        return { outcome: 'failed', status: null };
      }
      await res.arrayBuffer().catch(() => undefined);
      if (res.ok) return { outcome: 'sent', status: res.status };
      return { outcome: res.status === 404 || res.status === 410 ? 'gone' : 'failed', status: res.status };
    },
  };
}
