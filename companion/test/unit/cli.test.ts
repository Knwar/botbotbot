import { afterEach, beforeEach, describe, expect, it } from 'vitest';
import { pairingLink, parseDuration, runCli } from '../../src/cli.ts';
import { loadConfig } from '../../src/config.ts';
import { openDb, type Db } from '../../src/db/db.ts';
import { DeviceStore } from '../../src/devices/devices.ts';

describe('companion CLI', () => {
  let db: Db;
  let t: number;
  let out: string;
  let err: string;
  const io = { out: (s: string) => { out += s; }, err: (s: string) => { err += s; } };
  const run = (argv: string[], env: Record<string, string> = { PUBLIC_URL: 'https://bot.example.ts.net' }): Promise<number> =>
    runCli(argv, { config: loadConfig(env), db, now: () => t }, io);

  beforeEach(() => {
    db = openDb(':memory:');
    t = Date.UTC(2026, 11, 14, 12);
    out = '';
    err = '';
  });
  afterEach(() => {
    db.close();
  });

  it('pair prints a QR of the pairing link, the URL and the code', async () => {
    expect(await run(['pair', '--name', 'kitchen'])).toBe(0);
    const code = /Code: ([A-Z2-7]{26})/.exec(out)?.[1] ?? '';
    expect(code).toHaveLength(26);
    expect(out).toContain('URL:  https://bot.example.ts.net');
    expect(out).toContain(`Link: botbotbot://pair?u=https%3A%2F%2Fbot.example.ts.net&c=${code}`);
    expect(out).toContain('▄'); // the terminal QR
    expect(out).toContain('Scopes: chat, approve, admin. Single use, valid until 2026-12-14T12:10:00Z.');
    // The code redeems once.
    const store = new DeviceStore(db, () => t);
    expect(store.pair({ code, deviceName: 'p', platform: 'ios' }).ok).toBe(true);
    expect(store.pair({ code, deviceName: 'p', platform: 'ios' })).toEqual({ ok: false, reason: 'used' });
  });

  it('pair honours --scopes and --ttl, and works without a public URL', async () => {
    expect(await run(['pair', '--scopes', 'chat', '--ttl', '90s'], {})).toBe(0);
    expect(out).toMatch(/^Code: [A-Z2-7]{26}\n/);
    expect(out).toContain('Scopes: chat. Single use, valid until 2026-12-14T12:01:30Z.');
    expect(err).toContain('PUBLIC_URL is not set');
  });

  it.each([
    [['pair', '--scopes', 'root']],
    [['pair', '--ttl', '10 minutes']],
    [['pair', '--ttl', '2d']],
    [['pair', '--url', 'http://insecure']],
    [['pair', '--bogus']],
    [['revoke']],
    [['devices', 'x']],
    [['frobnicate']],
  ])('%o is a usage error (64)', async (argv) => {
    expect(await run(argv)).toBe(64);
    expect(err).toContain('usage: companion');
  });

  it('devices lists devices; revoke revokes', async () => {
    expect(await run(['devices'])).toBe(0);
    expect(out).toBe('No paired devices.\n');
    const store = new DeviceStore(db, () => t);
    const p = store.pair({ code: store.createPairingCode().code, deviceName: 'Pixel 9', platform: 'android' });
    if (!p.ok) throw new Error('pair failed');

    out = '';
    expect(await run(['revoke', p.deviceId])).toBe(0);
    expect(out).toBe(`Revoked ${p.deviceId}.\n`);
    expect(store.authenticate(`Bearer ${p.token}`)).toEqual({ ok: false, reason: 'revoked' });
    const audit = db.prepare("SELECT device_id, target FROM audit_log WHERE action = 'device.revoked'").all();
    expect(audit).toEqual([{ device_id: null, target: p.deviceId }]);

    out = '';
    expect(await run(['devices'])).toBe(0);
    const lines = out.trimEnd().split('\n');
    expect(lines[0]).toMatch(/^ID\s+NAME\s+PLATFORM\s+SCOPES\s+LAST SEEN\s+REVOKED$/);
    expect(lines[1]).toContain(p.deviceId);
    expect(lines[1]).toContain('Pixel 9');
    expect(lines[1]).toContain('chat,approve,admin');
    expect(lines[1]).toMatch(/2026-12-14T12:00:00Z$/);

    expect(await run(['revoke', p.deviceId])).toBe(0);
    expect(out).toContain('was already revoked');
    expect(await run(['revoke', 'dev_nope'])).toBe(1);
    expect(err).toContain('No device with ID dev_nope');
  });

  it('parses durations and builds links', () => {
    expect(parseDuration('10m')).toBe(600_000);
    expect(parseDuration('1h')).toBe(3_600_000);
    expect(pairingLink('https://a.b/x', 'CODE')).toBe('botbotbot://pair?u=https%3A%2F%2Fa.b%2Fx&c=CODE');
  });
});
