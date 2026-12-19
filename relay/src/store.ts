import { createHash } from 'node:crypto';
import { mkdirSync, readFileSync, renameSync, writeFileSync } from 'node:fs';
import { join } from 'node:path';

/**
 * Install keys and the phone endpoints registered for each, in one JSON file.
 * Keys are never stored: an install is filed under the SHA-256 of its key,
 * which is the `install_id` the connector itself reports.
 */
interface Install {
  endpoints: { url: string; added_at: number }[];
}

interface FileShape {
  v: 1;
  installs: Record<string, Install>;
}

/** The connector's own rule for an install key (push/pairing.py:55). */
export const INSTALL_KEY = /^[A-Za-z0-9_-]{32,256}$/;

export function installId(installKey: string): string {
  return createHash('sha256').update(installKey, 'utf8').digest('hex');
}

export class StoreFullError extends Error {
  override name = 'StoreFullError';
}

export class Store {
  private readonly path: string;
  private readonly installs: Map<string, Install>;
  private readonly maxInstalls: number;
  private readonly maxEndpoints: number;

  constructor(dataDir: string, limits: { maxInstalls: number; maxEndpointsPerInstall: number }) {
    mkdirSync(dataDir, { recursive: true, mode: 0o700 });
    this.path = join(dataDir, 'installs.json');
    this.maxInstalls = limits.maxInstalls;
    this.maxEndpoints = limits.maxEndpointsPerInstall;
    this.installs = new Map(Object.entries(this.read().installs));
  }

  private read(): FileShape {
    let text: string;
    try {
      text = readFileSync(this.path, 'utf8');
    } catch (err) {
      if ((err as NodeJS.ErrnoException).code === 'ENOENT') return { v: 1, installs: {} };
      throw err;
    }
    const data = JSON.parse(text) as Partial<FileShape> | null;
    if (data?.v !== 1 || typeof data.installs !== 'object') throw new Error(`${this.path} has an unknown format`);
    return data as FileShape;
  }

  /** Writes the whole file again, atomically (small: a few hundred bytes per phone). */
  private save(): void {
    const data: FileShape = { v: 1, installs: Object.fromEntries(this.installs) };
    const tmp = `${this.path}.${String(process.pid)}.tmp`;
    writeFileSync(tmp, JSON.stringify(data) + '\n', { mode: 0o600 });
    renameSync(tmp, this.path);
  }

  get size(): number {
    return this.installs.size;
  }

  endpoints(id: string): string[] {
    return this.installs.get(id)?.endpoints.map((e) => e.url) ?? [];
  }

  /** Adds an endpoint (idempotent); past the limit the oldest one goes. Returns the count. */
  add(id: string, endpoint: string, now = Date.now()): number {
    let install = this.installs.get(id);
    if (install === undefined) {
      if (this.installs.size >= this.maxInstalls) throw new StoreFullError('the relay holds as many installs as it may');
      install = { endpoints: [] };
      this.installs.set(id, install);
    }
    if (!install.endpoints.some((e) => e.url === endpoint)) {
      install.endpoints.push({ url: endpoint, added_at: now });
      while (install.endpoints.length > this.maxEndpoints) install.endpoints.shift();
      this.save();
    }
    return install.endpoints.length;
  }

  /** Removes endpoints; an install left with none is forgotten. Returns how many remain. */
  remove(id: string, endpoints: string[]): number {
    const install = this.installs.get(id);
    if (install === undefined) return 0;
    const before = install.endpoints.length;
    install.endpoints = install.endpoints.filter((e) => !endpoints.includes(e.url));
    if (install.endpoints.length === 0) this.installs.delete(id);
    if (install.endpoints.length !== before) this.save();
    return install.endpoints.length;
  }
}
