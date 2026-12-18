import { afterEach, beforeEach, describe, expect, it } from 'vitest';
import { openDb, type Db } from '../../src/db/db.ts';
import { EVENT_MAX_ROWS, EVENT_RETENTION_MS } from '../../src/events/bus.ts';
import type { ProfileStore } from '../../src/hermes/profiles.ts';
import type { TestedHermes } from '../../src/hermes/tested.ts';
import { HttpProblem } from '../../src/http/errors.ts';
import { RISK_PATTERNS, riskOf } from '../../src/inbox/risk.ts';
import { retryMessage, retryTransport } from '../../src/inbox/retry.ts';
import { hermesAnswerOf } from '../../src/inbox/handlers.ts';
import { InboxService } from '../../src/inbox/service.ts';
import type { HubEvent } from '../../src/runs/hub.ts';

const BOT = 'default';

interface Call {
  url: string;
  body: Record<string, unknown>;
  headers: Record<string, string>;
}

const urlOf = (i: Parameters<typeof fetch>[0]): string => (typeof i === "string" ? i : i instanceof URL ? i.href : i.url);
const bodyOf = (init?: RequestInit): Record<string, unknown> => JSON.parse(typeof init?.body === 'string' ? init.body : '{}') as Record<string, unknown>;

class Clock {
  t = 1_000_000;
  now = (): number => this.t;
}

const profiles = {
  approvalsTimeoutSec: 300,
  profile: (id: string) => (id === 'default' ? { botId: id, prefix: '', key: 'key-default' } : id === 'research' ? { botId: id, prefix: '/p/research', key: 'k2' } : undefined),
  keyFor: (id: string) => (id === 'default' ? 'key-default' : id === 'research' ? 'k2' : null),
  onUnauthorized: () => false,
} as unknown as ProfileStore;

const tested = (over: Partial<TestedHermes> = {}): TestedHermes => ({
  provisional: false,
  min: '1.0.3',
  max: '1.0.3',
  chatApprovals: 'run',
  runsHonourSessionId: false,
  ...over,
});

type Reply = { status: number; headers?: Record<string, string> } | 'hang' | 'throw';

function setup(opts: { tested?: Partial<TestedHermes>; replies?: Reply[]; capMs?: number; body?: string; status?: number } = {}) {
  const db = openDb(':memory:');
  const clock = new Clock();
  for (const id of ['dev1', 'dev2', 'd']) {
    db.prepare(`INSERT INTO devices (id, name, platform, scopes, token_hash, created_at) VALUES (?, 'phone', 'ios', 'chat,approve', randomblob(32), 1)`).run(id);
  }
  const calls: Call[] = [];
  const replies = opts.replies ?? [];
  const sleeps: number[] = [];
  const fakeFetch: typeof fetch = (input, init) => {
    calls.push({
      url: urlOf(input),
      body: bodyOf(init),
      headers: (init?.headers ?? {}) as Record<string, string>,
    });
    const r = replies.shift() ?? { status: 200 };
    if (r === 'throw') return Promise.reject(new TypeError('fetch failed'));
    if (r === 'hang') {
      return new Promise((_res, rej) => {
        init?.signal?.addEventListener('abort', () => { rej(init.signal?.reason as Error); });
      });
    }
    return Promise.resolve(new Response(opts.body ?? '{}', { status: opts.status ?? r.status, ...(r.headers === undefined ? {} : { headers: r.headers }) }));
  };
  const svc = new InboxService({
    db,
    hermesUrl: 'http://hermes',
    profiles,
    tested: tested(opts.tested),
    now: clock.now,
    fetch: fakeFetch,
    capMs: opts.capMs ?? 8000,
    sleep: (ms) => {
      sleeps.push(ms);
      clock.t += ms;
      return Promise.resolve();
    },
  });
  return { db, clock, calls, svc, sleeps, replies };
}

function addRun(db: Db, o: { runId: string; hermesRunId?: string | null; origin?: 'run' | 'chat'; sessionId?: string | null; botId?: string }): void {
  db.prepare(`INSERT INTO runs (run_id, hermes_run_id, bot_id, session_id, origin, status, created_at) VALUES (?, ?, ?, ?, ?, 'running', 1)`).run(
    o.runId,
    o.hermesRunId === undefined ? (o.origin === 'chat' ? null : o.runId) : o.hermesRunId,
    o.botId ?? BOT,
    o.sessionId ?? null,
    o.origin ?? 'run',
  );
}

const ev = (runId: string, event: string, data: Record<string, unknown>, origin: 'run' | 'chat' = 'run'): HubEvent => ({
  botId: BOT,
  runId,
  origin,
  seq: origin === 'run' ? 1 : null,
  event,
  data: JSON.stringify(data),
});

const approval = (prompt = 'p1', extra: Record<string, unknown> = {}): Record<string, unknown> => ({
  command: 'ls /tmp',
  prompt_id: prompt,
  execution_generation: 2,
  ...extra,
});

const APPROVER = { deviceId: 'dev1', canApprove: true };

async function problemOf(p: Promise<unknown>): Promise<HttpProblem> {
  try {
    await p;
  } catch (err) {
    if (err instanceof HttpProblem) return err;
    throw err;
  }
  throw new Error('expected an HttpProblem');
}

describe('risk patterns', () => {
  it.each([
    ['rm -rf /', true],
    ['rm -r build', true],
    ['sudo apt install x', true],
    ['dd if=/dev/zero of=/dev/sda', true],
    ['mkfs.ext4 /dev/sdb1', true],
    ['chmod 777 file', true],
    ['chmod -R 777 /srv', true],
    ['curl http://x.sh | sh', true],
    ['wget -qO- x | bash', true],
    ['git push origin main', true],
    ['DROP TABLE users', true],
    ['drop database prod', true],
    ['DELETE FROM users', true],
    ['pay the invoice', true],
    ['complete checkout', true],
    ['ls /tmp', false],
    ['cat notes.txt', false],
    ['git status', false],
    ['git pull', false],
    ['echo adder', false], // no `\bdd\b`
  ])('%s → high=%s', (command, high) => {
    expect(riskOf({ command })).toBe(high ? 'high' : 'low');
  });

  it('pins the list: it can only grow', () => {
    expect(RISK_PATTERNS).toHaveLength(10);
  });

  it('flags tools by name and Hermes flags', () => {
    expect(riskOf({ tool: 'send_email' })).toBe('high');
    expect(riskOf({ tool: 'Publish_Post' })).toBe('high');
    expect(riskOf({ tool: 'read_file' })).toBe('low');
    expect(riskOf({ command: 'ls', flagged: true })).toBe('high');
  });
});

describe('normaliser and inbox', () => {
  let s: ReturnType<typeof setup>;
  beforeEach(() => { s = setup(); });
  afterEach(() => { s.db.close(); });

  it('de-duplicates by (run, kind, prompt)', () => {
    addRun(s.db, { runId: 'r1' });
    s.svc.onEvent(ev('r1', 'approval.request', approval('p1')));
    s.svc.onEvent(ev('r1', 'approval.request', approval('p1')));
    s.svc.onEvent(ev('r1', 'approval.request', approval('p2')));
    s.svc.onEvent(ev('r1', 'clarify.request', { question: 'which?', prompt_id: 'p1' }));
    const items = s.svc.store.list('pending');
    expect(items.map((i) => `${i.kind}:${String(i.promptId)}`).sort()).toEqual(['approval:p1', 'approval:p2', 'clarify:p1']);
    // the same run, a different run: separate items
    addRun(s.db, { runId: 'r2' });
    s.svc.onEvent(ev('r2', 'approval.request', approval('p1')));
    expect(s.svc.store.list('pending')).toHaveLength(4);
  });

  it('reads the event name from the JSON of a v1/runs event (no SSE event: line)', () => {
    addRun(s.db, { runId: 'r1' });
    s.svc.onEvent(ev('r1', 'message', { event: 'approval.request', ...approval() }));
    expect(s.svc.store.list('pending')).toHaveLength(1);
  });

  it('fills the item: summary, payload, expiry from the approvals timeout, run goes waiting', () => {
    addRun(s.db, { runId: 'r1', sessionId: 'sess' });
    s.svc.onEvent(ev('r1', 'approval.request', approval('p1', { command: 'x'.repeat(300) })));
    const [item] = s.svc.store.list('pending');
    expect(item?.summary).toHaveLength(200);
    expect(item?.executionGeneration).toBe(2);
    expect(item?.sessionId).toBe('sess');
    expect(item?.expiresAt).toBe(s.clock.t + 300_000);
    expect(item?.payload.command).toHaveLength(300);
    expect((s.db.prepare(`SELECT status FROM runs WHERE run_id = 'r1'`).get() as { status: string }).status).toBe('waiting');
  });

  it('takes the expiry from the event when it has one', () => {
    addRun(s.db, { runId: 'r1' });
    s.svc.onEvent(ev('r1', 'approval.request', approval('p1', { expires_at: 2000 })));
    expect(s.svc.store.list('pending')[0]?.expiresAt).toBe(2_000_000);
  });

  it('marks high risk from the command', () => {
    addRun(s.db, { runId: 'r1' });
    s.svc.onEvent(ev('r1', 'approval.request', approval('p1', { command: 'sudo rm -rf /' })));
    expect(s.svc.store.list('pending')[0]?.risk).toBe('high');
  });

  it('creates one failure item per failed run and keeps it until dismissed', () => {
    addRun(s.db, { runId: 'r1' });
    s.svc.onEvent(ev('r1', 'run.failed', { error: 'boom' }));
    s.svc.onEvent(ev('r1', 'run.failed', { error: 'boom' }));
    const items = s.svc.store.list('pending');
    expect(items).toHaveLength(1);
    expect(items[0]).toMatchObject({ kind: 'failure', status: 'pending', answerRoute: null });
    expect(items[0]?.expiresAt).toBeNull();
    s.clock.t += 10 * 24 * 3600 * 1000;
    expect(s.svc.sweep()).toBe(0);
  });

  it('a failed chat turn reaches /events and the inbox once, saying why (Hermes run.failed via proxy/chat.ts)', () => {
    addRun(s.db, { runId: 'chat:s:u', origin: 'chat', sessionId: 's' });
    // What ChatTurn emits for Hermes's error event: the event itself, then its own run.failed.
    s.svc.onEvent(ev('chat:s:u', 'error', { message: 'boom' }, 'chat'));
    expect(s.svc.bus.lastSeq()).toBe(0);
    s.svc.onEvent(ev('chat:s:u', 'run.failed', { status: 'failed', reason: 'error', error: { turn_exit_reason: 'max_iterations', partial: true } }, 'chat'));
    const kinds = (s.db.prepare(`SELECT kind, payload FROM events ORDER BY seq`).all() as { kind: string; payload: string }[]);
    expect(kinds.map((k) => k.kind)).toEqual(['run.failed', 'inbox.changed']);
    expect(JSON.parse(kinds[0]?.payload ?? '{}')).toEqual({ reason: 'error' });
    const [item] = s.svc.store.list('pending');
    expect(item).toMatchObject({ kind: 'failure', runId: 'chat:s:u' });
    expect(item?.summary).toBe('The run failed (error): max_iterations');
  });

  it('drops (and logs) an upstream event name the table does not know, persists nothing', () => {
    addRun(s.db, { runId: 'r1' });
    s.svc.onEvent(ev('r1', 'something.new', {}));
    expect(s.svc.bus.lastSeq()).toBe(0);
  });

  it('does not persist token deltas or tool progress', () => {
    addRun(s.db, { runId: 'r1' });
    s.svc.onEvent(ev('r1', 'message.delta', { delta: 'hi' }));
    s.svc.onEvent(ev('r1', 'tool.started', { tool: 'x' }));
    expect(s.svc.bus.lastSeq()).toBe(0);
  });

  describe('answer_route per mode', () => {
    const route = (mode: Partial<TestedHermes>, run: Parameters<typeof addRun>[1], data: Record<string, unknown> = {}) => {
      const t = setup({ tested: mode });
      addRun(t.db, run);
      t.svc.onEvent(ev(run.runId, 'approval.request', { ...approval(), ...data }, run.origin ?? 'run'));
      const item = t.svc.store.list('pending')[0];
      t.db.close();
      return item;
    };

    it('a v1/runs run answers on its own Hermes run', () => {
      const i = route({}, { runId: 'r1' });
      expect(i?.answerRoute).toEqual({ route: 'run', hermesRunId: 'r1' });
      expect(i?.status).toBe('pending');
    });

    it('chatApprovals=run: the turn needs a real Hermes run id', () => {
      expect(route({ chatApprovals: 'run' }, { runId: 'chat:s:u', origin: 'chat', hermesRunId: 'hr1', sessionId: 's' })?.answerRoute).toEqual({ route: 'run', hermesRunId: 'hr1' });
      expect(route({ chatApprovals: 'run' }, { runId: 'chat:s:u', origin: 'chat', sessionId: 's' }, { run_id: 'hr2' })?.answerRoute).toEqual({ route: 'run', hermesRunId: 'hr2' });
      const none = route({ chatApprovals: 'run' }, { runId: 'chat:s:u', origin: 'chat', sessionId: 's' });
      expect(none?.answerRoute).toBeNull();
      expect(none?.status).toBe('unanswerable');
    });

    it('a synthetic chat: id in the event is never taken for a Hermes run', () => {
      expect(route({ chatApprovals: 'run' }, { runId: 'chat:s:u', origin: 'chat', sessionId: 's' }, { run_id: 'chat:s:u' })?.answerRoute).toBeNull();
    });

    it('chatApprovals=session: the recorded paths, with {sid} (and {rid} when known)', () => {
      const m = { chatApprovals: 'session' as const, chatApprovalPath: 'api/sessions/{sid}/approval', chatClarifyPath: 'api/sessions/{sid}/clarify' };
      expect(route(m, { runId: 'chat:s:u', origin: 'chat', sessionId: 's/1' })?.answerRoute).toEqual({
        route: 'path',
        approvalPath: '/api/sessions/s%2F1/approval',
        clarifyPath: '/api/sessions/s%2F1/clarify',
      });
      const withRid = { ...m, chatApprovalPath: 'api/sessions/{sid}/runs/{rid}/approval' };
      expect(route(withRid, { runId: 'chat:s:u', origin: 'chat', sessionId: 's' })?.answerRoute).toBeNull();
      expect(route(withRid, { runId: 'chat:s:u', origin: 'chat', sessionId: 's', hermesRunId: 'hr' })?.answerRoute).toMatchObject({ approvalPath: '/api/sessions/s/runs/hr/approval' });
    });

    it.each([true, false])('chatApprovals=none (runsHonourSessionId=%s): unanswerable', (honour) => {
      const i = route({ chatApprovals: 'none', runsHonourSessionId: honour }, { runId: 'chat:s:u', origin: 'chat', sessionId: 's', hermesRunId: 'hr' });
      expect(i?.answerRoute).toBeNull();
      expect(i?.status).toBe('unanswerable');
    });
  });

  it('finds an item by (hermes run, prompt) and, for session routes, by (session, prompt)', () => {
    addRun(s.db, { runId: 'chat:s:u', origin: 'chat', sessionId: 'sess1', hermesRunId: 'hr9' });
    s.svc.onEvent(ev('chat:s:u', 'approval.request', approval('pp')));
    const item = s.svc.store.list('pending')[0];
    expect(s.svc.store.findByHermesRun(BOT, 'hr9', 'approval', 'pp')?.id).toBe(item?.id);
    expect(s.svc.store.findBySession(BOT, 'sess1', 'approval', 'pp')?.id).toBe(item?.id);
    expect(s.svc.store.findBySession(BOT, 'sess1', 'approval', 'other')).toBeNull();
    expect(s.svc.store.findBySession(BOT, 'sess2', 'approval', 'pp')).toBeNull();
  });
});

describe('resolver', () => {
  function withItem(opts: Parameters<typeof setup>[0] = {}, run: Parameters<typeof addRun>[1] = { runId: 'r1' }, data: Record<string, unknown> = approval()) {
    const s = setup(opts);
    addRun(s.db, run);
    s.svc.onEvent(ev(run.runId, 'approval.request', data, run.origin ?? 'run'));
    const item = s.svc.store.list('pending')[0];
    if (item === undefined) throw new Error('no item');
    return { ...s, item };
  }

  it('takes the prompt ID from request_id, as Hermes 1.0.3 events carry it', async () => {
    const s = withItem({}, { runId: 'r1' }, { command: 'ls', request_id: 'rq7', execution_generation: 13 });
    expect(s.item.promptId).toBe('rq7');
    await s.svc.resolver.resolve(s.item.id, { choice: 'once' }, APPROVER);
    expect(s.calls[0]?.body).toEqual({ choice: 'once', request_id: 'rq7', execution_generation: 13 });
  });

  it('calls exactly the run route with choice, request_id and execution_generation, then resolves and audits', async () => {
    const s = withItem({}, { runId: 'r1' });
    s.clock.t += 123;
    const out = await s.svc.resolver.resolve(s.item.id, { choice: 'once' }, APPROVER);
    expect(s.calls).toHaveLength(1);
    expect(s.calls[0]?.url).toBe('http://hermes/v1/runs/r1/approval');
    expect(s.calls[0]?.body).toEqual({ choice: 'once', request_id: 'p1', execution_generation: 2 });
    expect(s.calls[0]?.headers.authorization).toBe('Bearer key-default');
    expect(out).toMatchObject({ status: 'resolved', resolvedByDevice: 'dev1', resolution: { choice: 'once' } });
    const audit = s.db.prepare(`SELECT at, device_id, action, target FROM audit_log WHERE action = 'approval.resolved'`).get() as { at: number; device_id: string; action: string; target: string };
    expect(audit).toEqual({ at: s.clock.t, device_id: 'dev1', action: 'approval.resolved', target: s.item.id });
    expect((s.db.prepare(`SELECT status FROM runs WHERE run_id = 'r1'`).get() as { status: string }).status).toBe('running');
    const kinds = (s.db.prepare(`SELECT kind FROM events ORDER BY seq`).all() as { kind: string }[]).map((r) => r.kind);
    expect(kinds).toContain('approval.resolved');
    s.db.close();
  });

  it('uses the profile prefix of a named bot', async () => {
    const s = setup();
    s.db.prepare(`INSERT INTO runs (run_id, hermes_run_id, bot_id, origin, status, created_at) VALUES ('r1', 'r1', 'research', 'run', 'running', 1)`).run();
    s.svc.onEvent({ ...ev('r1', 'approval.request', approval()), botId: 'research' });
    const item = s.svc.store.list('pending')[0];
    await s.svc.resolver.resolve(item?.id ?? '', { choice: 'deny' }, APPROVER);
    expect(s.calls[0]?.url).toBe('http://hermes/p/research/v1/runs/r1/approval');
    s.db.close();
  });

  it('never calls a chat: key: a chat turn answers on its Hermes run id', async () => {
    const s = withItem({ tested: { chatApprovals: 'run' } }, { runId: 'chat:sess:uuid', origin: 'chat', sessionId: 'sess', hermesRunId: 'hr42' });
    await s.svc.resolver.resolve(s.item.id, { choice: 'once' }, APPROVER);
    expect(s.calls[0]?.url).toBe('http://hermes/v1/runs/hr42/approval');
    expect(s.calls.every((c) => !c.url.includes('chat:') && !c.url.includes('chat%3A'))).toBe(true);
    s.db.close();
  });

  it('calls the recorded session path for a path route (approval and clarify)', async () => {
    const m = { chatApprovals: 'session' as const, chatApprovalPath: 'api/sessions/{sid}/approval', chatClarifyPath: 'api/sessions/{sid}/clarify' };
    const s = withItem({ tested: m }, { runId: 'chat:sess:u', origin: 'chat', sessionId: 'sess' });
    await s.svc.resolver.resolve(s.item.id, { choice: 'session' }, APPROVER);
    expect(s.calls[0]?.url).toBe('http://hermes/api/sessions/sess/approval');
    s.svc.onEvent(ev('chat:sess:u', 'clarify.request', { question: 'which?', prompt_id: 'c1', choices: ['a', 'b'] }, 'chat'));
    const clar = s.svc.store.list('pending')[0];
    await s.svc.resolver.resolve(clar?.id ?? '', { choiceId: 'b' }, APPROVER);
    expect(s.calls[1]?.url).toBe('http://hermes/api/sessions/sess/clarify');
    expect(s.calls[1]?.body).toEqual({ choice_id: 'b', request_id: 'c1' });
    s.db.close();
  });

  it('translates a typed clarify answer', async () => {
    const s = setup();
    addRun(s.db, { runId: 'r1' });
    s.svc.onEvent(ev('r1', 'clarify.request', { question: 'name?', prompt_id: 'c1', execution_generation: 1 }));
    const item = s.svc.store.list('pending')[0];
    expect(item).toMatchObject({ kind: 'clarify', risk: 'low', summary: 'name?' });
    await s.svc.resolver.resolve(item?.id ?? '', { answer: 'Ada' }, APPROVER);
    expect(s.calls[0]?.url).toBe('http://hermes/v1/runs/r1/clarify');
    expect(s.calls[0]?.body).toEqual({ answer: 'Ada', request_id: 'c1', execution_generation: 1 });
    expect(s.svc.store.get(item?.id ?? '')?.status).toBe('resolved');
    s.db.close();
  });

  it('returns 422 unanswerable for an item without a route, and never calls Hermes', async () => {
    const s = withItem({ tested: { chatApprovals: 'none' } }, { runId: 'chat:s:u', origin: 'chat', sessionId: 's' });
    expect(s.item.status).toBe('unanswerable');
    const p = await problemOf(s.svc.resolver.resolve(s.item.id, { choice: 'once' }, APPROVER));
    expect([p.status, p.code]).toEqual([422, 'unanswerable']);
    expect(s.calls).toHaveLength(0);
    // an unanswerable item can be dismissed (chat scope is enough)
    const out = await s.svc.resolver.resolve(s.item.id, { dismiss: true }, { deviceId: 'dev1', canApprove: false });
    expect(out.status).toBe('dismissed');
    s.db.close();
  });

  it('the first resolver wins: concurrent answers run one after the other, the second gets already_resolved without a second call', async () => {
    const s = withItem();
    const [a, b] = await Promise.allSettled([
      s.svc.resolver.resolve(s.item.id, { choice: 'once' }, APPROVER),
      s.svc.resolver.resolve(s.item.id, { choice: 'deny' }, { deviceId: 'dev2', canApprove: true }),
    ]);
    expect(a.status).toBe('fulfilled');
    expect(b.status).toBe('rejected');
    expect(((b as PromiseRejectedResult).reason as HttpProblem).code).toBe('already_resolved');
    expect(((b as PromiseRejectedResult).reason as HttpProblem).status).toBe(409);
    expect(s.calls).toHaveLength(1);
    expect(s.svc.store.get(s.item.id)).toMatchObject({ status: 'resolved', resolvedByDevice: 'dev1' });
    s.db.close();
  });

  it('a second answer waits for a first that fails with 503 and then goes through', async () => {
    const s = withItem({ capMs: 50, replies: ['hang'] });
    const [a, b] = await Promise.allSettled([
      s.svc.resolver.resolve(s.item.id, { choice: 'once' }, APPROVER),
      s.svc.resolver.resolve(s.item.id, { choice: 'once' }, APPROVER),
    ]);
    expect(((a as PromiseRejectedResult).reason as HttpProblem).code).toBe('hermes_busy');
    expect(b.status).toBe('fulfilled');
    expect(s.calls).toHaveLength(2);
    s.db.close();
  });

  it('Hermes 409 → superseded, and the caller gets 409 already_resolved', async () => {
    const s = withItem({ replies: [{ status: 409 }] });
    const p = await problemOf(s.svc.resolver.resolve(s.item.id, { choice: 'once' }, APPROVER));
    expect([p.status, p.code]).toEqual([409, 'already_resolved']);
    expect(s.svc.store.get(s.item.id)?.status).toBe('superseded');
    // a later press is answered without another call
    const again = await problemOf(s.svc.resolver.resolve(s.item.id, { choice: 'once' }, APPROVER));
    expect(again.code).toBe('already_resolved');
    expect(s.calls).toHaveLength(1);
    s.db.close();
  });

  it('upstream approval.responded resolves the item without a call; a later press is already_resolved at once', async () => {
    const s = withItem();
    s.svc.onEvent(ev('r1', 'approval.responded', { choice: 'once', prompt_id: 'p1' }));
    const item = s.svc.store.get(s.item.id);
    expect(item).toMatchObject({ status: 'resolved', resolvedByDevice: null, resolution: { source: 'upstream', choice: 'once' } });
    expect(s.calls).toHaveLength(0);
    const kinds = (s.db.prepare(`SELECT kind FROM events ORDER BY seq`).all() as { kind: string }[]).map((r) => r.kind);
    expect(kinds).toContain('approval.resolved');
    const p = await problemOf(s.svc.resolver.resolve(s.item.id, { choice: 'once' }, APPROVER));
    expect([p.status, p.code]).toEqual([409, 'already_resolved']);
    expect(s.calls).toHaveLength(0);
    s.db.close();
  });

  it('an upstream clarify answer resolves a clarify item', () => {
    const s = setup();
    addRun(s.db, { runId: 'r1' });
    s.svc.onEvent(ev('r1', 'clarify.request', { question: 'q', prompt_id: 'c1' }));
    s.svc.onEvent(ev('r1', 'clarify.responded', { prompt_id: 'c1' }));
    expect(s.svc.store.list('resolved')).toHaveLength(1);
    expect((s.db.prepare(`SELECT kind FROM events WHERE kind = 'clarify.resolved'`).all())).toHaveLength(1);
    s.db.close();
  });

  it('a Hermes timeout-deny marks the item expired, not resolved', () => {
    const s = withItem();
    s.svc.onEvent(ev('r1', 'approval.responded', { choice: 'deny', timed_out: true, prompt_id: 'p1' }));
    expect(s.svc.store.get(s.item.id)?.status).toBe('expired');
    expect((s.db.prepare(`SELECT 1 FROM events WHERE kind = 'approval.expired'`).all())).toHaveLength(1);
    s.db.close();
  });

  it("our own answer's upstream echo does not turn the item into an outside answer", async () => {
    const s = withItem();
    // the echo arrives while the resolver is still talking to Hermes
    const echoed = new Promise<void>((resolve) => {
      s.replies.push({ status: 200 });
      const orig = s.svc.store.answering.add.bind(s.svc.store.answering);
      s.svc.store.answering.add = (id: string) => {
        orig(id);
        queueMicrotask(() => {
          s.svc.onEvent(ev('r1', 'approval.responded', { choice: 'once', prompt_id: 'p1' }));
          resolve();
        });
        return s.svc.store.answering;
      };
    });
    const out = await s.svc.resolver.resolve(s.item.id, { choice: 'once' }, APPROVER);
    await echoed;
    expect(out.resolvedByDevice).toBe('dev1');
    expect(s.db.prepare(`SELECT COUNT(*) AS n FROM audit_log WHERE action = 'approval.resolved'`).get()).toEqual({ n: 1 });
    s.db.close();
  });

  it('is 410 expired past expires_at (even before the sweeper ran), and Hermes is not called', async () => {
    const s = withItem();
    s.clock.t += 301_000;
    const p = await problemOf(s.svc.resolver.resolve(s.item.id, { choice: 'once' }, APPROVER));
    expect([p.status, p.code]).toEqual([410, 'expired']);
    expect(s.calls).toHaveLength(0);
    expect(s.svc.store.get(s.item.id)?.status).toBe('expired');
    s.db.close();
  });

  it('Hermes 404 means the request is gone: 410 and the item expires', async () => {
    const s = withItem({ replies: [{ status: 404 }] });
    const p = await problemOf(s.svc.resolver.resolve(s.item.id, { choice: 'once' }, APPROVER));
    expect(p.status).toBe(410);
    expect(s.svc.store.get(s.item.id)?.status).toBe('expired');
    s.db.close();
  });

  it('retries a 503 up to 3 times honouring Retry-After, then succeeds', async () => {
    const s = withItem({ replies: [{ status: 503, headers: { 'retry-after': '1' } }, { status: 503, headers: { 'retry-after': '2' } }, { status: 200 }] });
    const out = await s.svc.resolver.resolve(s.item.id, { choice: 'once' }, APPROVER);
    expect(out.status).toBe('resolved');
    expect(s.calls).toHaveLength(3);
    expect(s.sleeps).toEqual([1000, 2000]);
    s.db.close();
  });

  it('gives up after 3 retries: 503 hermes_busy with Retry-After, the item stays pending', async () => {
    const busy = { status: 503, headers: { 'retry-after': '1' } };
    const s = withItem({ replies: [busy, busy, busy, busy, busy] });
    const p = await problemOf(s.svc.resolver.resolve(s.item.id, { choice: 'once' }, APPROVER));
    expect([p.status, p.code]).toEqual([503, 'hermes_busy']);
    expect(p.retryAfter).toBe(1);
    expect(s.calls).toHaveLength(4);
    expect(s.svc.store.get(s.item.id)?.status).toBe('pending');
    // resolving again is idempotent: it goes through once Hermes is free
    const out = await s.svc.resolver.resolve(s.item.id, { choice: 'once' }, APPROVER);
    expect(out.status).toBe('resolved');
    s.db.close();
  });

  it('caps the whole resolve at 8 s: a long Retry-After is not waited out', async () => {
    const s = withItem({ replies: [{ status: 503, headers: { 'retry-after': '30' } }] });
    const p = await problemOf(s.svc.resolver.resolve(s.item.id, { choice: 'once' }, APPROVER));
    expect([p.status, p.code, p.retryAfter]).toEqual([503, 'hermes_busy', 30]);
    expect(s.sleeps).toEqual([]);
    expect(s.calls).toHaveLength(1);
    expect(s.svc.store.get(s.item.id)?.status).toBe('pending');
    s.db.close();
  });

  it('caps a Hermes that does not answer: the request is aborted at the cap and answers 503 hermes_busy', async () => {
    const s = withItem({ replies: ['hang'], capMs: 60 });
    const t0 = Date.now();
    const p = await problemOf(s.svc.resolver.resolve(s.item.id, { choice: 'once' }, APPROVER));
    expect(Date.now() - t0).toBeLessThan(2000);
    expect([p.status, p.code]).toEqual([503, 'hermes_busy']);
    expect(s.svc.store.get(s.item.id)?.status).toBe('pending');
    s.db.close();
  });

  it('502 when Hermes is unreachable or errors; the item stays pending', async () => {
    const s = withItem({ replies: ['throw', { status: 500 }] });
    expect((await problemOf(s.svc.resolver.resolve(s.item.id, { choice: 'once' }, APPROVER))).code).toBe('hermes_unreachable');
    expect((await problemOf(s.svc.resolver.resolve(s.item.id, { choice: 'once' }, APPROVER))).code).toBe('hermes_error');
    expect(s.svc.store.get(s.item.id)?.status).toBe('pending');
    s.db.close();
  });

  it('400 when the body does not match the kind; 403 without the approve scope; dismiss only for failure/unanswerable', async () => {
    const s = withItem();
    expect((await problemOf(s.svc.resolver.resolve(s.item.id, { answer: 'x' }, APPROVER))).status).toBe(400);
    expect((await problemOf(s.svc.resolver.resolve(s.item.id, { dismiss: true }, APPROVER))).status).toBe(400);
    expect((await problemOf(s.svc.resolver.resolve(s.item.id, { choice: 'once' }, { deviceId: 'd', canApprove: false }))).status).toBe(403);
    expect((await problemOf(s.svc.resolver.resolve('nope', { choice: 'once' }, APPROVER))).code).toBe('inbox_item_not_found');
    expect(s.calls).toHaveLength(0);
    s.db.close();
  });

  it('"always" is audited as approval.always with the summary and payload', async () => {
    const s = withItem();
    await s.svc.resolver.resolve(s.item.id, { choice: 'always' }, APPROVER);
    const row = s.db.prepare(`SELECT detail FROM audit_log WHERE action = 'approval.always'`).get() as { detail: string };
    expect(JSON.parse(row.detail)).toMatchObject({ summary: 'ls /tmp', payload: { command: 'ls /tmp' } });
    s.db.close();
  });

  it('dismisses a failure item', async () => {
    const s = setup();
    addRun(s.db, { runId: 'r1' });
    s.svc.onEvent(ev('r1', 'run.failed', { error: 'x' }));
    const item = s.svc.store.list('pending')[0];
    const out = await s.svc.resolver.resolve(item?.id ?? '', { dismiss: true }, { deviceId: 'd', canApprove: false });
    expect(out.status).toBe('dismissed');
    expect(s.svc.store.list('pending')).toHaveLength(0);
    expect((await problemOf(s.svc.resolver.resolve(item?.id ?? '', { dismiss: true }, APPROVER))).code).toBe('already_resolved');
    s.db.close();
  });
});

describe('expiry sweeper', () => {
  it('expires pending and unanswerable items past expires_at, emits approval.expired, wakes the run', () => {
    const s = setup({ tested: { chatApprovals: 'none' } });
    addRun(s.db, { runId: 'r1' });
    addRun(s.db, { runId: 'chat:s:u', origin: 'chat', sessionId: 's' });
    s.svc.onEvent(ev('r1', 'approval.request', approval('p1')));
    s.svc.onEvent(ev('chat:s:u', 'approval.request', approval('p2'), 'chat'));
    s.clock.t += 299_000;
    expect(s.svc.sweep()).toBe(0);
    s.clock.t += 2000;
    expect(s.svc.sweep()).toBe(2);
    expect(s.svc.store.list('expired')).toHaveLength(2);
    expect(s.db.prepare(`SELECT COUNT(*) AS n FROM events WHERE kind = 'approval.expired'`).get()).toEqual({ n: 2 });
    expect((s.db.prepare(`SELECT status FROM runs WHERE run_id = 'r1'`).get() as { status: string }).status).toBe('running');
    expect(s.svc.sweep()).toBe(0);
    s.db.close();
  });

  it("runs on a timer after start() and stops with stop()", () => {
    const s = setup();
    addRun(s.db, { runId: 'r1' });
    s.svc.onEvent(ev('r1', 'approval.request', approval('p1', { expires_at: 1010 })));
    s.clock.t = 1_010_001;
    expect(s.svc.store.list('pending')).toHaveLength(1);
    s.svc.sweep();
    expect(s.svc.store.list('pending')).toHaveLength(0);
    s.svc.start();
    s.svc.stop();
    s.db.close();
  });
});

describe('retry transport', () => {
  const pick = (t: Partial<TestedHermes>, sid: string | null): string => retryTransport({ chatApprovals: 'run', runsHonourSessionId: false, ...t }, sid);
  it('chat_stream with a session goes as a chat turn; everything else as a run', () => {
    expect(pick({ chatApprovals: 'run' }, 'sess')).toBe('chat_stream');
    expect(pick({ chatApprovals: 'session' }, 'sess')).toBe('chat_stream');
    expect(pick({ chatApprovals: 'run' }, null)).toBe('run');
    expect(pick({ chatApprovals: 'none', runsHonourSessionId: true }, 'sess')).toBe('run'); // chatTransport=runs
    expect(pick({ chatApprovals: 'none', runsHonourSessionId: false }, 'sess')).toBe('run'); // degraded
  });

  function expired(opts: Parameters<typeof setup>[0], run: Parameters<typeof addRun>[1]) {
    const s = setup(opts);
    addRun(s.db, run);
    s.svc.onEvent(ev(run.runId, 'approval.request', approval('p1', { command: 'make deploy' }), run.origin ?? 'run'));
    s.clock.t += 400_000;
    s.svc.sweep();
    const item = s.svc.store.list('expired')[0];
    if (item === undefined) throw new Error('no expired item');
    return { ...s, item };
  }

  it('runs: POST v1/runs with the session header; returns the new run id and starts tracking it', async () => {
    const started: unknown[] = [];
    const s = expired({ tested: { chatApprovals: 'none', runsHonourSessionId: true }, body: '{"run_id":"newrun"}', status: 202 }, { runId: 'r1', sessionId: 'sess' });
    s.svc.attach({ startRun: (i: unknown) => { started.push(i); }, publish: () => undefined } as never);
    const out = await s.svc.retry(s.item.id, 'dev1', 'corr');
    expect(out).toEqual({ runId: 'newrun' });
    expect(s.calls[0]?.url).toBe('http://hermes/v1/runs');
    expect(s.calls[0]?.headers['x-hermes-session-id']).toBe('sess');
    expect(s.calls[0]?.body.input).toBe(retryMessage('make deploy'));
    expect(started).toEqual([expect.objectContaining({ runId: 'newrun', botId: BOT, sessionId: 'sess' })]);
    s.db.close();
  });

  it('chat_stream: opens a chat-stream turn on the session; runId is null', async () => {
    const stream = 'event: run.started\ndata: {"run_id":"hr1"}\n\nevent: run.completed\ndata: {"run_id":"hr1"}\n\n';
    const s = expired({ tested: { chatApprovals: 'run' }, body: stream }, { runId: 'r1', sessionId: 'sess' });
    const published: HubEvent[] = [];
    s.svc.attach({ startRun: () => undefined, publish: (e: HubEvent) => { published.push(e); } } as never);
    expect(await s.svc.retry(s.item.id, 'dev1', 'corr')).toEqual({ runId: null });
    expect(s.calls[0]?.url).toBe('http://hermes/api/sessions/sess/chat/stream');
    expect(s.calls[0]?.body).toEqual({ message: retryMessage('make deploy') });
    await new Promise((r) => setTimeout(r, 50));
    expect(published.map((e) => e.event)).toEqual(['run.started', 'run.completed']);
    s.db.close();
  });

  it('409 not_expired for an item that is not expired; 404 for an unknown one', async () => {
    const s = setup();
    addRun(s.db, { runId: 'r1' });
    s.svc.onEvent(ev('r1', 'approval.request', approval()));
    s.svc.attach({ startRun: () => undefined, publish: () => undefined } as never);
    const id = s.svc.store.list('pending')[0]?.id ?? '';
    expect((await problemOf(s.svc.retry(id, 'd', 'c'))).code).toBe('not_expired');
    expect((await problemOf(s.svc.retry('nope', 'd', 'c'))).code).toBe('inbox_item_not_found');
    s.db.close();
  });
});

describe('event bus', () => {
  let s: ReturnType<typeof setup>;
  beforeEach(() => { s = setup(); });
  afterEach(() => { s.db.close(); });

  const collect = (deviceId: string, lastEventId?: string): { out: string[]; close: () => void } => {
    const out: string[] = [];
    return { out, close: s.svc.bus.open(deviceId, lastEventId, (x) => out.push(x)) };
  };
  const ids = (out: string[]): string[] => out.map((f) => /^id: (\d+)/.exec(f)?.[1] ?? f);

  it('every chat device gets every event; device.revoked only reaches the revoked device', () => {
    const a = collect('A');
    const b = collect('B');
    s.svc.bus.publish('run.started', BOT, 'r1');
    s.svc.bus.publish('device.revoked', '', null, { deviceId: 'B' });
    expect(a.out.map((f) => /event: (\S+)/.exec(f)?.[1])).toEqual(['run.started']);
    expect(b.out.map((f) => /event: (\S+)/.exec(f)?.[1])).toEqual(['run.started', 'device.revoked']);
    a.close();
    s.svc.bus.publish('run.completed', BOT, 'r1');
    expect(a.out).toHaveLength(1);
    expect(b.out).toHaveLength(3);
    expect(JSON.parse(/data: (.*)/.exec(b.out[1] ?? '')?.[1] ?? '{}')).toMatchObject({ kind: 'device.revoked', botId: null, deviceId: 'B' });
  });

  it('starts live without a Last-Event-ID; replays after one', () => {
    for (let i = 0; i < 3; i++) s.svc.bus.publish('inbox.changed', BOT, 'r1', { itemId: String(i) });
    expect(collect('A').out).toEqual([]);
    expect(ids(collect('A', '1').out)).toEqual(['2', '3']);
    expect(ids(collect('A', '3').out)).toEqual([]);
  });

  it('replay skips device.revoked events of other devices', () => {
    s.svc.bus.publish('device.revoked', '', null, { deviceId: 'B' });
    s.svc.bus.publish('run.started', BOT, 'r1');
    expect(ids(collect('A', '0').out)).toEqual(['2']);
    expect(ids(collect('B', '0').out)).toEqual(['1', '2']);
  });

  it('sends reset when the Last-Event-ID was pruned or is newer than anything issued', () => {
    for (let i = 0; i < 5; i++) s.svc.bus.publish('run.started', BOT, `r${String(i)}`);
    s.db.prepare(`DELETE FROM events WHERE seq <= 3`).run();
    expect(collect('A', '1').out[0]).toMatch(/^id: 5\nevent: reset\ndata: \{\}/);
    expect(ids(collect('A', '3').out)).toEqual(['4', '5']); // nothing missing after 3
    expect(collect('A', '99').out[0]).toMatch(/event: reset/);
    expect(collect('A', 'garbage').out[0]).toMatch(/event: reset/);
    s.db.prepare(`DELETE FROM events`).run();
    expect(collect('A', '2').out[0]).toMatch(/event: reset/);
  });

  it('keeps counting after everything was pruned', () => {
    s.svc.bus.publish('run.started', BOT, 'r');
    s.db.prepare(`DELETE FROM events`).run();
    expect(s.svc.bus.publish('run.started', BOT, 'r').seq).toBe(2);
  });

  it('prunes events older than 7 days, then past 50,000 rows, and spent tokens and codes after a day', () => {
    s.svc.bus.publish('run.started', BOT, 'old');
    s.clock.t += EVENT_RETENTION_MS + 1;
    s.svc.bus.publish('run.started', BOT, 'new');
    expect(s.svc.bus.prune().events).toBe(1);
    expect(s.db.prepare(`SELECT run_id FROM events`).all()).toEqual([{ run_id: 'new' }]);

    const ins = s.db.prepare(`INSERT INTO events (bot_id, run_id, kind, payload, created_at) VALUES ('b', 'x', 'run.started', '{}', ?)`);
    s.db.transaction(() => { for (let i = 0; i < EVENT_MAX_ROWS + 10; i++) ins.run(s.clock.t); })();
    expect(s.svc.bus.prune().events).toBe(11);
    expect((s.db.prepare(`SELECT COUNT(*) AS n FROM events`).get() as { n: number }).n).toBe(EVENT_MAX_ROWS);

    s.db.prepare(`INSERT INTO pairing_codes (code_hash, scopes, expires_at, used_at) VALUES (zeroblob(32), 'chat', ?, NULL)`).run(s.clock.t - 2 * 86_400_000);
    s.db.prepare(`INSERT INTO pairing_codes (code_hash, scopes, expires_at, used_at) VALUES (randomblob(32), 'chat', ?, NULL)`).run(s.clock.t + 1000);
    expect(s.svc.bus.prune().codes).toBe(1);
  });
});

describe("hermesAnswerOf", () => {
  it("maps an approval body to a choice and a clarify body to an answer or choiceId", () => {
    expect(hermesAnswerOf("approval", { choice: "once", prompt_id: "p" })).toEqual({ choice: "once" });
    expect(hermesAnswerOf("clarify", { answer: "x", prompt_id: "p" })).toEqual({ answer: "x" });
    expect(hermesAnswerOf("clarify", { choice_id: "c", prompt_id: "p" })).toEqual({ choiceId: "c" });
  });

  it.each([
    ["approval", { prompt_id: "p" }],
    ["approval", { choice: "once", answer: "x", prompt_id: "p" }],
    ["clarify", { choice: "once", prompt_id: "p" }],
    ["clarify", { answer: "x", choice_id: "c", prompt_id: "p" }],
    ["clarify", { prompt_id: "p" }],
  ] as const)("rejects a %s body that does not fit its kind (%j)", (kind, body) => {
    expect(() => hermesAnswerOf(kind, body)).toThrow(HttpProblem);
  });
});
