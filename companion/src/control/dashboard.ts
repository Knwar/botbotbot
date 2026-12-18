import { HttpProblem } from '../http/errors.ts';

/**
 * A client for Hermes's dashboard API (the management side of Hermes: profiles,
 * cron, config, keys, skills). It runs in the hermes container (`HERMES_DASHBOARD=1`)
 * and takes `Authorization: Bearer HERMES_DASHBOARD_SESSION_TOKEN`.
 *
 * Every call names its profile (`?profile=`): destructive routes refuse a call
 * without one on a multi-profile host. Hermes's answers can hold secrets
 * (expanded `${VAR}`s, `redacted_value`, `token_preview`), so callers turn them
 * into the contract's own shapes and never pass a body through as it is.
 */
export interface DashboardOptions {
  url: string | null;
  token: string | null;
  /** Per-request timeout (default 20 s). */
  timeoutMs?: number;
  fetch?: typeof fetch;
}

export interface CallOptions {
  /** The profile (bot id) the call is for; `default` for the root profile. */
  profile?: string | undefined;
  query?: Record<string, string | number | boolean | undefined>;
  body?: unknown;
  /** A multipart body instead of JSON (file uploads). */
  form?: FormData;
  timeoutMs?: number;
}

export class DashboardClient {
  private readonly url: string | null;
  private readonly token: string | null;
  private readonly timeoutMs: number;
  private readonly fetchImpl: typeof fetch;

  constructor(opts: DashboardOptions) {
    this.url = opts.url;
    this.token = opts.token;
    this.timeoutMs = opts.timeoutMs ?? 20_000;
    this.fetchImpl = opts.fetch ?? fetch;
  }

  get configured(): boolean {
    return this.url !== null && this.token !== null;
  }

  /** The dashboard's base URL as a WebSocket origin, with the token (rooms). */
  wsUrl(path: string): string {
    const { url, token } = this.require();
    const u = new URL(path, `${url}/`);
    u.protocol = u.protocol === 'https:' ? 'wss:' : 'ws:';
    u.searchParams.set('token', token);
    return u.toString();
  }

  private require(): { url: string; token: string } {
    if (this.url === null || this.token === null) {
      throw new HttpProblem(503, 'dashboard_not_configured', 'Hermes management is not set up on this machine (HERMES_DASHBOARD_URL and HERMES_DASHBOARD_TOKEN)');
    }
    return { url: this.url, token: this.token };
  }

  get<T = unknown>(path: string, opts: CallOptions = {}): Promise<T> {
    return this.call<T>('GET', path, opts);
  }
  post<T = unknown>(path: string, opts: CallOptions = {}): Promise<T> {
    return this.call<T>('POST', path, opts);
  }
  put<T = unknown>(path: string, opts: CallOptions = {}): Promise<T> {
    return this.call<T>('PUT', path, opts);
  }
  patch<T = unknown>(path: string, opts: CallOptions = {}): Promise<T> {
    return this.call<T>('PATCH', path, opts);
  }
  delete<T = unknown>(path: string, opts: CallOptions = {}): Promise<T> {
    return this.call<T>('DELETE', path, opts);
  }

  async call<T>(method: string, path: string, opts: CallOptions = {}): Promise<T> {
    const { url, token } = this.require();
    const target = new URL(path, `${url}/`);
    if (opts.profile !== undefined) target.searchParams.set('profile', opts.profile);
    for (const [k, v] of Object.entries(opts.query ?? {})) if (v !== undefined) target.searchParams.set(k, String(v));
    const init: RequestInit = {
      method,
      headers: {
        authorization: `Bearer ${token}`,
        accept: 'application/json',
        // A FormData body sets its own multipart content type (with the boundary).
        ...(opts.body === undefined || opts.form !== undefined ? {} : { 'content-type': 'application/json' }),
      },
      ...(opts.form !== undefined ? { body: opts.form } : opts.body === undefined ? {} : { body: JSON.stringify(opts.body) }),
    };
    // The dashboard slot can be restarted by its supervisor: one retry when it refuses the connection.
    let res: Response;
    try {
      res = await this.once(target, init, opts.timeoutMs);
    } catch (err) {
      if (!refused(err)) throw unavailable(err);
      await new Promise((r) => setTimeout(r, 500));
      try {
        res = await this.once(target, init, opts.timeoutMs);
      } catch (err2) {
        throw unavailable(err2);
      }
    }
    const text = await res.text();
    let body: unknown = null;
    if (text !== '') {
      try {
        body = JSON.parse(text);
      } catch {
        body = text;
      }
    }
    if (res.ok) return body as T;
    throw rejected(res.status, body);
  }

  private async once(target: URL, init: RequestInit, timeoutMs?: number): Promise<Response> {
    return this.fetchImpl(target, { ...init, signal: AbortSignal.timeout(timeoutMs ?? this.timeoutMs) });
  }
}

function refused(err: unknown): boolean {
  const cause = (err as { cause?: { code?: unknown } }).cause;
  return cause?.code === 'ECONNREFUSED' || cause?.code === 'ECONNRESET';
}

function unavailable(err: unknown): HttpProblem {
  const timeout = (err as { name?: unknown }).name === 'TimeoutError';
  return new HttpProblem(502, 'hermes_unavailable', timeout ? 'Hermes did not answer in time' : 'Hermes cannot be reached', { cause: err, retryAfter: 10 });
}

/** Hermes's own reason, without anything that looks like a secret. */
export function hermesDetail(body: unknown): string | undefined {
  const raw =
    typeof body === 'string'
      ? body
      : typeof body === 'object' && body !== null
        ? (body as { detail?: unknown; error?: unknown; message?: unknown }).detail ??
          (body as { error?: unknown }).error ??
          (body as { message?: unknown }).message
        : undefined;
  const text = typeof raw === 'string' ? raw : raw === undefined ? undefined : JSON.stringify(raw);
  if (text === undefined) return undefined;
  return text.replace(/(sk-|key-|Bearer\s+)[A-Za-z0-9._-]{6,}/g, '$1…').slice(0, 500);
}

function rejected(status: number, body: unknown): HttpProblem {
  const detail = hermesDetail(body);
  if (status === 401 || status === 403) return new HttpProblem(502, 'hermes_auth_failed', 'Hermes refused the companion\'s management token (HERMES_DASHBOARD_TOKEN)');
  if (status === 404) return new HttpProblem(404, 'hermes_not_found', detail ?? 'Hermes has no such item');
  if (status === 409) return new HttpProblem(409, 'hermes_conflict', detail ?? 'Hermes refused: the item is busy');
  if (status === 410) return new HttpProblem(410, 'expired', detail ?? 'Hermes no longer has this item');
  if (status === 503) return new HttpProblem(503, 'hermes_busy', detail ?? 'Hermes is busy; try again', { retryAfter: 5 });
  if (status >= 400 && status < 500) return new HttpProblem(400, 'hermes_rejected', detail ?? 'Hermes refused the request');
  return new HttpProblem(502, 'hermes_error', detail ?? `Hermes answered ${String(status)}`);
}
