import { spawn, type ChildProcess } from 'node:child_process';
import { mkdirSync, mkdtempSync, rmSync, writeFileSync } from 'node:fs';
import { createServer } from 'node:net';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
import { fileURLToPath } from 'node:url';
import Database from 'better-sqlite3';
import { afterAll, beforeAll, describe, expect, it, vi } from 'vitest';
import { loadMigrations, openDb } from '../../src/db/db.ts';
import { pairedDevice } from '../support/devices.ts';
import { createStubHermes } from '../support/stub-hermes.ts';

const MAIN = fileURLToPath(new URL('../../src/main.ts', import.meta.url));

async function freePort(): Promise<number> {
  return new Promise((resolve, reject) => {
    const s = createServer();
    s.once('error', reject);
    s.listen(0, '127.0.0.1', () => {
      const addr = s.address();
      s.close(() => { resolve(typeof addr === 'object' && addr !== null ? addr.port : 0); });
    });
  });
}

/** The real entry point, as the container runs it: `node src/main.ts`. */
describe('node src/main.ts', () => {
  let dir: string;
  let child: ChildProcess;
  let base: string;
  let out = '';
  let auth: { authorization: string };

  beforeAll(async () => {
    dir = mkdtempSync(join(tmpdir(), 'companion-main-'));
    const port = await freePort();
    base = `http://127.0.0.1:${String(port)}`;
    // Hermes is down: nothing listens on its port.
    const hermesUrl = `http://127.0.0.1:${String(await freePort())}`;
    mkdirSync(join(dir, 'hermes'));
    writeFileSync(join(dir, 'hermes', '.env'), 'API_SERVER_KEY=k1\n');
    child = spawn(process.execPath, [MAIN], {
      env: { PATH: process.env.PATH, HOST: '127.0.0.1', PORT: String(port), DATA_DIR: dir, LOG_LEVEL: 'info', HERMES_URL: hermesUrl, HERMES_DATA_DIR: join(dir, 'hermes') },
      stdio: ['ignore', 'pipe', 'pipe'],
    });
    child.stdout?.on('data', (d: Buffer) => { out += d.toString(); });
    child.stderr?.on('data', (d: Buffer) => { out += d.toString(); });
    for (let i = 0; i < 100; i++) {
      try {
        if ((await fetch(`${base}/healthz`)).ok) {
          // A device in the service's own database file (WAL: both may write).
          const db = openDb(join(dir, 'companion.db'));
          auth = pairedDevice(db);
          db.close();
          return;
        }
      } catch { /* not listening yet */ }
      await new Promise((r) => setTimeout(r, 100));
    }
    throw new Error(`companion did not come up:\n${out}`);
  }, 20_000);

  afterAll(() => {
    child.kill('SIGKILL');
    rmSync(dir, { recursive: true, force: true });
  });

  it('serves /healthz', async () => {
    const res = await fetch(`${base}/healthz`, { headers: { 'x-correlation-id': 'boot-1' } });
    expect(res.status).toBe(200);
    expect(res.headers.get('x-correlation-id')).toBe('boot-1');
    expect(await res.json()).toEqual({ status: 'ok' });
  });

  it('migrated the database file at boot', () => {
    const db = new Database(join(dir, 'companion.db'), { readonly: true });
    expect(db.pragma('user_version', { simple: true })).toBe(loadMigrations().length);
    expect(db.pragma('journal_mode', { simple: true })).toBe('wal');
    db.close();
  });

  it('logs pino JSON lines with the correlation ID', async () => {
    await fetch(`${base}/nope`, { headers: { 'x-correlation-id': 'boot-2' } });
    await new Promise((r) => setTimeout(r, 100));
    const lines = out.split('\n').filter(Boolean).map((l) => JSON.parse(l) as Record<string, unknown>);
    expect(lines.some((l) => l.msg === 'database migrated')).toBe(true);
    expect(lines.filter((l) => l.correlationId === 'boot-2').map((l) => l.msg)).toEqual(['incoming request', 'request completed']);
  });

  it('starts while Hermes is down: /health degraded, /capabilities 503 hermes_unavailable', async () => {
    expect(await (await fetch(`${base}/health`)).json()).toMatchObject({ status: 'degraded', hermesReachable: false, hermesVersionChecked: false });
    const caps = await fetch(`${base}/capabilities`, { headers: auth });
    expect(caps.status).toBe(503);
    expect(caps.headers.get('retry-after')).toBe('10');
    expect(await caps.json()).toMatchObject({ code: 'hermes_unavailable' });
    expect(out).toContain('hermes unreachable; will retry');
    expect(out).toContain('tested.json holds provisional defaults');
  });

  it('re-reads the profile keys on SIGHUP', async () => {
    mkdirSync(join(dir, 'hermes', 'profiles', 'research'), { recursive: true });
    writeFileSync(join(dir, 'hermes', 'profiles', 'research', '.env'), 'API_SERVER_KEY=r1\n');
    child.kill('SIGHUP');
    await vi.waitFor(() => { expect(out).toContain('"reason":"SIGHUP"'); });
    const bots = (await (await fetch(`${base}/bots`, { headers: auth })).json()) as { id: string }[];
    expect(bots.map((b) => b.id)).toEqual(['default', 'research']);
    expect(out).not.toMatch(/"k1"|"r1"/);
  });

  it('exits cleanly on SIGTERM', async () => {
    const code = await new Promise<number | null>((resolve) => {
      child.once('exit', resolve);
      child.kill('SIGTERM');
    });
    expect(code).toBe(0);
  });
});

describe('Hermes outside tested.json', () => {
  it('keeps running with an older Hermes (503 hermes_unsupported), and lets it through with COMPANION_ALLOW_UNTESTED_HERMES=1', async () => {
    const stub = await createStubHermes({ version: '0.9.0' });
    await stub.listen();
    const dir = mkdtempSync(join(tmpdir(), 'companion-untested-'));
    const boot = (extra: Record<string, string>): ChildProcess =>
      spawn(process.execPath, [MAIN], {
        env: { PATH: process.env.PATH, HOST: '127.0.0.1', PORT: '0', DATA_DIR: dir, HERMES_URL: stub.url, HERMES_DATA_DIR: dir, ...extra },
        stdio: ['ignore', 'pipe', 'pipe'],
      });
    try {
      const strict = boot({});
      let log = '';
      strict.stdout?.on('data', (d: Buffer) => { log += d.toString(); });
      await vi.waitFor(() => { expect(log).toContain('not supported by this companion'); }, { timeout: 5000 });
      expect(strict.exitCode).toBeNull();
      strict.kill('SIGKILL');

      const lax = boot({ COMPANION_ALLOW_UNTESTED_HERMES: '1' });
      let laxLog = '';
      lax.stdout?.on('data', (d: Buffer) => { laxLog += d.toString(); });
      await vi.waitFor(() => { expect(laxLog).toContain('hermes version is untested; continuing'); }, { timeout: 5000 });
      expect(lax.exitCode).toBeNull();
      lax.kill('SIGKILL');
    } finally {
      await stub.close();
      rmSync(dir, { recursive: true, force: true });
    }
  }, 15_000);
});

describe('bad configuration', () => {
  it('exits 78 with one JSON line', async () => {
    const child = spawn(process.execPath, [MAIN], { env: { PATH: process.env.PATH, PORT: 'eighty' }, stdio: ['ignore', 'pipe', 'pipe'] });
    let err = '';
    child.stderr.on('data', (d: Buffer) => { err += d.toString(); });
    const code = await new Promise<number | null>((resolve) => child.once('exit', resolve));
    expect(code).toBe(78);
    expect(JSON.parse(err.trim())).toMatchObject({ level: 60, msg: expect.stringContaining('PORT') as unknown });
  });
});
