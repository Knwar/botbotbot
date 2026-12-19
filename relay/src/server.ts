import { timingSafeEqual } from 'node:crypto';
import { createServer, type IncomingMessage, type Server, type ServerResponse } from 'node:http';
import type { Config } from './config.ts';
import { envelope } from './envelope.ts';
import { checkEndpoint, type Forwarder } from './ntfy.ts';
import { INSTALL_KEY, installId, StoreFullError, type Store } from './store.ts';

/** One JSON line per event. Never a payload, key or full endpoint. */
export type Log = (level: 'info' | 'warn' | 'error', msg: string, fields?: Record<string, unknown>) => void;

export const jsonLog: Log = (level, msg, fields) => {
  process.stdout.write(JSON.stringify({ time: new Date().toISOString(), level, msg, ...fields }) + '\n');
};

const MAX_BODY_BYTES = 64 * 1024;
/** The connector version this relay was checked against (CONTRACT.md). */
export const TESTED_CONNECTOR = 'hermes-mobile-app-connector/2.0.3';

class HttpError extends Error {
  readonly status: number;
  constructor(status: number, message: string) {
    super(message);
    this.status = status;
  }
}

function send(res: ServerResponse, status: number, body: unknown): void {
  const text = JSON.stringify(body);
  res.writeHead(status, { 'content-type': 'application/json', 'content-length': Buffer.byteLength(text), 'cache-control': 'no-store' });
  res.end(text);
}

async function readJson(req: IncomingMessage): Promise<Record<string, unknown>> {
  const chunks: Buffer[] = [];
  let size = 0;
  for await (const chunk of req as AsyncIterable<Buffer>) {
    size += chunk.length;
    if (size > MAX_BODY_BYTES) throw new HttpError(413, 'body too large');
    chunks.push(chunk);
  }
  let body: unknown;
  try {
    body = JSON.parse(Buffer.concat(chunks).toString('utf8'));
  } catch {
    throw new HttpError(400, 'body must be JSON');
  }
  if (typeof body !== 'object' || body === null || Array.isArray(body)) throw new HttpError(400, 'body must be a JSON object');
  return body as Record<string, unknown>;
}

function bearer(req: IncomingMessage): string | null {
  const m = /^Bearer (\S+)$/.exec(req.headers.authorization ?? '');
  return m?.[1] ?? null;
}

function sameSecret(a: string, b: string): boolean {
  const x = Buffer.from(a);
  const y = Buffer.from(b);
  return x.length === y.length && timingSafeEqual(x, y);
}

export interface RelayDeps {
  config: Config;
  store: Store;
  forwarder: Forwarder;
  log: Log;
}

export function createRelay({ config, store, forwarder, log }: RelayDeps): Server {
  const warnedAgents = new Set<string>();
  /** Says once per version when a connector other than the tested one calls. */
  function checkAgent(req: IncomingMessage): void {
    const agent = (req.headers['user-agent'] ?? '').slice(0, 80);
    if (!agent.startsWith('hermes-mobile-app-connector/') || agent === TESTED_CONNECTOR || warnedAgents.has(agent)) return;
    warnedAgents.add(agent);
    log('warn', 'untested connector version; check relay/CONTRACT.md', { agent, tested: TESTED_CONNECTOR });
  }

  /** The connector's /notify: forward to every endpoint of the install, answer as Nous's relay does. */
  async function notify(req: IncomingMessage, res: ServerResponse): Promise<void> {
    const key = bearer(req);
    if (key === null || !INSTALL_KEY.test(key)) throw new HttpError(401, 'install key required');
    checkAgent(req);
    const id = installId(key);
    const body = await readJson(req);
    const endpoints = store.endpoints(id);
    if (endpoints.length === 0) {
      // The connector reads a 404 as "no phone paired with this install yet".
      send(res, 404, { status: 'failed', error: 'no device registered for this install' });
      return;
    }
    const message = envelope(body, id, config.maxMessageBytes);
    const results = await Promise.all(endpoints.map(async (e) => ({ e, ...(await forwarder.post(e, message.text)) })));
    const gone = results.filter((r) => r.outcome === 'gone').map((r) => r.e);
    if (gone.length > 0) store.remove(id, gone);
    const sent = results.filter((r) => r.outcome === 'sent').length;
    const failed = results.length - sent - gone.length;
    const status = sent > 0 ? 'sent' : 'failed';
    log(sent > 0 ? 'info' : 'warn', 'notify', {
      install: id.slice(0, 12), kind: typeof body.kind === 'string' ? body.kind.slice(0, 32) : null,
      fit: message.fit, bytes: message.bytes, sent, failed, pruned: gone.length,
      ntfy: results.filter((r) => r.outcome !== 'sent').map((r) => r.status),
    });
    // A 200 whose status is "failed" is a failed send to the connector (push/adapter.py:154).
    send(res, 200, { status, sent, failed, pruned: gone.length, filtered: 0 });
  }

  async function register(req: IncomingMessage, res: ServerResponse, adding: boolean): Promise<void> {
    if (config.registerToken !== null && !sameSecret(bearer(req) ?? '', config.registerToken)) throw new HttpError(401, 'registration token required');
    const body = await readJson(req);
    if (typeof body.install_key !== 'string' || !INSTALL_KEY.test(body.install_key)) throw new HttpError(400, 'install_key must be 32 to 256 URL-safe characters');
    const endpoint = checkEndpoint(body.endpoint, config.ntfyPublicUrl);
    if (endpoint === null) throw new HttpError(400, `endpoint must be a /up… topic on ${config.ntfyPublicUrl.origin}`);
    const id = installId(body.install_key);
    let endpoints: number;
    try {
      endpoints = adding ? store.add(id, endpoint) : store.remove(id, [endpoint]);
    } catch (err) {
      if (err instanceof StoreFullError) throw new HttpError(507, err.message);
      throw err;
    }
    log('info', adding ? 'register' : 'unregister', { install: id.slice(0, 12), endpoints });
    send(res, 200, { install_id: id, endpoints });
  }

  async function route(req: IncomingMessage, res: ServerResponse): Promise<void> {
    const path = new URL(req.url ?? '/', 'http://relay').pathname;
    const method = req.method ?? 'GET';
    if (method === 'GET' && path === '/healthz') {
      send(res, 200, { ok: true });
      return;
    }
    if (method !== 'POST') throw new HttpError(405, 'method not allowed');
    if (path === '/notify') return notify(req, res);
    if (path === '/register') return register(req, res, true);
    if (path === '/unregister') return register(req, res, false);
    if (path === '/activity') {
      // Live Activity snapshots (iOS only): taken and dropped, nothing to show on Android.
      req.resume();
      send(res, 200, { status: 'skipped' });
      return;
    }
    // /devices/{id}/wake (iOS background refresh) and anything else.
    throw new HttpError(404, 'not found');
  }

  const server = createServer((req, res) => {
    route(req, res).catch((err: unknown) => {
      const status = err instanceof HttpError ? err.status : 500;
      if (status === 500) log('error', 'request failed', { path: req.url?.split('?')[0], error: err instanceof Error ? err.message : String(err) });
      if (!res.headersSent) send(res, status, { error: err instanceof HttpError ? err.message : 'internal error' });
      else res.destroy();
    });
  });
  server.requestTimeout = 30_000;
  server.headersTimeout = 10_000;
  return server;
}
