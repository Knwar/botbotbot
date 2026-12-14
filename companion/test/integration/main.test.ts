import { spawn, type ChildProcess } from 'node:child_process';
import { mkdtempSync, rmSync } from 'node:fs';
import { createServer } from 'node:net';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
import { fileURLToPath } from 'node:url';
import Database from 'better-sqlite3';
import { afterAll, beforeAll, describe, expect, it } from 'vitest';
import { loadMigrations } from '../../src/db/db.ts';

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

  beforeAll(async () => {
    dir = mkdtempSync(join(tmpdir(), 'companion-main-'));
    const port = await freePort();
    base = `http://127.0.0.1:${String(port)}`;
    child = spawn(process.execPath, [MAIN], {
      env: { PATH: process.env.PATH, HOST: '127.0.0.1', PORT: String(port), DATA_DIR: dir, LOG_LEVEL: 'info' },
      stdio: ['ignore', 'pipe', 'pipe'],
    });
    child.stdout?.on('data', (d: Buffer) => { out += d.toString(); });
    child.stderr?.on('data', (d: Buffer) => { out += d.toString(); });
    for (let i = 0; i < 100; i++) {
      try {
        if ((await fetch(`${base}/healthz`)).ok) return;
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

  it('exits cleanly on SIGTERM', async () => {
    const code = await new Promise<number | null>((resolve) => {
      child.once('exit', resolve);
      child.kill('SIGTERM');
    });
    expect(code).toBe(0);
  });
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
