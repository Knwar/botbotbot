import { mkdtempSync, rmSync } from 'node:fs';
import { createServer, type Server } from 'node:http';
import type { AddressInfo } from 'node:net';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
import { loadConfig, type Config } from '../../src/config.ts';
import { ntfyForwarder } from '../../src/ntfy.ts';
import { createRelay, type Log } from '../../src/server.ts';
import { Store } from '../../src/store.ts';

export interface Published {
  path: string;
  auth: string | null;
  contentType: string | null;
  text: string;
}

/** A stand-in ntfy: records every post; `answer` sets the status per topic path. */
export async function fakeNtfy(): Promise<{ url: string; published: Published[]; answer: Map<string, number>; close: () => Promise<void> }> {
  const published: Published[] = [];
  const answer = new Map<string, number>();
  const server = createServer((req, res) => {
    const chunks: Buffer[] = [];
    req.on('data', (c: Buffer) => chunks.push(c));
    req.on('end', () => {
      const u = new URL(req.url ?? '/', 'http://x');
      published.push({ path: u.pathname + u.search, auth: req.headers.authorization ?? null, contentType: req.headers['content-type'] ?? null, text: Buffer.concat(chunks).toString('utf8') });
      res.statusCode = answer.get(u.pathname) ?? 200;
      res.end('{}');
    });
  });
  const url = await listen(server);
  return { url, published, answer, close: () => close(server) };
}

function listen(server: Server): Promise<string> {
  return new Promise((resolve) => {
    server.listen(0, '127.0.0.1', () => {
      resolve(`http://127.0.0.1:${String((server.address() as AddressInfo).port)}`);
    });
  });
}

function close(server: Server): Promise<void> {
  return new Promise((resolve) => {
    server.closeAllConnections();
    server.close(() => {
      resolve();
    });
  });
}

export interface LogLine {
  level: string;
  msg: string;
  fields: Record<string, unknown> | undefined;
}

export interface Relay {
  url: string;
  config: Config;
  store: Store;
  logs: LogLine[];
  dataDir: string;
  close: () => Promise<void>;
}

/** The relay on a free port, ntfy public and inner address both `ntfyUrl`. */
export async function startRelay(ntfyUrl: string, env: Record<string, string> = {}, dataDir?: string): Promise<Relay> {
  const dir = dataDir ?? mkdtempSync(join(tmpdir(), 'relay-test-'));
  const config = loadConfig({ NTFY_PUBLIC_URL: ntfyUrl, DATA_DIR: dir, ...env });
  const store = new Store(config.dataDir, config);
  const logs: LogLine[] = [];
  const log: Log = (level, msg, fields) => logs.push({ level, msg, fields });
  const server = createRelay({ config, store, log, forwarder: ntfyForwarder({ ntfyUrl: config.ntfyUrl, auth: config.ntfyAuth, timeoutMs: 2000 }) });
  const url = await listen(server);
  return {
    url, config, store, logs, dataDir: dir,
    close: async () => {
      await close(server);
      if (dataDir === undefined) rmSync(dir, { recursive: true, force: true });
    },
  };
}

export const KEY = 'test-install-key-0123456789abcdefghijklmnop';

export async function post(url: string, body: unknown, headers: Record<string, string> = {}): Promise<{ status: number; json: unknown }> {
  const res = await fetch(url, { method: 'POST', headers: { 'content-type': 'application/json', ...headers }, body: typeof body === 'string' ? body : JSON.stringify(body) });
  const text = await res.text();
  return { status: res.status, json: text === '' ? null : JSON.parse(text) as unknown };
}
