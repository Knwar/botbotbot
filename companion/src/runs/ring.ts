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
  private seq = 0;
  /**
   * The ring was started after the run's own start (companion restarted), so
   * events before its first one are unknown: nothing before it can be replayed.
   */
  readonly partial: boolean;

  constructor(cap: number, opts: { partial?: boolean } = {}) {
    if (!Number.isInteger(cap) || cap < 1) throw new RangeError('ring cap must be a positive integer');
    this.cap = cap;
    this.items = new Array<RunFrame | undefined>(cap);
    this.partial = opts.partial ?? false;
  }

  /** The seq of the newest event (0 before any). */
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
   * give them all: the ID is older than the ring, newer than the run's seq
   * (from before a restart), or the ring is partial and `lastId` precedes it.
   */
  after(lastId: number): RunFrame[] | null {
    if (!Number.isInteger(lastId) || lastId < 0 || lastId > this.seq) return null;
    // A partial ring never holds the run's start, so "from the start" cannot be replayed.
    if (this.partial && lastId === 0) return null;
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
