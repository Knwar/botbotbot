import { createServer, type Server } from 'node:http';
import { createServer as createNetServer } from 'node:net';

/**
 * A stub Hermes API server for unit tests: /health (optionally with a
 * version), /v1/capabilities (keyed, optionally with a version) and
 * {prefix}/v1/models (checks the profile's bearer key). Settable at runtime.
 */
export interface StubHermesState {
  version: string | null;
  /** Which route reports the version. */
  versionOn: 'health' | 'capabilities';
  /** Prefix ("" or /p/<name>) → accepted key. */
  keys: Record<string, string>;
}

export interface StubHermes {
  url: string;
  port: number;
  state: StubHermesState;
  /** Requests seen, as "METHOD path auth?" lines. */
  seen: string[];
  listen(): Promise<void>;
  close(): Promise<void>;
}

export async function freePort(): Promise<number> {
  return new Promise((resolve, reject) => {
    const s = createNetServer();
    s.once('error', reject);
    s.listen(0, '127.0.0.1', () => {
      const addr = s.address();
      s.close(() => { resolve(typeof addr === 'object' && addr !== null ? addr.port : 0); });
    });
  });
}

/** Creates the stub on a free port, not listening yet (so tests can start "Hermes down"). */
export async function createStubHermes(initial: Partial<StubHermesState> = {}): Promise<StubHermes> {
  const port = await freePort();
  const state: StubHermesState = { version: '1.0.3', versionOn: 'health', keys: { '': 'key-default' }, ...initial };
  const seen: string[] = [];
  let server: Server | null = null;

  const json = (res: import('node:http').ServerResponse, status: number, body: unknown): void => {
    const s = JSON.stringify(body);
    res.writeHead(status, { 'content-type': 'application/json', 'content-length': Buffer.byteLength(s) });
    res.end(s);
  };

  const handler = (req: import('node:http').IncomingMessage, res: import('node:http').ServerResponse): void => {
    const path = (req.url ?? '/').split('?', 1)[0] ?? '/';
    const auth = req.headers.authorization;
    seen.push(`${req.method ?? ''} ${path}${auth === undefined ? '' : ' auth'}`);
    const m = /^((?:\/p\/[^/]+)?)(\/.*)$/.exec(path);
    const prefix = m?.[1] ?? '';
    const rest = m?.[2] ?? path;
    if (req.method === 'GET' && path === '/health') {
      json(res, 200, { status: 'ok', ...(state.versionOn === 'health' && state.version !== null ? { version: state.version } : {}) });
      return;
    }
    const key = state.keys[prefix];
    if (key === undefined) {
      json(res, 404, { error: 'no such profile' });
      return;
    }
    if (auth !== `Bearer ${key}`) {
      json(res, 401, { error: 'unauthorized' });
      return;
    }
    if (req.method === 'GET' && rest === '/v1/capabilities') {
      json(res, 200, { features: [], ...(state.versionOn === 'capabilities' && state.version !== null ? { server: { version: state.version } } : {}) });
    } else if (req.method === 'GET' && rest === '/v1/models') {
      json(res, 200, { object: 'list', data: [] });
    } else {
      json(res, 404, { error: 'not found' });
    }
  };

  return {
    url: `http://127.0.0.1:${String(port)}`,
    port,
    state,
    seen,
    listen: () =>
      new Promise((resolve, reject) => {
        server = createServer(handler);
        server.once('error', reject);
        server.listen(port, '127.0.0.1', () => { resolve(); });
      }),
    close: () =>
      new Promise((resolve) => {
        if (server === null) { resolve(); return; }
        server.closeAllConnections();
        server.close(() => { resolve(); });
        server = null;
      }),
  };
}
