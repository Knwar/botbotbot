import { chmodSync, mkdirSync, mkdtempSync, rmSync, writeFileSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
import { afterEach, beforeEach, describe, expect, it } from 'vitest';
import { parseDotenv, ProfileStore, readProfiles } from '../../src/hermes/profiles.ts';

/** Writes a fake Hermes data directory (the read-only /hermes mount). */
function hermesDir(dir: string, files: Record<string, string>): void {
  for (const [rel, text] of Object.entries(files)) {
    mkdirSync(join(dir, rel, '..'), { recursive: true });
    writeFileSync(join(dir, rel), text);
  }
}

describe('parseDotenv', () => {
  it('reads KEY=value lines with export, quotes and comments', () => {
    expect(
      parseDotenv(['# comment', 'export A=1', 'B = "two words" # c', "C='x#y'", 'D=plain # trailing', 'E=', 'not a line', 'F=a=b'].join('\n')),
    ).toEqual({ A: '1', B: 'two words', C: 'x#y', D: 'plain', E: '', F: 'a=b' });
  });
});

describe('readProfiles / ProfileStore', () => {
  let dir: string;
  beforeEach(() => { dir = mkdtempSync(join(tmpdir(), 'hermes-data-')); });
  afterEach(() => {
    chmodSync(dir, 0o700);
    rmSync(dir, { recursive: true, force: true });
  });

  it('maps the root and each profile to a bot, key and prefix', () => {
    hermesDir(dir, {
      '.env': 'API_SERVER_KEY=root-key\nOTHER=x\n',
      'profiles/research/.env': 'API_SERVER_KEY="r-key"\n',
      'profiles/eval/.env': 'export API_SERVER_KEY=e-key\n',
      'config.yaml': 'approvals:\n  mode: manual\n  timeout: 900\n',
    });
    const snap = readProfiles(dir);
    expect(snap.profiles).toEqual([
      { botId: 'default', prefix: '', key: 'root-key' },
      { botId: 'eval', prefix: '/p/eval', key: 'e-key' },
      { botId: 'research', prefix: '/p/research', key: 'r-key' },
    ]);
    expect(snap.approvalsTimeoutSec).toBe(900);
    expect(snap.errors).toEqual([]);
  });

  it('defaults approvals.timeout to 300 s and reports missing keys without failing', () => {
    hermesDir(dir, { 'profiles/nokey/.env': 'SOMETHING=1\n', 'profiles/bad name/x': '', 'profiles/default/.env': 'API_SERVER_KEY=x' });
    mkdirSync(join(dir, 'profiles', 'empty'));
    const snap = readProfiles(dir);
    expect(snap.approvalsTimeoutSec).toBe(300);
    expect(snap.profiles.map((p) => [p.botId, p.key])).toEqual([['default', null], ['empty', null], ['nokey', null]]);
    expect(snap.errors.join('\n')).toMatch(/\.env: missing/);
    expect(snap.errors.join('\n')).toMatch(/nokey\/\.env: no API_SERVER_KEY/);
    expect(snap.errors.join('\n')).toMatch(/bad name: ignored/);
    expect(snap.errors.join('\n')).toMatch(/default: ignored/);
  });

  it.each([
    ['approvals:\n  timeout: "600"\n', 600, false],
    ['approvals:\n  timeout: -5\n', 300, true],
    ['approvals: [', 300, true],
    ['model: {}\n', 300, false],
  ])('approvals.timeout from %j → %i', (yaml, seconds, reported) => {
    hermesDir(dir, { '.env': 'API_SERVER_KEY=k', 'config.yaml': yaml });
    const snap = readProfiles(dir);
    expect(snap.approvalsTimeoutSec).toBe(seconds);
    expect(snap.errors.length > 0).toBe(reported);
  });

  it('reports an unreadable .env (a UID mismatch) and never puts a key in an error', () => {
    if (process.getuid?.() === 0) return; // root reads everything
    hermesDir(dir, { '.env': 'API_SERVER_KEY=secret-root', 'profiles/p1/.env': 'API_SERVER_KEY=secret-p1' });
    chmodSync(join(dir, 'profiles', 'p1', '.env'), 0o000);
    const snap = readProfiles(dir);
    expect(snap.profiles[1]).toMatchObject({ botId: 'p1', key: null });
    expect(snap.errors.join('\n')).toMatch(/not readable.*10000/);
    expect(JSON.stringify(snap.errors)).not.toContain('secret');
  });

  it('reloads on demand (SIGHUP) and after a 401, at most once per interval', () => {
    hermesDir(dir, { '.env': 'API_SERVER_KEY=k1' });
    let now = 1_000_000;
    const logged: unknown[] = [];
    const store = new ProfileStore(dir, {
      now: () => now,
      minReloadIntervalMs: 5000,
      log: { info: (o: unknown) => logged.push(o), warn: (o: unknown) => logged.push(o) },
    });
    expect(store.keyFor('default')).toBe('k1');

    // SIGHUP: a new profile and a rotated key are picked up.
    hermesDir(dir, { '.env': 'API_SERVER_KEY=k2', 'profiles/new/.env': 'API_SERVER_KEY=n1' });
    store.reload('SIGHUP');
    expect(store.keyFor('default')).toBe('k2');
    expect(store.keyFor('new')).toBe('n1');

    // 401 right after a reload: throttled.
    hermesDir(dir, { '.env': 'API_SERVER_KEY=k3' });
    expect(store.onUnauthorized('default')).toBe(false);
    expect(store.keyFor('default')).toBe('k2');

    // 401 later: reloads; the key changed, so the caller may retry.
    now += 6000;
    expect(store.onUnauthorized('default')).toBe(true);
    expect(store.keyFor('default')).toBe('k3');

    // 401 again later with the same key: reloads, nothing changed.
    now += 6000;
    expect(store.onUnauthorized('default')).toBe(false);
    expect(store.keyFor('nobody')).toBeNull();
    expect(JSON.stringify(logged)).not.toMatch(/k[123]"|n1"/);
  });
});
