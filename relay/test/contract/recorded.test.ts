/**
 * Replays every /notify body that hermes-mobile-app-connector 2.0.3 really sent
 * (recorded against Hermes 1.0.3, fixtures/connector-2.0.3) through the relay
 * into a stand-in UnifiedPush endpoint, as the connector sends it, and checks
 * what the phone gets: the same body, under ntfy's size limit, still sealed
 * and still opening with the pairing's preview key.
 */
import { afterAll, beforeAll, describe, expect, it } from 'vitest';
import { installId } from '../../src/store.ts';
import { fakeNtfy, post, startRelay, type Relay } from '../support/harness.ts';
import { openSealed, pair, recorded } from '../support/recorded.ts';

let ntfy: Awaited<ReturnType<typeof fakeNtfy>>;
let relay: Relay;

beforeAll(async () => {
  ntfy = await fakeNtfy();
  relay = await startRelay(ntfy.url);
  await post(`${relay.url}/register`, { install_key: pair.install_key, endpoint: `${ntfy.url}/upRecordedPhone?up=1` });
});
afterAll(async () => {
  await relay.close();
  await ntfy.close();
});

describe('recorded connector 2.0.3 pushes', () => {
  it('has the approval, reply and delivery kinds', () => {
    expect(new Set(recorded.map((r) => r.body.kind))).toEqual(new Set(['approval', 'reply', 'delivery']));
    expect(installId(pair.install_key)).toBe(pair.install_id);
  });

  it.each(recorded.map((r, i) => [i, r.body.kind, r] as const))('#%i %s arrives whole, under 4096 bytes, and opens', async (_i, kind, r) => {
    const before = ntfy.published.length;
    // The connector's own request (push/adapter.py:140-151).
    const res = await post(`${relay.url}${r.path}`, r.body, { authorization: `Bearer ${pair.install_key}`, 'user-agent': 'hermes-mobile-app-connector/2.0.3' });
    expect(res).toEqual({ status: 200, json: { status: 'sent', sent: 1, failed: 0, pruned: 0, filtered: 0 } });

    const got = ntfy.published.slice(before);
    expect(got).toHaveLength(1);
    expect(got[0]?.path).toBe('/upRecordedPhone?up=1');
    const text = got[0]?.text ?? '';
    expect(Buffer.byteLength(text)).toBeLessThanOrEqual(4096);
    const message = JSON.parse(text) as typeof r.body & { relay: { install_id: string } };
    expect(message).toEqual({ ...r.body, relay: { v: 1, install_id: pair.install_id, fit: 'full' } });

    const sealed = message.hermes.sealed;
    expect(sealed?.v).toBe(1);
    // The app picks the pairing by the install id the relay adds.
    const opened = openSealed(sealed?.data ?? '', pair.preview_key, message.relay.install_id);
    expect(opened).toMatchObject({ hermes: { profile: 'default' } });
    expect(typeof opened.body).toBe('string');
    // The kinds the app files by: the sealed kind (agent_end for a finished turn) or the public one.
    expect([kind, 'agent_end']).toContain((opened.hermes as { kind: string }).kind);
  });
});
