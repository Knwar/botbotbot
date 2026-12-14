import { lookup } from 'node:dns/promises';
import { BlockList, isIP } from 'node:net';

/**
 * The proxies whose X-Forwarded-For the companion believes (§4): the TLS
 * front only (the Tailscale sidecar, or Caddy). Entries are IPs, CIDRs or
 * Compose service names; names are resolved at start and every
 * `refreshMs` after, since a container's address changes when it restarts.
 *
 * Only the immediate peer is trusted (hop 0), so the client address is the
 * one the front appended, never a value the client wrote into the header.
 */
export class TrustedProxies {
  private readonly static_: BlockList;
  private resolved = new Set<string>();
  private readonly names: string[];
  private timer: NodeJS.Timeout | undefined;
  private readonly resolve: (name: string) => Promise<string[]>;

  constructor(entries: readonly string[], resolve: (name: string) => Promise<string[]> = resolveAll) {
    this.static_ = new BlockList();
    this.names = [];
    this.resolve = resolve;
    for (const e of entries) {
      const [addr = '', bits] = e.split('/');
      const family = isIP(addr);
      if (family === 0) {
        this.names.push(e);
      } else if (bits === undefined) {
        this.static_.addAddress(addr, family === 6 ? 'ipv6' : 'ipv4');
      } else {
        this.static_.addSubnet(addr, Number(bits), family === 6 ? 'ipv6' : 'ipv4');
      }
    }
  }

  get empty(): boolean {
    return this.names.length === 0 && this.static_.rules.length === 0;
  }

  /** For Fastify's `trustProxy`. */
  readonly trust = (address: string, hop: number): boolean => {
    if (hop !== 0) return false;
    const addr = unmap(address);
    if (this.resolved.has(addr)) return true;
    const family = isIP(addr);
    return family !== 0 && this.static_.check(addr, family === 6 ? 'ipv6' : 'ipv4');
  };

  async refresh(): Promise<void> {
    if (this.names.length === 0) return;
    const next = new Set<string>();
    for (const name of this.names) {
      try {
        for (const a of await this.resolve(name)) next.add(unmap(a));
      } catch {
        // A front that is not running (e.g. the caddy profile is off) resolves to nothing.
      }
    }
    this.resolved = next;
  }

  async start(refreshMs = 30_000): Promise<void> {
    await this.refresh();
    if (this.names.length === 0) return;
    this.timer = setInterval(() => void this.refresh(), refreshMs);
    this.timer.unref();
  }

  stop(): void {
    if (this.timer !== undefined) clearInterval(this.timer);
    this.timer = undefined;
  }
}

function unmap(address: string): string {
  return address.startsWith('::ffff:') && isIP(address.slice(7)) === 4 ? address.slice(7) : address;
}

async function resolveAll(name: string): Promise<string[]> {
  return (await lookup(name, { all: true })).map((r) => r.address);
}
