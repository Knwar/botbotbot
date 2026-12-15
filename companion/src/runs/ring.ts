import type { RunFrame } from './types.ts';

/**
 * The last `cap` events of one run, numbered 1, 2, 3, … (the run seq, the SSE
 * `id` on the app's run stream). Older events fall off the front.
 */
export class RunRing {
  readonly cap: number;
  private readonly items: (RunFrame | undefined)[];
  private head = 0; // index of the oldest
  private size = 0;
  private seq: number;
  /**
   * Set when the ring was started after the run's own start (the companion
   * restarted): the run seq the previous process reached (`runs.last_seq`).
   * Numbering continues above it, so ids the app already holds are never
   * reused, and nothing at or below it can be replayed: those events, and
   * any between the two processes, are not in this ring.
   */
  readonly resumedAt: number | null;

  constructor(cap: number, opts: { resumedAt?: number | null } = {}) {
    if (!Number.isInteger(cap) || cap < 1) throw new RangeError('ring cap must be a positive integer');
    const resumedAt = opts.resumedAt ?? null;
    if (resumedAt !== null && (!Number.isInteger(resumedAt) || resumedAt < 0)) {
      throw new RangeError('resumedAt must be a non-negative integer');
    }
    this.cap = cap;
    this.items = new Array<RunFrame | undefined>(cap);
    this.resumedAt = resumedAt;
    this.seq = resumedAt ?? 0;
  }

  /** The seq of the newest event (0 before any; `resumedAt` before any after a restart). */
  get lastSeq(): number {
    return this.seq;
  }

  get length(): number {
    return this.size;
  }

  push(event: string, data: string): RunFrame {
    this.seq += 1;
    const frame: RunFrame = { id: this.seq, event, data };
    if (this.size < this.cap) {
      this.items[(this.head + this.size) % this.cap] = frame;
      this.size += 1;
    } else {
      this.items[this.head] = frame;
      this.head = (this.head + 1) % this.cap;
    }
    return frame;
  }

  /**
   * Events after `lastId` (0 = from the start), or null when the ring cannot
   * give them all: the ID is older than the ring, newer than the run's seq,
   * or at or below the seq a resumed ring started from.
   */
  after(lastId: number): RunFrame[] | null {
    if (!Number.isInteger(lastId) || lastId < 0 || lastId > this.seq) return null;
    if (this.resumedAt !== null && lastId <= this.resumedAt) return null;
    const firstSeq = this.seq - this.size + 1;
    if (lastId < firstSeq - 1) return null;
    const out: RunFrame[] = [];
    for (let i = lastId - firstSeq + 1; i < this.size; i++) {
      const f = this.items[(this.head + i) % this.cap];
      if (f !== undefined) out.push(f);
    }
    return out;
  }
}
