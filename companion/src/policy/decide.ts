import type { Scope } from '../devices/devices.ts';

/**
 * Notification policy (spec §6), phase 1: fixed rules, no settings. A pure
 * function, so phase 2 can add digest and quiet hours without touching the
 * senders.
 */

/** What the policy reads from a normalised event. Only these kinds can push. */
export type PolicyEventKind =
  | 'approval.requested'
  | 'clarify.requested'
  | 'run.failed'
  // Everything else the normaliser emits is silent; decide() takes any name.
  | (string & {});

export interface PolicyEvent {
  kind: PolicyEventKind;
  /** The inbox item the event created (null for events that make none). */
  inboxItemId: string | null;
  botId: string;
  runId: string | null;
  /** False for an item with no answer route (`unanswerable`): never pushed. */
  answerable: boolean;
  /** When the item stops being answerable, ms epoch; null when it never does. */
  expiresAt: number | null;
}

/** A device as the policy sees it. */
export interface PolicyDevice {
  id: string;
  scopes: readonly Scope[];
  revoked: boolean;
  /** Has a push registration the provider can deliver to. */
  hasPush: boolean;
  /** push_log already holds a push of this inbox item to this device. */
  alreadyPushed: boolean;
}

export type PushKind = 'approval' | 'clarify' | 'failure';

export interface PushIntent {
  deviceId: string;
  kind: PushKind;
  inboxItemId: string;
  priority: 'high' | 'default';
  /** Allow once / Deny buttons. Approvals only; never on a clarify or failure. */
  actions: boolean;
}

interface Rule {
  kind: PushKind;
  /** The scope a device needs to be told. */
  scope: Scope;
  priority: 'high' | 'default';
  actions: boolean;
  /** An unanswerable item cannot be acted on, so it is not pushed. */
  needsAnswerable: boolean;
}

const RULES: Readonly<Record<string, Rule>> = {
  'approval.requested': { kind: 'approval', scope: 'approve', priority: 'high', actions: true, needsAnswerable: true },
  'clarify.requested': { kind: 'clarify', scope: 'approve', priority: 'high', actions: false, needsAnswerable: true },
  'run.failed': { kind: 'failure', scope: 'chat', priority: 'default', actions: false, needsAnswerable: false },
};

/**
 * Which devices get a push for an event, and how. Immediate or silent only:
 * an approval, a clarify request or a failure goes out at once, whatever its
 * source; every other event is silent (seen in the app only).
 *
 * One push per inbox item per device: a device with `alreadyPushed` is left
 * out. Revoked devices and devices without a push registration are left out.
 * An item already past its expiry is not pushed.
 */
export function decide(event: PolicyEvent, devices: readonly PolicyDevice[], now: number): PushIntent[] {
  const rule = RULES[event.kind];
  if (rule === undefined) return [];
  if (event.inboxItemId === null) return [];
  if (rule.needsAnswerable && !event.answerable) return [];
  if (event.expiresAt !== null && event.expiresAt <= now) return [];

  const intents: PushIntent[] = [];
  for (const d of devices) {
    if (d.revoked || !d.hasPush || d.alreadyPushed) continue;
    if (!d.scopes.includes(rule.scope)) continue;
    intents.push({ deviceId: d.id, kind: rule.kind, inboxItemId: event.inboxItemId, priority: rule.priority, actions: rule.actions });
  }
  return intents;
}

/**
 * Which devices are told about a message Hermes sent on its own (a scheduled
 * job's result): every device that may chat and can be pushed to, at default
 * priority, with no buttons. A message is pushed once, when it arrives.
 */
export function decideMessage(devices: readonly PolicyDevice[]): string[] {
  return devices.filter((d) => !d.revoked && d.hasPush && d.scopes.includes('chat')).map((d) => d.id);
}

/**
 * Which devices are told that someone asked to talk to a bot on a messaging
 * platform (DM pairing): the devices that may approve, since approving gives
 * a stranger the bot. One push per request, when it is first seen.
 */
export function decidePairing(devices: readonly PolicyDevice[]): string[] {
  return devices.filter((d) => !d.revoked && d.hasPush && d.scopes.includes('approve')).map((d) => d.id);
}
