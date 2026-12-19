/**
 * Pinned to hermes-mobile-app-connector 2.0.3. The relay contract is the
 * connector's own behaviour, not a published API (CONTRACT.md), so:
 *
 * - always: the recorded bodies still have the 2.0.3 shape, and the largest
 *   body 2.0.3 can send still fits one ntfy message;
 * - with CONNECTOR_DIR set (relay/live/run.sh sets it to the connector Hermes
 *   installed): the connector is 2.0.3 and the files the contract was read
 *   from are byte for byte the ones checked. Any upgrade fails here.
 */
import { createHash } from 'node:crypto';
import { existsSync, readFileSync } from 'node:fs';
import { join } from 'node:path';
import { describe, expect, it } from 'vitest';
import { envelope } from '../../src/envelope.ts';
import { TESTED_CONNECTOR } from '../../src/server.ts';
import { fixtures, recorded } from '../support/recorded.ts';

const pin = JSON.parse(readFileSync(new URL('pin.json', fixtures), 'utf8')) as { version: string; sha: string; sha256: Record<string, string> };

/** push/privacy.py:103-104: the kinds a 2.0.3 body can carry. */
const KINDS = ['reply', 'approval', 'clarify', 'input', 'sudo', 'secret', 'turn_error', 'credits', 'delivery', 'system'];

describe('connector 2.0.3 contract', () => {
  it('is the version the relay says it was checked against', () => {
    expect(pin.version).toBe('2.0.3');
    expect(TESTED_CONNECTOR).toBe(`hermes-mobile-app-connector/${pin.version}`);
  });

  it('recorded bodies have the 2.0.3 shape', () => {
    for (const { path, body } of recorded) {
      expect(path).toBe('/notify');
      for (const key of Object.keys(body)) expect(['title', 'body', 'kind', 'hermes', 'thread_id']).toContain(key);
      expect(KINDS).toContain(body.kind);
      for (const key of Object.keys(body.hermes)) expect(['session_id', 'source', 'is_subagent', 'desktop_active', 'sealed', 'event_id', 'private_preview_unavailable']).toContain(key);
      expect(body.hermes.sealed).toEqual({ v: 1, data: expect.stringMatching(/^[A-Za-z0-9+/]+=*$/) as unknown });
      expect(body.hermes.event_id).toMatch(/^[0-9a-f]{64}$/);
    }
  });

  it('the largest body 2.0.3 can send fits one ntfy message whole', () => {
    // push/privacy.py:123-160: sealed plaintext at most 2000 bytes, so 12 + 2000 + 16 bytes in base64;
    // a session id of at most 256 characters; HMAC-SHA256 hex event and thread ids.
    const largest = {
      title: 'Hermes Agent', body: 'New activity. Open Hermes Agent to view.', kind: 'turn_error',
      hermes: { session_id: 's'.repeat(256), source: 'subagent', is_subagent: true, desktop_active: false, sealed: { v: 1, data: 'A'.repeat(Math.ceil((12 + 2000 + 16) / 3) * 4) }, event_id: 'e'.repeat(64) },
      thread_id: 't'.repeat(64),
    };
    const e = envelope(largest, 'f'.repeat(64), 4096);
    expect(e.fit).toBe('full');
    expect(e.bytes).toBeLessThan(4096);
  });

  const dir = process.env.CONNECTOR_DIR;
  it.skipIf(dir === undefined || dir === '')('the installed connector is 2.0.3, unchanged (CONNECTOR_DIR)', () => {
    const root = dir ?? '';
    expect(existsSync(join(root, 'plugin.yaml')), `no plugin.yaml in ${root}`).toBe(true);
    const version = /^version:\s*"?([^"\n]+)"?/m.exec(readFileSync(join(root, 'plugin.yaml'), 'utf8'))?.[1];
    expect(version, 'connector version changed: check relay/CONTRACT.md again').toBe(pin.version);
    for (const [file, hash] of Object.entries(pin.sha256)) {
      const got = createHash('sha256').update(readFileSync(join(root, file))).digest('hex');
      expect(got, `${file} changed since 2.0.3 was checked`).toBe(hash);
    }
  });
});
