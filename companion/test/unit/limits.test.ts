import { describe, expect, it, vi } from 'vitest';
import { routePolicies } from '../../src/auth/hook.ts';
import { StreamRegistry } from '../../src/devices/streams.ts';
import { TrustedProxies } from '../../src/http/proxies.ts';
import { RateLimiter } from '../../src/http/ratelimit.ts';
import { loadContract } from '../../src/http/contract.ts';

describe('RateLimiter', () => {
  it('counts per key in a fixed window', () => {
    let t = 0;
    const l = new RateLimiter(2, 60_000, () => t);
    expect(l.hit('a')).toEqual({ ok: true });
    expect(l.hit('a')).toEqual({ ok: true });
    expect(l.hit('a')).toEqual({ ok: false, retryAfter: 60 });
    expect(l.hit('b')).toEqual({ ok: true }); // another client has its own bucket
    t = 45_500;
    expect(l.hit('a')).toEqual({ ok: false, retryAfter: 15 });
    t = 60_000;
    expect(l.hit('a')).toEqual({ ok: true });
  });
});

describe('TrustedProxies', () => {
  it('trusts listed IPs and CIDRs, only at hop 0', () => {
    const p = new TrustedProxies(['172.18.0.5', '10.1.0.0/16', 'fd00::/8']);
    expect(p.trust('172.18.0.5', 0)).toBe(true);
    expect(p.trust('::ffff:172.18.0.5', 0)).toBe(true);
    expect(p.trust('10.1.200.3', 0)).toBe(true);
    expect(p.trust('fd00::1', 0)).toBe(true);
    expect(p.trust('172.18.0.6', 0)).toBe(false);
    expect(p.trust('172.18.0.5', 1)).toBe(false);
  });

  it('resolves service names and re-resolves on refresh', async () => {
    let addrs = ['172.18.0.9'];
    const resolve = vi.fn((name: string) => (name === 'tailscale' ? Promise.resolve(addrs) : Promise.reject(new Error('ENOTFOUND'))));
    const p = new TrustedProxies(['tailscale', 'caddy'], resolve);
    expect(p.empty).toBe(false);
    expect(p.trust('172.18.0.9', 0)).toBe(false); // not resolved yet
    await p.refresh();
    expect(p.trust('172.18.0.9', 0)).toBe(true);
    addrs = ['172.18.0.10'];
    await p.refresh();
    expect(p.trust('172.18.0.9', 0)).toBe(false);
    expect(p.trust('172.18.0.10', 0)).toBe(true);
  });

  it('is empty with no entries', () => {
    expect(new TrustedProxies([]).empty).toBe(true);
  });
});

describe('StreamRegistry', () => {
  it('closes every stream of a device and forgets ended ones', () => {
    const r = new StreamRegistry();
    const closed: string[] = [];
    r.open('d1', () => closed.push('a'));
    const endB = r.open('d1', () => closed.push('b'));
    r.open('d2', () => closed.push('c'));
    endB();
    expect(r.count('d1')).toBe(1);
    expect(r.closeDevice('d1')).toBe(1);
    expect(closed).toEqual(['a']);
    expect(r.count()).toBe(1);
  });

  it('watch closes streams of devices revoked elsewhere', () => {
    vi.useFakeTimers();
    try {
      const r = new StreamRegistry();
      let closed = 0;
      r.open('d1', () => closed++);
      r.open('d2', () => closed++);
      const revoked = vi.fn((ids: string[]) => ids.filter((id) => id === 'd2'));
      r.watch(revoked, 1000);
      vi.advanceTimersByTime(1000);
      expect(revoked).toHaveBeenCalledWith(['d1', 'd2']);
      expect(closed).toBe(1);
      expect(r.devices()).toEqual(['d1']);
      r.unwatch();
    } finally {
      vi.useRealTimers();
    }
  });
});

describe('routePolicies', () => {
  it('reads x-scope from the real contract', () => {
    const p = routePolicies(loadContract());
    expect(p.get('getHealth')).toEqual({ public: true });
    expect(p.get('pair')).toEqual({ public: true });
    expect(p.get('listDevices')).toEqual({ public: false, scope: 'admin' });
    expect(p.get('revokeDevice')).toEqual({ public: false, scope: 'admin' });
    expect(p.get('rotateToken')).toEqual({ public: false, scope: 'any' });
  });

  it('refuses an operation that is neither public nor scoped', () => {
    const doc = (op: Record<string, unknown>) => ({ paths: { '/x': { get: { operationId: 'x', responses: {}, ...op } } } });
    expect(() => routePolicies(doc({}))).toThrow(/GET \/x needs x-scope/);
    expect(() => routePolicies(doc({ 'x-scope': 'root' }))).toThrow(/needs x-scope/);
    expect(() => routePolicies(doc({ security: [], 'x-scope': 'chat' }))).toThrow(/public/);
    expect(routePolicies(doc({ 'x-scope': 'approve' })).get('x')).toEqual({ public: false, scope: 'approve' });
  });
});
