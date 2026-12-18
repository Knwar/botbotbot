import { describe, expect, it } from 'vitest';
import { decide, decidePairing, type PolicyDevice, type PolicyEvent } from '../../src/policy/decide.ts';

const NOW = Date.UTC(2026, 11, 14, 12);

const dev = (id: string, scopes: PolicyDevice['scopes'], over: Partial<PolicyDevice> = {}): PolicyDevice => ({
  id,
  scopes,
  revoked: false,
  hasPush: true,
  alreadyPushed: false,
  ...over,
});
const ev = (kind: string, over: Partial<PolicyEvent> = {}): PolicyEvent => ({
  kind,
  inboxItemId: 'item-1',
  botId: 'default',
  runId: 'run-1',
  answerable: true,
  expiresAt: NOW + 60_000,
  ...over,
});

const phone = dev('phone', ['chat', 'approve', 'admin']);
const chatOnly = dev('chat-only', ['chat']);
const approveOnly = dev('approve-only', ['approve']);
const all = [phone, chatOnly, approveOnly];

describe('decide(): event kind × device scope', () => {
  it('approval.requested: high priority, with actions, to devices with scope approve', () => {
    expect(decide(ev('approval.requested'), all, NOW)).toEqual([
      { deviceId: 'phone', kind: 'approval', inboxItemId: 'item-1', priority: 'high', actions: true },
      { deviceId: 'approve-only', kind: 'approval', inboxItemId: 'item-1', priority: 'high', actions: true },
    ]);
  });

  it('clarify.requested: high priority, no actions, to devices with scope approve', () => {
    expect(decide(ev('clarify.requested'), all, NOW)).toEqual([
      { deviceId: 'phone', kind: 'clarify', inboxItemId: 'item-1', priority: 'high', actions: false },
      { deviceId: 'approve-only', kind: 'clarify', inboxItemId: 'item-1', priority: 'high', actions: false },
    ]);
  });

  it('run.failed: default priority, no actions, to devices with scope chat', () => {
    expect(decide(ev('run.failed', { expiresAt: null }), all, NOW)).toEqual([
      { deviceId: 'phone', kind: 'failure', inboxItemId: 'item-1', priority: 'default', actions: false },
      { deviceId: 'chat-only', kind: 'failure', inboxItemId: 'item-1', priority: 'default', actions: false },
    ]);
  });

  it.each([
    'run.started',
    'run.completed',
    'run.stopped',
    'approval.resolved',
    'approval.expired',
    'clarify.resolved',
    'inbox.changed',
    'device.revoked',
    'something.unknown',
  ])('%s is silent', (kind) => {
    expect(decide(ev(kind), all, NOW)).toEqual([]);
  });
});

describe('decide(): who is left out', () => {
  it('sends no push for an unanswerable item (approval or clarify)', () => {
    expect(decide(ev('approval.requested', { answerable: false }), all, NOW)).toEqual([]);
    expect(decide(ev('clarify.requested', { answerable: false }), all, NOW)).toEqual([]);
  });

  it('a failure is pushed whatever the answerable flag says (nothing to answer)', () => {
    expect(decide(ev('run.failed', { answerable: false }), [chatOnly], NOW)).toHaveLength(1);
  });

  it('leaves out revoked devices and devices without a push registration', () => {
    const devices = [dev('revoked', ['approve'], { revoked: true }), dev('no-push', ['approve'], { hasPush: false }), phone];
    expect(decide(ev('approval.requested'), devices, NOW).map((i) => i.deviceId)).toEqual(['phone']);
  });

  it('one push per inbox item per device: leaves out a device already pushed', () => {
    const devices = [dev('seen', ['approve'], { alreadyPushed: true }), phone];
    expect(decide(ev('approval.requested'), devices, NOW).map((i) => i.deviceId)).toEqual(['phone']);
  });

  it('does not push an item already past its expiry (or at it)', () => {
    expect(decide(ev('approval.requested', { expiresAt: NOW }), all, NOW)).toEqual([]);
    expect(decide(ev('approval.requested', { expiresAt: NOW - 1 }), all, NOW)).toEqual([]);
    expect(decide(ev('approval.requested', { expiresAt: NOW + 1 }), all, NOW)).toHaveLength(2);
  });

  it('does not push an event without an inbox item', () => {
    expect(decide(ev('approval.requested', { inboxItemId: null }), all, NOW)).toEqual([]);
  });

  it('is pure: the same input gives the same output and nothing is changed', () => {
    const devices = structuredClone(all);
    const event = ev('approval.requested');
    const a = decide(event, devices, NOW);
    expect(decide(event, devices, NOW)).toEqual(a);
    expect(devices).toEqual(all);
  });
});

describe('decidePairing(): who hears that someone asked to talk to a bot', () => {
  const dev = (id: string, scopes: PolicyDevice['scopes'], extra: Partial<PolicyDevice> = {}): PolicyDevice => ({ id, scopes, revoked: false, hasPush: true, alreadyPushed: false, ...extra });

  it('only devices that may approve, can be pushed to and are not revoked', () => {
    expect(
      decidePairing([
        dev('a', ['chat', 'approve']),
        dev('b', ['chat']),
        dev('c', ['approve'], { revoked: true }),
        dev('d', ['approve'], { hasPush: false }),
      ]),
    ).toEqual(['a']);
  });
});
