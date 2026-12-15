import type { Logger } from 'pino';
import type { Db } from '../db/db.ts';
import { EventBus } from '../events/bus.ts';
import { Normaliser } from '../events/normaliser.ts';
import type { ProfileStore } from '../hermes/profiles.ts';
import type { TestedHermes } from '../hermes/tested.ts';
import type { RunHub } from '../runs/hub.ts';
import { Resolver } from './resolver.ts';
import { Retrier } from './retry.ts';
import { InboxStore, type InboxRow } from './store.ts';

/** How often open items past `expires_at` are expired (§6). */
export const SWEEP_INTERVAL_MS = 5000;
/** How often events and spent tokens are pruned (§3). */
export const PRUNE_INTERVAL_MS = 60 * 60 * 1000;

export interface InboxServiceOptions {
  db: Db;
  hermesUrl: string;
  profiles: ProfileStore;
  tested: TestedHermes;
  log?: Logger;
  now?: () => number;
  fetch?: typeof fetch;
  /** The push policy hook; buildApp binds it late with normaliser.setOnItemCreated. */
  onItemCreated?: (item: InboxRow) => void;
  capMs?: number;
  sleep?: (ms: number) => Promise<void>;
}

/**
 * Events, inbox and resolver, wired together (spec §6). main.ts builds it
 * first so its `onEvent` can go into the RunHub; the app gets the same
 * instance.
 */
export class InboxService {
  readonly store: InboxStore;
  readonly bus: EventBus;
  readonly normaliser: Normaliser;
  readonly resolver: Resolver;
  private readonly o: InboxServiceOptions;
  private runs: RunHub | null = null;
  private retrier: Retrier | null = null;
  private timers: NodeJS.Timeout[] = [];
  private readonly now: () => number;

  constructor(o: InboxServiceOptions) {
    this.o = o;
    this.now = o.now ?? Date.now;
    this.store = new InboxStore(o.db, this.now);
    this.bus = new EventBus(o.db, this.now);
    this.normaliser = new Normaliser({
      db: o.db,
      store: this.store,
      bus: this.bus,
      tested: o.tested,
      approvalsTimeoutSec: () => o.profiles.approvalsTimeoutSec,
      now: this.now,
      ...(o.log === undefined ? {} : { log: o.log }),
      ...(o.onItemCreated === undefined ? {} : { onItemCreated: o.onItemCreated }),
    });
    this.resolver = new Resolver({
      store: this.store,
      bus: this.bus,
      hermesUrl: o.hermesUrl,
      profiles: o.profiles,
      now: this.now,
      ...(o.fetch === undefined ? {} : { fetch: o.fetch }),
      ...(o.capMs === undefined ? {} : { capMs: o.capMs }),
      ...(o.sleep === undefined ? {} : { sleep: o.sleep }),
      ...(o.log === undefined ? {} : { log: o.log }),
    });
  }

  /** The RunHub's `onEvent`. */
  readonly onEvent = (e: Parameters<Normaliser['onEvent']>[0]): void => {
    this.normaliser.onEvent(e);
  };

  /** Retry needs the RunHub (to track the run it starts); attached once the hub exists. */
  attach(runs: RunHub): void {
    this.runs = runs;
    this.retrier = new Retrier({
      db: this.o.db,
      store: this.store,
      runs,
      hermesUrl: this.o.hermesUrl,
      profiles: this.o.profiles,
      tested: this.o.tested,
      now: this.now,
      ...(this.o.fetch === undefined ? {} : { fetch: this.o.fetch }),
      ...(this.o.log === undefined ? {} : { log: this.o.log }),
    });
  }

  retry(itemId: string, deviceId: string | null, correlationId: string): Promise<{ runId: string | null }> {
    if (this.retrier === null) throw new Error('InboxService.attach(runs) has not been called');
    return this.retrier.retry(itemId, deviceId, correlationId);
  }

  /** Expires open items past `expires_at`; emits `approval.expired`. Returns how many. */
  sweep(): number {
    const due = this.store.due(this.now());
    let n = 0;
    for (const item of due) {
      if (this.store.answering.has(item.id)) continue; // the resolver is mid-call; Hermes decides
      if (!this.store.close(item.id, 'expired', null, { by: 'companion' })) continue;
      n++;
      if (item.runId !== null) this.store.resumeRun(item.botId, item.runId);
      this.bus.publish('approval.expired', item.botId, item.runId, { itemId: item.id, itemKind: item.kind });
      this.bus.publish('inbox.changed', item.botId, item.runId, { itemId: item.id, status: 'expired' });
    }
    return n;
  }

  /** Starts the expiry sweeper (every 5 s) and the hourly prune. */
  start(): void {
    this.stop();
    const unref = (t: NodeJS.Timeout): NodeJS.Timeout => t.unref();
    this.timers = [
      unref(setInterval(() => { this.guard('sweep', () => this.sweep()); }, SWEEP_INTERVAL_MS)),
      unref(setInterval(() => { this.guard('prune', () => this.bus.prune()); }, PRUNE_INTERVAL_MS)),
    ];
    this.guard('prune', () => this.bus.prune());
  }

  stop(): void {
    for (const t of this.timers) clearInterval(t);
    this.timers = [];
  }

  private guard(what: string, fn: () => unknown): void {
    try {
      fn();
    } catch (err) {
      this.o.log?.error({ err, job: what }, 'inbox job failed');
    }
  }

  get hub(): RunHub | null {
    return this.runs;
  }
}
