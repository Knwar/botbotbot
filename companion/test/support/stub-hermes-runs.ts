import { createServer, type IncomingMessage, type Server, type ServerResponse } from 'node:http';
import { freePort } from './stub-hermes.ts';

/**
 * A stub Hermes for RunHub tests: GET {prefix}/v1/runs/{rid}/events (SSE the
 * test drives), GET {prefix}/v1/runs/{rid} and POST
 * {prefix}/v1/runs/{rid}/resolve-unknown. A run not in `runs` is a 404.
 */
export interface StubRun {
  status: string;
  /** Upstream events so far; replayed to a subscriber after its Last-Event-ID. */
  events: { id: string; event: string; data: string }[];
}

export interface StubRunsHermes {
  url: string;
  runs: Map<string, StubRun>;
  /** Accepted bearer key per prefix ("" or /p/<name>). */
  keys: Record<string, string>;
  /** Requests as "METHOD path [last-event-id=…]". */
  seen: string[];
  /** Appends an event to a run and writes it to its open subscribers. */
  emit(rid: string, event: string, data: unknown): void;
  /** Ends every open event stream (without a terminal event). */
  dropStreams(): void;
  /** Open event-stream subscribers per run. */
  subscribers(rid: string): number;
  close(): Promise<void>;
}

export async function startStubRunsHermes(): Promise<StubRunsHermes> {
  const port = await freePort();
  const runs = new Map<string, StubRun>();
  const keys: Record<string, string> = { '': 'key-default' };
  const seen: string[] = [];
  const open = new Map<string, Set<ServerResponse>>();

  const json = (res: ServerResponse, status: number, body: unknown): void => {
    const s = JSON.stringify(body);
    res.writeHead(status, { 'content-type': 'application/json', 'content-length': Buffer.byteLength(s) });
    res.end(s);
  };
  const frame = (e: { id: string; event: string; data: string }): string => `id: ${e.id}\nevent: ${e.event}\ndata: ${e.data}\n\n`;

  const handler = (req: IncomingMessage, res: ServerResponse): void => {
    const path = (req.url ?? '/').split('?', 1)[0] ?? '/';
    const lastId = req.headers['last-event-id'];
    seen.push(`${req.method ?? ''} ${path}${typeof lastId === 'string' ? ` last-event-id=${lastId}` : ''}`);
    const m = /^((?:\/p\/[^/]+)?)\/v1\/runs\/([^/]+)(\/events|\/resolve-unknown)?$/.exec(path);
    if (m === null) { json(res, 404, { error: 'not found' }); return; }
    const [, prefix = '', ridEnc = '', tail] = m;
    if (req.headers.authorization !== `Bearer ${keys[prefix] ?? '\0'}`) { json(res, 401, { error: 'unauthorized' }); return; }
    const rid = decodeURIComponent(ridEnc);
    const run = runs.get(rid);
    if (tail === '/resolve-unknown' && req.method === 'POST') { json(res, 200, { id: rid, status: 'lost' }); return; }
    if (run === undefined) { json(res, 404, { error: 'run not found' }); return; }
    if (tail === undefined && req.method === 'GET') { json(res, 200, { id: rid, status: run.status }); return; }
    if (tail === '/events' && req.method === 'GET') {
      res.writeHead(200, { 'content-type': 'text/event-stream', 'cache-control': 'no-cache' });
      res.flushHeaders();
      const from = typeof lastId === 'string' ? run.events.findIndex((e) => e.id === lastId) + 1 : 0;
      for (const e of run.events.slice(from)) res.write(frame(e));
      let subs = open.get(rid);
      if (subs === undefined) { subs = new Set(); open.set(rid, subs); }
      subs.add(res);
      res.on('close', () => { subs.delete(res); });
      return;
    }
    json(res, 404, { error: 'not found' });
  };

  const server: Server = createServer(handler);
  await new Promise<void>((resolve) => { server.listen(port, '127.0.0.1', resolve); });

  return {
    url: `http://127.0.0.1:${String(port)}`,
    runs,
    keys,
    seen,
    emit(rid, event, data) {
      const run = runs.get(rid);
      if (run === undefined) throw new Error(`no stub run ${rid}`);
      const e = { id: `u${String(run.events.length + 1)}`, event, data: JSON.stringify(data) };
      run.events.push(e);
      for (const res of open.get(rid) ?? []) res.write(frame(e));
    },
    dropStreams() {
      for (const subs of open.values()) for (const res of subs) res.end();
    },
    subscribers: (rid) => open.get(rid)?.size ?? 0,
    close: () =>
      new Promise((resolve) => {
        server.closeAllConnections();
        server.close(() => { resolve(); });
      }),
  };
}
