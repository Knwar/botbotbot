import { mkdtempSync, readFileSync, rmSync, statSync, writeFileSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
import { afterEach, describe, expect, it } from 'vitest';
import { ConfigError, loadConfig } from '../../src/config.ts';
import { envelope } from '../../src/envelope.ts';
import { checkEndpoint } from '../../src/ntfy.ts';
import { installId, Store, StoreFullError } from '../../src/store.ts';
import { KEY } from '../support/harness.ts';

describe('config', () => {
  it('has defaults and uses the public ntfy address when no inner one is set', () => {
    const c = loadConfig({ NTFY_PUBLIC_URL: 'https://box.example.ts.net:8443' });
    expect(c.port).toBe(8088);
    expect(c.ntfyUrl.href).toBe('https://box.example.ts.net:8443/');
    expect(c.ntfyAuth).toBeNull();
    expect(c.registerToken).toBeNull();
    expect(c.maxMessageBytes).toBe(4096);
  });

  it('builds the ntfy login', () => {
    const c = loadConfig({ NTFY_PUBLIC_URL: 'https://n.example', NTFY_URL: 'http://ntfy:80', NTFY_USER: 'relay', NTFY_PASSWORD: 'pw' });
    expect(c.ntfyAuth).toBe(`Basic ${Buffer.from('relay:pw').toString('base64')}`);
    expect(c.ntfyUrl.origin).toBe('http://ntfy');
  });

  it('refuses bad settings', () => {
    expect(() => loadConfig({})).toThrow(ConfigError);
    expect(() => loadConfig({ NTFY_PUBLIC_URL: 'ftp://x' })).toThrow(/http/);
    expect(() => loadConfig({ NTFY_PUBLIC_URL: 'https://x', NTFY_USER: 'u' })).toThrow(/both/);
    expect(() => loadConfig({ NTFY_PUBLIC_URL: 'https://x', PORT: 'abc' })).toThrow(/PORT/);
    expect(() => loadConfig({ NTFY_PUBLIC_URL: 'https://x', MAX_MESSAGE_BYTES: '100' })).toThrow(/MAX_MESSAGE_BYTES/);
  });
});

describe('endpoint check', () => {
  const ntfy = new URL('https://box.example.ts.net:8443');
  it('takes a /up topic on our ntfy, with or without ?up=1', () => {
    expect(checkEndpoint('https://box.example.ts.net:8443/upAbC_12-3?up=1', ntfy)).toBe('https://box.example.ts.net:8443/upAbC_12-3?up=1');
    expect(checkEndpoint('https://box.example.ts.net:8443/upAbC', ntfy)).toBe('https://box.example.ts.net:8443/upAbC');
  });
  it.each([
    'https://evil.example/upAbC',
    'http://box.example.ts.net:8443/upAbC',
    'https://box.example.ts.net/upAbC',
    'https://box.example.ts.net:8443/hermes-out',
    'https://box.example.ts.net:8443/upAbC/json',
    'https://box.example.ts.net:8443/upAbC?up=1&x=2',
    'https://u:p@box.example.ts.net:8443/upAbC',
    'https://box.example.ts.net:8443/upAbC#x',
    'not a url',
  ])('refuses %s', (e) => {
    expect(checkEndpoint(e, ntfy)).toBeNull();
  });
  it('refuses what is not a string', () => {
    expect(checkEndpoint(42, ntfy)).toBeNull();
  });
});

describe('store', () => {
  let dir = '';
  afterEach(() => {
    rmSync(dir, { recursive: true, force: true });
  });
  const open = (max = 3) => new Store(dir, { maxInstalls: 2, maxEndpointsPerInstall: max });

  it('files endpoints under the hash of the key, never the key, in a 0600 file', () => {
    dir = mkdtempSync(join(tmpdir(), 'relay-store-'));
    const id = installId(KEY);
    expect(id).toMatch(/^[0-9a-f]{64}$/);
    expect(open().add(id, 'https://n/upA')).toBe(1);
    const file = readFileSync(join(dir, 'installs.json'), 'utf8');
    expect(file).not.toContain(KEY);
    expect(file).toContain(id);
    expect(statSync(join(dir, 'installs.json')).mode & 0o777).toBe(0o600);
    expect(open().endpoints(id)).toEqual(['https://n/upA']);
  });

  it('adds once, drops the oldest past the limit, forgets an empty install', () => {
    dir = mkdtempSync(join(tmpdir(), 'relay-store-'));
    const s = open(2);
    s.add('a', 'https://n/up1');
    s.add('a', 'https://n/up1');
    s.add('a', 'https://n/up2');
    expect(s.add('a', 'https://n/up3')).toBe(2);
    expect(s.endpoints('a')).toEqual(['https://n/up2', 'https://n/up3']);
    expect(s.remove('a', ['https://n/up2', 'https://n/up3'])).toBe(0);
    expect(s.size).toBe(0);
    expect(open().size).toBe(0);
  });

  it('refuses a new install when full', () => {
    dir = mkdtempSync(join(tmpdir(), 'relay-store-'));
    const s = open();
    s.add('a', 'https://n/up1');
    s.add('b', 'https://n/up1');
    expect(() => s.add('c', 'https://n/up1')).toThrow(StoreFullError);
    expect(s.add('a', 'https://n/up2')).toBe(2);
  });

  it('refuses a file it does not know', () => {
    dir = mkdtempSync(join(tmpdir(), 'relay-store-'));
    writeFileSync(join(dir, 'installs.json'), '{"v":2}');
    expect(() => open()).toThrow(/unknown format/);
  });
});

describe('envelope', () => {
  const sealed = { v: 1, data: 'A'.repeat(2704) };
  const body = {
    title: 'Hermes Agent', body: 'New activity. Open Hermes Agent to view.', kind: 'approval',
    hermes: { session_id: 'run_1', sealed, event_id: 'e'.repeat(64) }, thread_id: 't'.repeat(64),
  };

  it('sends the body whole when it fits, with the install id', () => {
    const e = envelope(body, 'ab'.repeat(32), 4096);
    expect(e.fit).toBe('full');
    expect(JSON.parse(e.text)).toEqual({ ...body, relay: { v: 1, install_id: 'ab'.repeat(32), fit: 'full' } });
    expect(e.bytes).toBe(Buffer.byteLength(e.text));
  });

  it('drops only the clear text when the body is too big, keeping the sealed data', () => {
    const big = { ...body, body: 'é'.repeat(1000), subtitle: 'x'.repeat(500) };
    const e = envelope(big, 'id', 4096);
    expect(e.fit).toBe('sealed');
    expect(e.bytes).toBeLessThanOrEqual(4096);
    expect(JSON.parse(e.text)).toEqual({ kind: 'approval', hermes: body.hermes, thread_id: body.thread_id, relay: { v: 1, install_id: 'id', fit: 'sealed' } });
  });

  it('falls back to an "open the app" notice with the session and event ids', () => {
    const huge = { ...body, hermes: { ...body.hermes, sealed: { v: 1, data: 'A'.repeat(5000) } } };
    const e = envelope(huge, 'id', 4096);
    expect(e.fit).toBe('minimal');
    expect(JSON.parse(e.text)).toEqual({ kind: 'approval', hermes: { session_id: 'run_1', event_id: body.hermes.event_id }, relay: { v: 1, install_id: 'id', fit: 'minimal' } });
  });

  it('keeps even the minimal notice small with the longest ids', () => {
    const e = envelope({ kind: 'k'.repeat(500), hermes: { session_id: 's'.repeat(9000), event_id: 'e'.repeat(9000), sealed: 'x'.repeat(9000) } }, 'f'.repeat(64), 1024);
    expect(e.fit).toBe('minimal');
    expect(e.bytes).toBeLessThanOrEqual(1024);
  });
});
