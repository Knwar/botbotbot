import { describe, expect, it, beforeEach, afterEach } from 'vitest';
import { openDb, type Db } from '../../src/db/db.ts';
import { base32, newPairingCode, newToken, normalizePairingCode, sha256, TOKEN_PATTERN } from '../../src/auth/secrets.ts';
import { DeviceStore, parseScopes, ROTATION_GRACE_MS } from '../../src/devices/devices.ts';

describe('secrets', () => {
  it('base32 follows RFC 4648 (no padding)', () => {
    const enc = (s: string): string => base32(Buffer.from(s));
    expect(enc('')).toBe('');
    expect(enc('f')).toBe('MY');
    expect(enc('fo')).toBe('MZXQ');
    expect(enc('foo')).toBe('MZXW6');
    expect(enc('foob')).toBe('MZXW6YQ');
    expect(enc('fooba')).toBe('MZXW6YTB');
    expect(enc('foobar')).toBe('MZXW6YTBOI');
  });

  it('pairing codes are 128-bit base32 (26 chars) and differ', () => {
    const a = newPairingCode();
    expect(a).toMatch(/^[A-Z2-7]{26}$/);
    expect(newPairingCode()).not.toBe(a);
    expect(normalizePairingCode(` ${a.slice(0, 13).toLowerCase()}-${a.slice(13)} `)).toBe(a);
  });

  it('tokens are bbb_ + 43 chars of base64url', () => {
    const t = newToken();
    expect(t).toMatch(TOKEN_PATTERN);
    expect(t).toHaveLength(47);
    expect(newToken()).not.toBe(t);
  });

  it('parseScopes is canonical and strict', () => {
    expect(parseScopes('admin,chat,chat')).toEqual(['chat', 'admin']);
    expect(() => parseScopes('chat,root')).toThrow(/unknown scope "root"/);
  });
});

describe('DeviceStore', () => {
  let db: Db;
  let t: number;
  let store: DeviceStore;
  const pairNew = (code: string): ReturnType<DeviceStore['pair']> => store.pair({ code, deviceName: 'Pixel', platform: 'android' }, '100.64.0.7');

  beforeEach(() => {
    db = openDb(':memory:');
    t = Date.UTC(2026, 11, 14, 12);
    store = new DeviceStore(db, () => t);
  });
  afterEach(() => {
    db.close();
  });

  const audit = (): { action: string; device_id: string | null; target: string | null; detail: string | null }[] =>
    db.prepare('SELECT action, device_id, target, detail FROM audit_log ORDER BY id').all() as never;

  it('stores only the hash of a pairing code', () => {
    const { code } = store.createPairingCode();
    const rows = db.prepare('SELECT code_hash, scopes FROM pairing_codes').all() as { code_hash: Buffer; scopes: string }[];
    expect(rows).toHaveLength(1);
    expect(rows[0]?.code_hash.equals(sha256(code))).toBe(true);
    expect(rows[0]?.scopes).toBe('chat,approve,admin'); // phase 1 default: all three
    expect(JSON.stringify(db.prepare('SELECT * FROM audit_log').all())).not.toContain(code);
  });

  it('a code works once', () => {
    const { code } = store.createPairingCode();
    const first = pairNew(code);
    expect(first.ok).toBe(true);
    expect(pairNew(code)).toEqual({ ok: false, reason: 'used' });
    expect(store.list()).toHaveLength(1);
  });

  it('accepts the code in lower case and with dashes', () => {
    const { code } = store.createPairingCode();
    expect(pairNew(`${code.slice(0, 4).toLowerCase()}-${code.slice(4)}`).ok).toBe(true);
  });

  it('a code expires after its TTL (10 min by default)', () => {
    const { code, expiresAt } = store.createPairingCode();
    expect(expiresAt - t).toBe(10 * 60_000);
    t = expiresAt; // valid strictly before expires_at
    expect(pairNew(code)).toEqual({ ok: false, reason: 'expired' });
    const short = store.createPairingCode({ ttlMs: 30_000 });
    t += 29_999;
    expect(pairNew(short.code).ok).toBe(true);
  });

  it('refuses unknown and malformed codes', () => {
    expect(pairNew('A'.repeat(26))).toEqual({ ok: false, reason: 'invalid' });
    expect(pairNew('not a code')).toEqual({ ok: false, reason: 'invalid' });
  });

  it('grants the scopes of the code', () => {
    const { code } = store.createPairingCode({ scopes: ['chat'] });
    const r = pairNew(code);
    expect(r.ok && r.scopes).toEqual(['chat']);
  });

  it('stores tokens hashed and looks them up by hash', () => {
    const r = pairNew(store.createPairingCode().code);
    if (!r.ok) throw new Error('pair failed');
    const row = db.prepare('SELECT token_hash FROM devices WHERE id = ?').get(r.deviceId) as { token_hash: Buffer };
    expect(row.token_hash.equals(sha256(r.token))).toBe(true);
    const dump = JSON.stringify(db.prepare('SELECT * FROM devices').all()) + JSON.stringify(audit());
    expect(dump).not.toContain(r.token);

    const auth = store.authenticate(`Bearer ${r.token}`);
    expect(auth).toEqual({ ok: true, device: { id: r.deviceId, scopes: new Set(['chat', 'approve', 'admin']), viaPreviousToken: false } });
    expect(store.authenticate(`bearer ${r.token}`).ok).toBe(true);
    expect(store.authenticate(undefined)).toEqual({ ok: false, reason: 'missing' });
    expect(store.authenticate('Basic abc')).toEqual({ ok: false, reason: 'malformed' });
    expect(store.authenticate(`Bearer ${newToken()}`)).toEqual({ ok: false, reason: 'unknown' });
  });

  it('revoke: 401 device_revoked, push registration and action tokens gone, audited', () => {
    const r = pairNew(store.createPairingCode().code);
    if (!r.ok) throw new Error('pair failed');
    db.prepare("INSERT INTO push_registrations (device_id, provider, updated_at) VALUES (?, 'none', 0)").run(r.deviceId);
    db.prepare("INSERT INTO inbox_items (id, bot_id, kind, summary, payload, status, created_at) VALUES ('i1', 'default', 'approval', 's', '{}', 'pending', 0)").run();
    db.prepare("INSERT INTO action_tokens (token_hash, device_id, inbox_item_id, choice, expires_at) VALUES (?, ?, 'i1', 'once', 0)").run(sha256('x'), r.deviceId);

    expect(store.revoke(r.deviceId, 'dev_admin')).toEqual({ found: true, alreadyRevoked: false });
    expect(store.authenticate(`Bearer ${r.token}`)).toEqual({ ok: false, reason: 'revoked' });
    expect(db.prepare('SELECT count(*) AS n FROM push_registrations').get()).toEqual({ n: 0 });
    expect(db.prepare('SELECT count(*) AS n FROM action_tokens').get()).toEqual({ n: 0 });
    expect(store.get(r.deviceId)?.revokedAt).toBe(t);
    expect(store.revoke(r.deviceId, null)).toEqual({ found: true, alreadyRevoked: true });
    expect(store.revoke('dev_nope', null)).toEqual({ found: false, alreadyRevoked: false });
    expect(store.revokedAmong([r.deviceId, 'dev_other'])).toEqual([r.deviceId]);
    expect(audit().filter((a) => a.action === 'device.revoked')).toEqual([
      { action: 'device.revoked', device_id: 'dev_admin', target: r.deviceId, detail: null },
    ]);
  });

  it('rotation: the old token stays valid for 60 s through prev_token_hash, then 401', () => {
    const r = pairNew(store.createPairingCode().code);
    if (!r.ok) throw new Error('pair failed');
    const before = store.authenticate(`Bearer ${r.token}`);
    if (!before.ok) throw new Error('auth failed');
    const { token: next } = store.rotate(before.device);
    expect(next).not.toBe(r.token);

    const row = db.prepare('SELECT token_hash, prev_token_hash, prev_valid_until FROM devices').get() as {
      token_hash: Buffer; prev_token_hash: Buffer; prev_valid_until: number;
    };
    expect(row.prev_token_hash.equals(sha256(r.token))).toBe(true);
    expect(row.token_hash.equals(sha256(next))).toBe(true);
    expect(row.prev_valid_until).toBe(t + ROTATION_GRACE_MS);
    expect(ROTATION_GRACE_MS).toBe(60_000);

    t += 59_999;
    expect(store.authenticate(`Bearer ${r.token}`)).toMatchObject({ ok: true, device: { viaPreviousToken: true } });
    expect(store.authenticate(`Bearer ${next}`)).toMatchObject({ ok: true, device: { viaPreviousToken: false } });
    t += 1;
    expect(store.authenticate(`Bearer ${r.token}`)).toEqual({ ok: false, reason: 'unknown' });
    expect(store.authenticate(`Bearer ${next}`).ok).toBe(true);
    expect(audit().some((a) => a.action === 'device.rotated' && a.target === r.deviceId)).toBe(true);
  });

  it('rotating with the previous token (lost response) does not extend the grace', () => {
    const r = pairNew(store.createPairingCode().code);
    if (!r.ok) throw new Error('pair failed');
    const a = store.authenticate(`Bearer ${r.token}`);
    if (!a.ok) throw new Error('auth failed');
    const lost = store.rotate(a.device).token;
    t += 30_000;
    const viaOld = store.authenticate(`Bearer ${r.token}`);
    if (!viaOld.ok) throw new Error('old token refused in grace');
    const { token: third } = store.rotate(viaOld.device);
    expect(store.authenticate(`Bearer ${lost}`).ok).toBe(false); // replaced
    expect(store.authenticate(`Bearer ${third}`).ok).toBe(true);
    t += 30_000; // grace from the first rotation ends now
    expect(store.authenticate(`Bearer ${r.token}`).ok).toBe(false);
    expect(store.authenticate(`Bearer ${third}`).ok).toBe(true);
  });

  it('revoking ends a rotation grace', () => {
    const r = pairNew(store.createPairingCode().code);
    if (!r.ok) throw new Error('pair failed');
    const a = store.authenticate(`Bearer ${r.token}`);
    if (!a.ok) throw new Error('auth failed');
    store.rotate(a.device);
    store.revoke(r.deviceId, null);
    expect(store.authenticate(`Bearer ${r.token}`).ok).toBe(false);
  });

  it('updates last_seen_at at most once a minute', () => {
    const r = pairNew(store.createPairingCode().code);
    if (!r.ok) throw new Error('pair failed');
    const t0 = t;
    t += 30_000;
    store.authenticate(`Bearer ${r.token}`);
    expect(store.get(r.deviceId)?.lastSeenAt).toBe(t0);
    t += 30_000;
    store.authenticate(`Bearer ${r.token}`);
    expect(store.get(r.deviceId)?.lastSeenAt).toBe(t);
  });

  it('audits pairing: codes made, devices paired, failed attempts', () => {
    const { code } = store.createPairingCode({ label: 'kitchen tablet' });
    pairNew(code);
    pairNew(code);
    const actions = audit().map((a) => a.action);
    expect(actions).toEqual(['pairing_code.created', 'device.paired', 'pair.failed']);
    expect(JSON.parse(audit()[0]?.detail ?? '{}')).toMatchObject({ label: 'kitchen tablet' });
    expect(JSON.parse(audit()[1]?.detail ?? '{}')).toMatchObject({ name: 'Pixel', platform: 'android', client: '100.64.0.7' });
    expect(JSON.parse(audit()[2]?.detail ?? '{}')).toMatchObject({ reason: 'used' });
  });

  it('prunes used and expired codes after a day', () => {
    const used = store.createPairingCode();
    pairNew(used.code);
    store.createPairingCode({ ttlMs: 1000 });
    t += 24 * 60 * 60_000 + 2000;
    store.createPairingCode(); // prunes on the way
    expect(db.prepare('SELECT count(*) AS n FROM pairing_codes').get()).toEqual({ n: 1 });
  });
});
