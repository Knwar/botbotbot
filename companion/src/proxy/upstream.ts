import type { IncomingHttpHeaders } from 'node:http';
import { Agent, request, type Dispatcher } from 'undici';
import type { FastifyRequest } from 'fastify';
import type { ProfileStore } from '../hermes/profiles.ts';
import { HttpProblem } from '../http/errors.ts';

/**
 * Calls to Hermes for the proxy (spec §5): the bot's profile key replaces the
 * client's credentials, and only an allowlist of headers goes either way.
 */

/** Request headers forwarded from the client (Authorization and Cookie never are). */
const FORWARD_REQUEST = ['accept', 'idempotency-key', 'last-event-id', 'x-hermes-session-id'] as const;

/** Response headers passed back from Hermes. Hop-by-hop, Set-Cookie and the like are dropped. */
const FORWARD_RESPONSE = ['content-type', 'content-length', 'retry-after', 'cache-control', 'etag', 'last-modified', 'location', 'x-hermes-session-id'] as const;

export type BodyStream = Dispatcher.ResponseData['body'];

export interface Upstream {
  status: number;
  headers: Record<string, string>;
  body: BodyStream;
  sse: boolean;
}

export interface UpstreamCall {
  botId: string;
  /** Path below the profile prefix, starting with `/`, already encoded. */
  path: string;
  /** `?…` or "". */
  query: string;
  method: 'GET' | 'POST' | 'PATCH' | 'DELETE';
  req: FastifyRequest;
  /** Aborts the upstream request (not used for chat streams: they are drained). */
  signal?: AbortSignal;
}

export interface HermesClientOptions {
  hermesUrl: string;
  profiles: Pick<ProfileStore, 'profile' | 'onUnauthorized'>;
  /** Tests only. */
  dispatcher?: Dispatcher;
}

/** Time to wait for Hermes's response headers. Bodies (SSE) have no timeout. */
export const HEADERS_TIMEOUT_MS = 30_000;

export class HermesClient {
  private readonly o: HermesClientOptions;
  private readonly dispatcher: Dispatcher;

  constructor(opts: HermesClientOptions) {
    this.o = opts;
    this.dispatcher = opts.dispatcher ?? new Agent({ headersTimeout: HEADERS_TIMEOUT_MS, bodyTimeout: 0, keepAliveTimeout: 10_000 });
  }

  close(): Promise<void> {
    return this.dispatcher.destroy();
  }

  /** The bot's profile, or 404 `bot_not_found`; 503 when its key cannot be read. */
  profile(botId: string): { prefix: string; key: string } {
    const p = this.o.profiles.profile(botId);
    if (p === undefined) throw new HttpProblem(404, 'bot_not_found', 'no bot with this ID');
    if (p.key === null) throw new HttpProblem(503, 'hermes_key_unavailable', 'the companion cannot read this bot\'s Hermes key; run `companion doctor`');
    return { prefix: p.prefix, key: p.key };
  }

  /**
   * One call to Hermes. A 401 makes the profile store re-read the keys; if the
   * bot's key changed, the call is made once more. A 401 that stays becomes
   * 502 `hermes_key_rejected` (never a 401: the app would think its own token
   * was refused). Hermes unreachable → 502 `hermes_unavailable`.
   */
  async call(c: UpstreamCall): Promise<Upstream> {
    let res = await this.once(c);
    if (res.statusCode === 401) {
      await res.body.dump();
      if (this.o.profiles.onUnauthorized(c.botId)) res = await this.once(c);
      if (res.statusCode === 401) {
        await res.body.dump();
        throw new HttpProblem(502, 'hermes_key_rejected', 'Hermes refused this bot\'s key');
      }
    }
    const headers = responseHeaders(res.headers);
    const sse = (headers['content-type'] ?? '').toLowerCase().startsWith('text/event-stream');
    return { status: res.statusCode, headers, body: res.body, sse };
  }

  private async once(c: UpstreamCall): Promise<Dispatcher.ResponseData> {
    const { prefix, key } = this.profile(c.botId);
    const headers = requestHeaders(c.req, key);
    const opts: Parameters<typeof request>[1] = { method: c.method, headers, dispatcher: this.dispatcher };
    if ((c.method === 'POST' || c.method === 'PATCH') && c.req.body !== undefined) {
      opts.body = JSON.stringify(c.req.body);
      headers['content-type'] = 'application/json';
    }
    if (c.signal !== undefined) opts.signal = c.signal;
    try {
      return (await request(`${this.o.hermesUrl}${prefix}${c.path}${c.query}`, opts)) as Dispatcher.ResponseData;
    } catch (err) {
      if (c.signal?.aborted === true) throw err;
      throw new HttpProblem(502, 'hermes_unavailable', 'Hermes cannot be reached', { cause: err });
    }
  }
}

/** The headers sent to Hermes: the allowlist, the correlation ID and the profile key. */
export function requestHeaders(req: FastifyRequest, key: string): Record<string, string> {
  const out: Record<string, string> = {};
  for (const h of FORWARD_REQUEST) {
    const v = req.headers[h];
    if (typeof v === 'string' && v !== '') out[h] = v;
  }
  out['x-correlation-id'] = req.id;
  out['accept-encoding'] = 'identity';
  out.authorization = `Bearer ${key}`;
  return out;
}

export function responseHeaders(h: IncomingHttpHeaders): Record<string, string> {
  const out: Record<string, string> = {};
  for (const name of FORWARD_RESPONSE) {
    const v = h[name];
    if (typeof v === 'string') out[name] = v;
    else if (Array.isArray(v) && v.length > 0) out[name] = v.join(', ');
  }
  return out;
}

/** Headers that keep an SSE response unbuffered through proxies (§5). */
export const SSE_HEADERS = {
  'content-type': 'text/event-stream; charset=utf-8',
  'cache-control': 'no-cache',
  'x-accel-buffering': 'no',
} as const;

/** The query string of a request URL (`?…`), or "". */
export function queryOf(url: string): string {
  const i = url.indexOf('?');
  return i === -1 ? '' : url.slice(i);
}
