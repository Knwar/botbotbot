import type { Db } from '../../src/db/db.ts';
import { DeviceStore, type Scope } from '../../src/devices/devices.ts';

/** Pairs a device straight through the store; returns its bearer header. */
export function pairedDevice(db: Db, scopes: Scope[] = ['chat', 'approve', 'admin']): { authorization: string } {
  const store = new DeviceStore(db);
  const { code } = store.createPairingCode({ scopes });
  const result = store.pair({ code, deviceName: 'test phone', platform: 'ios' });
  if (!result.ok) throw new Error(`pairing failed: ${result.reason}`);
  return { authorization: `Bearer ${result.token}` };
}
