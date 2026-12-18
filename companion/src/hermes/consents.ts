import type { HermesMode } from '../config.ts';
import type { Db } from '../db/db.ts';

/**
 * Changes to an existing Hermes the companion makes only with the user's
 * say-so (docs/design/existing-hermes.md, "Writes"). The bundled Hermes is the
 * companion's own: everything is allowed there, as before.
 */
export const CONSENTS = ['share_endpoints', 'mcp_sign_in_redirect'] as const;
export type ConsentName = (typeof CONSENTS)[number];

export function isConsent(name: string): name is ConsentName {
  return (CONSENTS as readonly string[]).includes(name);
}

export class Consents {
  private readonly db: Db;
  private readonly mode: HermesMode;
  private readonly now: () => number;

  constructor(db: Db, mode: HermesMode, now: () => number = Date.now) {
    this.db = db;
    this.mode = mode;
    this.now = now;
  }

  granted(name: ConsentName): boolean {
    if (this.mode === 'bundled') return true;
    return this.db.prepare('SELECT 1 FROM hermes_consents WHERE name = ?').get(name) !== undefined;
  }

  set(name: ConsentName, granted: boolean, deviceId: string | null): void {
    if (granted) {
      this.db.prepare('INSERT INTO hermes_consents (name, granted_at, device_id) VALUES (?, ?, ?) ON CONFLICT(name) DO UPDATE SET granted_at = excluded.granted_at, device_id = excluded.device_id').run(name, this.now(), deviceId);
    } else {
      this.db.prepare('DELETE FROM hermes_consents WHERE name = ?').run(name);
    }
  }

  list(): { name: ConsentName; granted: boolean }[] {
    return CONSENTS.map((name) => ({ name, granted: this.granted(name) }));
  }
}
