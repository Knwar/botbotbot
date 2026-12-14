import type { Clock } from '../devices/devices.ts';

export type LimitResult = { ok: true } | { ok: false; retryAfter: number };

/**
 * A fixed-window counter per key (a client address or a device ID): at most
 * `limit` hits per `windowMs`. In memory: the companion is one process, and a
 * restart forgetting the counts is harmless at these limits.
 */
export class RateLimiter {
  private readonly hits = new Map<string, { count: number; resetAt: number }>();
  readonly limit: number;
  readonly windowMs: number;
  private readonly now: Clock;

  constructor(limit: number, windowMs: number, now: Clock = Date.now) {
    this.limit = limit;
    this.windowMs = windowMs;
    this.now = now;
  }

  hit(key: string): LimitResult {
    const now = this.now();
    let w = this.hits.get(key);
    if (w === undefined || w.resetAt <= now) {
      if (this.hits.size >= 10_000) this.prune(now);
      w = { count: 0, resetAt: now + this.windowMs };
      this.hits.set(key, w);
    }
    w.count++;
    if (w.count <= this.limit) return { ok: true };
    return { ok: false, retryAfter: Math.max(1, Math.ceil((w.resetAt - now) / 1000)) };
  }

  private prune(now: number): void {
    for (const [k, w] of this.hits) if (w.resetAt <= now) this.hits.delete(k);
  }
}
