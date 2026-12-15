import { afterEach, beforeEach, describe, expect, it } from 'vitest';
import { openDb, type Db } from '../../src/db/db.ts';
import { RunHub, type HubEvent, type RunHubOptions } from '../../src/runs/hub.ts';
import { RunRing } from '../../src/runs/ring.ts';
import { formatSse, SseParser } from '../../src/runs/sse.ts';
import type { RunFrame } from '../../src/runs/types.ts';
import { startStubRunsHermes, type StubRunsHermes } from '../support/stub-hermes-runs.ts';

async function waitFor(cond: () => boolean, ms = 3000): Promise<void> {
  const until = Date.now() + ms;
  while (!cond()) {
    if (Date.now() > until) throw new Error('timed out waiting');
    await new Promise((r) => setTimeout(r, 5));
  }
}

/** Reads `n` frames from a run stream (fails after 3 s). */
async function take(it: AsyncIterator<RunFrame>, n: number): Promise<RunFrame[]> {
  const out: RunFrame[] = [];
  while (out.length < n) {
    const r = await Promise.race([it.next(), new Promise<never>((_, rej) => setTimeout(() => { rej(new Error(`got ${String(out.length)} of ${String(n)} frames`)); }, 3000))]);
    if (r.done === true) break;
    out.push(r.value);
  }
  return out;
}

function must<T>(v: T | null | undefined): T {
  if (v === null || v === undefined) throw new Error('missing');
  return v;
}

const data = (f: { data: string } | undefined): unknown => JSON.parse(must(f).data);

const profiles: RunHubOptions['profiles'] = {
  profile: (botId) => (botId === 'default' ? { botId, prefix: '', key: 'key-default' } : undefined),
  keyFor: (botId) => (botId === 'default' ? 'key-default' : null),
  onUnauthorized: () => false,
};

describe('RunRing', () => {
  it('numbers events per run and replays after an id', () => {
    const r = new RunRing(3);
    expect(r.after(0)).toEqual([]);
    r.push('a', '1');
    r.push('b', '2');
    expect(r.after(0)?.map((f) => f.id)).toEqual([1, 2]);
    expect(r.after(1)?.map((f) => f.id)).toEqual([2]);
    expect(r.after(2)).toEqual([]);
    expect(r.after(3)).toBeNull(); // newer than the run: from before a restart
  });

  it('drops the oldest past the cap; an id older than the ring has no replay', () => {
    const r = new RunRing(3);
    for (let i = 0; i < 5; i++) r.push('e', String(i));
    expect(r.length).toBe(3);
    expect(r.after(2)?.map((f) => f.id)).toEqual([3, 4, 5]);
    expect(r.after(1)).toBeNull();
    expect(r.after(0)).toBeNull();
  });

  it('a resumed ring (after a restart) never replays from the start', () => {
    const r = new RunRing(10, { resumedAt: 0 });
    expect(r.after(0)).toBeNull();
    r.push('e', 'x');
    expect(r.after(0)).toBeNull();
    expect(r.after(1)).toEqual([]);
  });

  it('a resumed ring continues the persisted seq and replays nothing at or below it', () => {
    const r = new RunRing(10, { resumedAt: 5 });
    expect(r.lastSeq).toBe(5);
    for (let i = 0; i < 6; i++) r.push('e', String(i));
    expect(r.lastSeq).toBe(11);
    for (const id of [0, 1, 4, 5]) expect(r.after(id)).toBeNull();
    expect(r.after(6)?.map((f) => f.id)).toEqual([7, 8, 9, 10, 11]);
    expect(() => new RunRing(10, { resumedAt: -1 })).toThrow(RangeError);
  });
});

describe('SSE', () => {
  it('parses split chunks, CRLF, multi-line data, comments and ids', () => {
    const p = new SseParser();
    expect(p.feed(': hi\r\nid: 7\r\nevent: run.step\r')).toEqual([]);
    expect(p.feed('\ndata: a\ndata: b\n')).toEqual([]);
    expect(p.feed('\nretry: 5\ndata: c\n\n')).toEqual([
      { id: '7', event: 'run.step', data: 'a\nb' },
      { id: null, event: 'message', data: 'c' },
    ]);
  });

  it('formats frames with the run seq as id', () => {
    expect(formatSse({ id: 3, event: 'x', data: 'a\nb' })).toBe('id: 3\nevent: x\ndata: a\ndata: b\n\n');
  });
});

describe('RunHub', () => {
  let hermes: StubRunsHermes;
  let db: Db;
  let hub: RunHub;
  let events: HubEvent[];

  const makeHub = (opts: Partial<RunHubOptions> = {}): RunHub =>
    new RunHub({ db, hermesUrl: hermes.url, profiles, onEvent: (e) => events.push(e), backoffMinMs: 10, backoffMaxMs: 40, ...opts });

  const status = (runId: string): string | undefined =>
    (db.prepare('SELECT status FROM runs WHERE run_id = ?').get(runId) as { status: string } | undefined)?.status;

  beforeEach(async () => {
    hermes = await startStubRunsHermes();
    db = openDb(':memory:');
    events = [];
  });

  afterEach(async () => {
    hub.close();
    db.close();
    await hermes.close();
  });

  it('opens one upstream subscription per run and records it', async () => {
    hermes.runs.set('r1', { status: 'running', events: [] });
    hub = makeHub();
    hub.startRun({ botId: 'default', runId: 'r1', sessionId: 's1', idempotencyKey: 'k1' });
    hub.startRun({ botId: 'default', runId: 'r1' });
    await waitFor(() => hermes.subscribers('r1') === 1);
    await new Promise((r) => setTimeout(r, 30));
    expect(hermes.seen.filter((s) => s.startsWith('GET /v1/runs/r1/events'))).toHaveLength(1);
    expect(status('r1')).toBe('running');
    expect(hub.findByIdempotencyKey('k1')).toMatchObject({ botId: 'default', runId: 'r1' });
    expect(hub.knows('default', 'r1')).toBe(true);
    expect(hub.stream('default', 'nope', undefined)).toBeNull();
  });

  it('replays from Last-Event-ID, then streams live', async () => {
    hermes.runs.set('r1', { status: 'running', events: [] });
    hub = makeHub();
    hub.startRun({ botId: 'default', runId: 'r1' });
    await waitFor(() => hermes.subscribers('r1') === 1);
    for (let i = 1; i <= 5; i++) hermes.emit('r1', 'run.step', { n: i });
    await waitFor(() => events.length === 5);
    expect(events.map((e) => e.seq)).toEqual([1, 2, 3, 4, 5]);

    const ac = new AbortController();
    const it = must(hub.stream('default', 'r1', '2', ac.signal))[Symbol.asyncIterator]();
    const replay = await take(it, 3);
    expect(replay.map((f) => f.id)).toEqual([3, 4, 5]);
    expect(data(replay[0])).toEqual({ n: 3 });
    expect(replay[0]?.event).toBe('run.step');

    hermes.emit('r1', 'approval.request', { prompt_id: 'p1' });
    const [live] = await take(it, 1);
    expect(live).toMatchObject({ id: 6, event: 'approval.request' });
    await waitFor(() => status('r1') === 'waiting');

    // Without an id: everything in the ring.
    const all = must(hub.stream('default', 'r1', undefined))[Symbol.asyncIterator]();
    expect((await take(all, 6)).map((f) => f.id)).toEqual([1, 2, 3, 4, 5, 6]);
    await all.return?.();

    ac.abort();
    expect((await it.next()).done).toBe(true);
  });

  it('sends a snapshot when the id is older than the ring, then streams live', async () => {
    hermes.runs.set('r1', { status: 'running', events: [] });
    hub = makeHub({ ringCap: 3 });
    hub.startRun({ botId: 'default', runId: 'r1' });
    await waitFor(() => hermes.subscribers('r1') === 1);
    for (let i = 1; i <= 5; i++) hermes.emit('r1', 'run.step', { n: i });
    await waitFor(() => events.length === 5);

    const it = must(hub.stream('default', 'r1', '1'))[Symbol.asyncIterator]();
    const [snap] = await take(it, 1);
    expect(snap).toMatchObject({ id: 5, event: 'snapshot' });
    expect(data(snap)).toEqual({ run: { id: 'r1', status: 'running' }, stepsTruncated: true });
    hermes.emit('r1', 'run.step', { n: 6 });
    expect((await take(it, 1))[0]).toMatchObject({ id: 6, event: 'run.step' });

    // An id this ring never issued (from before a restart) or not a number: snapshot too.
    for (const id of ['99', 'abc']) {
      const s = must(hub.stream('default', 'r1', id))[Symbol.asyncIterator]();
      expect((await take(s, 1))[0]).toMatchObject({ id: 6, event: 'snapshot' });
      await s.return?.();
    }
    await it.return?.();
  });

  it('ends the app stream on a terminal event and keeps the ring until the retention ends', async () => {
    hermes.runs.set('r1', { status: 'running', events: [] });
    hub = makeHub({ retentionMs: 50 });
    hub.startRun({ botId: 'default', runId: 'r1' });
    await waitFor(() => hermes.subscribers('r1') === 1);
    const it = must(hub.stream('default', 'r1', undefined))[Symbol.asyncIterator]();
    hermes.emit('r1', 'run.step', {});
    hermes.emit('r1', 'run.completed', {});
    expect((await take(it, 5)).map((f) => f.event)).toEqual(['run.step', 'run.completed']);
    expect(status('r1')).toBe('completed');
    await waitFor(() => hermes.subscribers('r1') === 0);

    const again = must(hub.stream('default', 'r1', '1'))[Symbol.asyncIterator]();
    expect((await take(again, 5)).map((f) => f.id)).toEqual([2]);

    must(hermes.runs.get('r1')).status = 'completed';
    await new Promise((r) => setTimeout(r, 80)); // ring dropped
    const late = must(hub.stream('default', 'r1', '1'))[Symbol.asyncIterator]();
    const frames = await take(late, 5);
    expect(frames).toHaveLength(1);
    expect(frames[0]).toMatchObject({ id: 2, event: 'snapshot' }); // the persisted run seq, not 0
    expect((data(frames[0]) as { run: unknown }).run).toEqual({ id: 'r1', status: 'completed' });
  });

  it('reconnects upstream with Last-Event-ID after the stream drops, without duplicating events', async () => {
    hermes.runs.set('r1', { status: 'running', events: [] });
    hub = makeHub();
    hub.startRun({ botId: 'default', runId: 'r1' });
    await waitFor(() => hermes.subscribers('r1') === 1);
    hermes.emit('r1', 'run.step', { n: 1 });
    hermes.emit('r1', 'run.step', { n: 2 });
    await waitFor(() => events.length === 2);

    hermes.dropStreams();
    await waitFor(() => hermes.seen.includes('GET /v1/runs/r1/events last-event-id=u2'));
    expect(hermes.seen).toContain('GET /v1/runs/r1'); // reconciled before reconnecting
    await waitFor(() => hermes.subscribers('r1') === 1);
    hermes.emit('r1', 'run.step', { n: 3 });
    await waitFor(() => events.length === 3);
    expect(events.map((e) => [e.seq, data(e)])).toEqual([[1, { n: 1 }], [2, { n: 2 }], [3, { n: 3 }]]);
    expect((db.prepare('SELECT upstream_last_event_id AS id FROM runs').get() as { id: string }).id).toBe('u3');
  });

  it('keeps retrying while Hermes is down and resumes when it is back', async () => {
    hermes.runs.set('r1', { status: 'running', events: [] });
    let up = false;
    hub = makeHub({ ready: () => up });
    hub.startRun({ botId: 'default', runId: 'r1' });
    await new Promise((r) => setTimeout(r, 40));
    expect(hermes.seen).toEqual([]); // waits for the version check
    up = true;
    await waitFor(() => hermes.subscribers('r1') === 1);
  });

  it('ends a run that finished while disconnected (reconcile)', async () => {
    hermes.runs.set('r1', { status: 'running', events: [] });
    hub = makeHub();
    hub.startRun({ botId: 'default', runId: 'r1' });
    await waitFor(() => hermes.subscribers('r1') === 1);
    must(hermes.runs.get('r1')).status = 'completed';
    hermes.dropStreams();
    await waitFor(() => status('r1') === 'completed');
    expect(events.at(-1)).toMatchObject({ event: 'run.completed', seq: 1 });
  });

  it('resubscribes non-terminal runs at boot and fails interrupted chat turns', async () => {
    const ins = db.prepare(`INSERT INTO runs (run_id, hermes_run_id, bot_id, origin, status, upstream_last_event_id, created_at) VALUES (?, ?, 'default', ?, ?, ?, 1)`);
    ins.run('r-run', 'r-run', 'run', 'running', 'u1');
    ins.run('r-wait', 'r-wait', 'run', 'waiting', null);
    ins.run('r-done', 'r-done', 'run', 'completed', null);
    ins.run('chat:s:t', null, 'chat', 'running', null);
    for (const id of ['r-run', 'r-wait', 'r-done']) hermes.runs.set(id, { status: 'running', events: [] });
    must(hermes.runs.get('r-run')).events.push({ id: 'u1', event: 'run.step', data: '{}' }, { id: 'u2', event: 'run.step', data: '{"n":2}' });

    hub = makeHub();
    expect(hub.resume()).toEqual({ resubscribed: 2, interrupted: 1 });
    await waitFor(() => hermes.subscribers('r-run') === 1 && hermes.subscribers('r-wait') === 1);
    expect(hermes.subscribers('r-done')).toBe(0);
    expect(hermes.seen).toContain('GET /v1/runs/r-run/events last-event-id=u1');
    expect(status('chat:s:t')).toBe('failed');
    expect(events.find((e) => e.runId === 'chat:s:t')).toMatchObject({ origin: 'chat', seq: null, event: 'run.failed' });
    expect(data(events.find((e) => e.runId === "chat:s:t"))).toMatchObject({ reason: 'interrupted' });

    // The ring after a restart is partial: a fresh app stream gets a snapshot first.
    await waitFor(() => events.some((e) => e.runId === 'r-run'));
    const it = must(hub.stream('default', 'r-run', undefined))[Symbol.asyncIterator]();
    expect((await take(it, 1))[0]).toMatchObject({ id: 1, event: 'snapshot' });
    await it.return?.();
  });

  it('after a restart, an old Last-Event-ID gets a snapshot and live seqs continue above the persisted one', async () => {
    const lastSeq = (): number => (db.prepare(`SELECT last_seq AS s FROM runs WHERE run_id = 'r1'`).get() as { s: number }).s;
    hermes.runs.set('r1', { status: 'running', events: [] });

    // First process: the app sees run seqs 1..5.
    const first = makeHub();
    first.startRun({ botId: 'default', runId: 'r1' });
    await waitFor(() => hermes.subscribers('r1') === 1);
    for (let n = 1; n <= 5; n++) hermes.emit('r1', 'run.step', { n });
    await waitFor(() => events.length === 5);
    expect(lastSeq()).toBe(5);
    first.close();
    await waitFor(() => hermes.subscribers('r1') === 0);

    // Hermes goes on while the companion is down.
    for (let n = 6; n <= 8; n++) hermes.emit('r1', 'run.step', { n });

    // Second process: resumes from Hermes's last event id; numbering continues at 6.
    hub = makeHub();
    expect(hub.resume()).toEqual({ resubscribed: 1, interrupted: 0 });
    await waitFor(() => events.length === 8);
    expect(hermes.seen).toContain('GET /v1/runs/r1/events last-event-id=u5');
    expect(events.slice(5).map((e) => [e.seq, data(e)])).toEqual([[6, { n: 6 }], [7, { n: 7 }], [8, { n: 8 }]]);
    for (let n = 9; n <= 11; n++) hermes.emit('r1', 'run.step', { n });
    await waitFor(() => events.length === 11);
    expect(lastSeq()).toBe(11);

    // The reviewer's case: the app reconnects with an id from the first process.
    // It must get a snapshot (not a replay that skips n 6..10 and reuses ids).
    for (const old of ['5', '3']) {
      const it = must(hub.stream('default', 'r1', old))[Symbol.asyncIterator]();
      const [snap] = await take(it, 1);
      const before = lastSeq();
      expect(before).toBeGreaterThanOrEqual(11);
      expect(snap).toMatchObject({ id: before, event: 'snapshot' });
      expect(data(snap)).toMatchObject({ stepsTruncated: true });
      hermes.emit('r1', 'run.step', { n: old === '5' ? 12 : 13 });
      const [live] = await take(it, 1);
      expect(live?.id).toBe(before + 1);
      await it.return?.();
    }

    // An id this process issued replays normally.
    const fromNew = must(hub.stream('default', 'r1', '10'))[Symbol.asyncIterator]();
    expect((await take(fromNew, 3)).map((f) => f.id)).toEqual([11, 12, 13]);
    await fromNew.return?.();
  });

  it('a dropped ring snapshot uses the persisted seq as its id', async () => {
    db.prepare(`INSERT INTO runs (run_id, hermes_run_id, bot_id, origin, status, last_seq, created_at, ended_at) VALUES ('old', 'old', 'default', 'run', 'completed', 42, 1, 2)`).run();
    hermes.runs.set('old', { status: 'completed', events: [] });
    hub = makeHub();
    const frames = await take(must(hub.stream('default', 'old', '40'))[Symbol.asyncIterator](), 5);
    expect(frames).toHaveLength(1);
    expect(frames[0]).toMatchObject({ id: 42, event: 'snapshot' });
  });

  it('marks a run Hermes no longer knows as lost (resolve-unknown on 404)', async () => {
    db.prepare(`INSERT INTO runs (run_id, hermes_run_id, bot_id, origin, status, created_at) VALUES ('gone', 'gone', 'default', 'run', 'running', 1)`).run();
    hub = makeHub();
    hub.resume();
    await waitFor(() => status('gone') === 'lost');
    expect(hermes.seen).toContain('POST /v1/runs/gone/resolve-unknown');
    expect(events).toHaveLength(1);
    expect(events[0]).toMatchObject({ runId: 'gone', event: 'run.failed', seq: 1 });
    expect(data(events[0])).toEqual({ run_id: 'gone', status: 'lost', reason: 'lost' });
    expect((db.prepare(`SELECT ended_at FROM runs WHERE run_id = 'gone'`).get() as { ended_at: number | null }).ended_at).not.toBeNull();

    // Resumed after a restart, so the app gets a snapshot; Hermes 404s, so it comes from our row.
    const it = must(hub.stream('default', 'gone', undefined))[Symbol.asyncIterator]();
    const frames = await take(it, 5);
    expect(frames).toHaveLength(1);
    expect(frames[0]).toMatchObject({ id: 1, event: 'snapshot' });
    expect(data(frames[0])).toEqual({ run: { id: 'gone', status: 'lost' }, stepsTruncated: true });
    // A client that saw the snapshot resumes from the ring.
    const after = must(hub.stream('default', 'gone', '0'))[Symbol.asyncIterator]();
    expect((await take(after, 5))[0]?.event).toBe('snapshot');
    const fromOne = must(hub.stream('default', 'gone', '1'))[Symbol.asyncIterator]();
    expect(await take(fromOne, 5)).toEqual([]);
  });

  it('marks a run lost when it disappears mid-run', async () => {
    hermes.runs.set('r1', { status: 'running', events: [] });
    hub = makeHub();
    hub.startRun({ botId: 'default', runId: 'r1' });
    await waitFor(() => hermes.subscribers('r1') === 1);
    const it = must(hub.stream('default', 'r1', undefined))[Symbol.asyncIterator]();
    hermes.emit('r1', 'run.step', {});
    hermes.runs.delete('r1');
    hermes.dropStreams();
    const frames = await take(it, 5);
    expect(frames.map((f) => [f.id, f.event])).toEqual([[1, 'run.step'], [2, 'run.failed']]);
    expect(status('r1')).toBe('lost');
    expect(hermes.seen).toContain('POST /v1/runs/r1/resolve-unknown');
  });
});
