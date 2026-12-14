/**
 * Spike S8 (spec §9): run API facts the plan assumes. Each question ends yes
 * or no with evidence; each "no" is already absorbed by the design.
 *
 *   q1 Where is the Hermes version reported?
 *   q2 Does Idempotency-Key de-duplicate POST v1/runs?
 *   q3 Does v1/runs honour X-Hermes-Session-Id (issue #84406)? → runsHonourSessionId
 *   q4 Does Last-Event-ID resume a run's event stream?
 *   q5 Can a run have several event subscribers?
 *   q6 Does chat/stream keep running when the client disconnects?
 *   q7 Does a 429 come at max_concurrent_runs?
 *   q8 Which image tag carries the #98728 fix? (from S1's result on this image)
 *   q9 Does resolve-unknown work after a gateway restart?
 *
 * Two phases, because q9 needs the gateway restarted from outside the
 * container: `before` answers q1–q8, leaves one slow run in flight and writes
 * `needs-restart`; deploy/test/run-spikes.sh restarts Hermes and runs `after`.
 */
import { existsSync, readFileSync, writeFileSync } from 'node:fs';
import { join } from 'node:path';
import { brief, fakeRequests, findKeys, Hermes, isTerminal, nonce, Recorder, sleep, yamlNumber, type Finding, type SpikeEnv } from '../lib/hermes.ts';

export interface S8Options {
  phase: 'before' | 'after';
  quiet?: boolean;
  /** Scale for the waits tied to the fake model's scripted delays (unit tests use small values). */
  delays?: { slowShortMs: number; settleMs: number };
}

export interface S8Result {
  pass: boolean;
  needsRestart: boolean;
  runsHonourSessionId?: boolean;
  recorder: Recorder;
}

interface State {
  probeRunId: string | null;
  findings: Finding[];
  facts: Record<string, unknown>;
  eventNames: Record<string, string[]>;
}

const TERMINAL_STATUS = /^(completed|failed|cancelled|canceled|lost|expired)$/;

async function waitRun(h: Hermes, rid: string, ms: number): Promise<{ status: string | null; body: unknown }> {
  const end = Date.now() + ms;
  let last: unknown = null;
  while (Date.now() < end) {
    const r = await h.call('GET', `v1/runs/${rid}`);
    last = r.json;
    const s = (r.json as { status?: unknown } | null)?.status;
    if (typeof s === 'string' && TERMINAL_STATUS.test(s)) return { status: s, body: r.json };
    await sleep(500);
  }
  return { status: null, body: last };
}

const runIdOf = (json: unknown): string | null => {
  const v = (json as { run_id?: unknown } | null)?.run_id;
  return typeof v === 'string' ? v : null;
};

export async function runS8(env: SpikeEnv, opts: S8Options): Promise<S8Result> {
  const h = new Hermes(env.hermesUrl, env.apiKey);
  const rec = new Recorder('s8', env.outDir, opts.quiet ?? false);
  const statePath = join(rec.dir, 'state.json');
  const delays = opts.delays ?? { slowShortMs: 6000, settleMs: 8000 };

  if (opts.phase === 'after') {
    const state = existsSync(statePath) ? (JSON.parse(readFileSync(statePath, 'utf8')) as State) : null;
    if (state) {
      rec.findings.push(...state.findings);
      Object.assign(rec.facts, state.facts);
      for (const [k, v] of Object.entries(state.eventNames)) rec.eventNames.set(k, new Set(v));
    }
    const rid = state?.probeRunId ?? null;
    if (!rid) {
      rec.answer({ id: 'q9', question: 'Does resolve-unknown work after a gateway restart?', answer: 'unknown', evidence: 'no run was left in flight before the restart' });
    } else {
      const g = await h.call('GET', `v1/runs/${rid}`);
      const r = await h.call('POST', `v1/runs/${rid}/resolve-unknown`, {});
      const g2 = await h.call('GET', `v1/runs/${rid}`);
      const control = await h.call('POST', `v1/runs/run_${'0'.repeat(32)}/resolve-unknown`, {});
      rec.facts.resolveUnknown = {
        getBefore: { http: g.status, body: g.json },
        resolve: { http: r.status, body: r.json ?? r.text },
        getAfter: { http: g2.status, body: g2.json },
        neverExisted: { http: control.status, body: control.json ?? control.text },
      };
      const ok = r.status >= 200 && r.status < 300;
      rec.answer({
        id: 'q9',
        question: 'Does resolve-unknown work after a gateway restart?',
        answer: ok ? 'yes' : 'no',
        evidence: `run ${rid} in flight at restart; after it GET v1/runs/{id} → ${String(g.status)}; POST .../resolve-unknown → ${String(r.status)} ${brief(r.json ?? r.text, 160)}; GET again → ${String(g2.status)} ${brief((g2.json as { status?: unknown } | null)?.status ?? null)}; never-existed id → ${String(control.status)}`,
      });
    }
    const runsHonourSessionId = rec.facts.runsHonourSessionId === true;
    const pass = rec.findings.length > 0 && rec.findings.every((f) => f.answer !== 'unknown');
    rec.write({ image: env.imageRef, phase: 'after', pass, tested: { runsHonourSessionId } });
    return { pass, needsRestart: false, runsHonourSessionId, recorder: rec };
  }

  // ---------- q1 version ----------
  {
    const where: string[] = [];
    for (const path of ['health', 'health/detailed', 'v1/capabilities']) {
      const r = await h.call('GET', path);
      for (const k of findKeys(r.json, /version/i)) {
        if (typeof k.value === 'string' || typeof k.value === 'number') where.push(`GET /${path} → ${k.path}=${String(k.value)} (${String(r.status)})`);
      }
    }
    rec.facts.versionFields = where;
    rec.answer({
      id: 'q1',
      question: 'Where is the Hermes version reported?',
      answer: where.length > 0 ? 'yes' : 'no',
      evidence: where.length > 0 ? where.join('; ') : 'no version field in /health, /health/detailed or /v1/capabilities',
    });
  }

  // ---------- q2 idempotency ----------
  {
    const n = nonce('s8-idem');
    const headers = { 'Idempotency-Key': n };
    const a = await h.call('POST', 'v1/runs', { input: `S8 idempotency ${n}` }, headers);
    const b = await h.call('POST', 'v1/runs', { input: `S8 idempotency ${n}` }, headers);
    const ra = runIdOf(a.json);
    const rb = runIdOf(b.json);
    for (const rid of [ra, rb]) if (rid) await waitRun(h, rid, 30_000);
    const fake = await fakeRequests(env.fakeModelUrl, n);
    const same = ra !== null && ra === rb;
    rec.answer({
      id: 'q2',
      question: 'Does Idempotency-Key de-duplicate POST v1/runs?',
      answer: ra && rb ? (same ? 'yes' : 'no') : 'unknown',
      evidence: `two POSTs with the same key → ${String(a.status)} ${String(ra)} / ${String(b.status)} ${String(rb)}; the model was called for ${String(fake.length)} run(s)`,
    });
  }

  // ---------- q3 X-Hermes-Session-Id on v1/runs ----------
  {
    const n = nonce('s8-sess');
    const sid = `s8-${n}`;
    const created = await h.call('POST', 'api/sessions', { id: sid, title: 'S8 session probe' });
    const r = await h.call('POST', 'v1/runs', { input: `S8 header ${n}` }, { 'X-Hermes-Session-Id': sid });
    const rid = runIdOf(r.json);
    const run = rid ? await waitRun(h, rid, 30_000) : { status: null, body: null };
    const msgs = await h.call('GET', `api/sessions/${sid}/messages`);
    const landed = msgs.text.includes(n);
    // For comparison: the body field (hermes_agent 0.19.0 reads `session_id` from the body).
    const n2 = nonce('s8-sessbody');
    const r2 = await h.call('POST', 'v1/runs', { input: `S8 body ${n2}`, session_id: sid });
    const rid2 = runIdOf(r2.json);
    if (rid2) await waitRun(h, rid2, 30_000);
    const msgs2 = await h.call('GET', `api/sessions/${sid}/messages`);
    const bodyLanded = msgs2.text.includes(n2);
    rec.facts.runsHonourSessionId = landed;
    rec.facts.runsHonourBodySessionId = bodyLanded;
    rec.answer({
      id: 'q3',
      question: 'Does v1/runs honour X-Hermes-Session-Id, so the run lands in the session (#84406)? (runsHonourSessionId)',
      answer: rid && created.status < 300 ? (landed ? 'yes' : 'no') : 'unknown',
      evidence: `POST api/sessions → ${String(created.status)}; POST v1/runs with the header → ${String(r.status)}, run ${String(rid)} ${String(run.status)}, its session_id ${brief((run.body as { session_id?: unknown } | null)?.session_id ?? null)}; GET session messages → ${String(msgs.status)}, run's message there: ${String(landed)}. With body session_id instead: ${String(bodyLanded)}`,
    });
  }

  // ---------- q4 Last-Event-ID ----------
  {
    const n = nonce('s8-resume');
    const r = await h.call('POST', 'v1/runs', { input: `S8 resume ${n} #scenario:multi-step` });
    const rid = runIdOf(r.json);
    if (!rid) {
      rec.answer({ id: 'q4', question: 'Does Last-Event-ID resume a run event stream?', answer: 'unknown', evidence: `POST v1/runs → ${String(r.status)}` });
    } else {
      const s1 = await h.sse('GET', `v1/runs/${rid}/events`);
      const cut = await s1.waitFor((e) => /tool\.completed/.test(e.name) || isTerminal(e.name), 30_000);
      s1.close();
      const firstPart = s1.events.slice(0, cut ? s1.events.indexOf(cut) + 1 : s1.events.length);
      const lastId = [...firstPart].reverse().find((e) => e.id !== null)?.id ?? null;
      await sleep(300);
      const s2 = await h.sse('GET', `v1/runs/${rid}/events`, undefined, lastId ? { 'Last-Event-ID': lastId } : {});
      await s2.ended(delays.settleMs + 20_000);
      const ids = s2.events.map((e) => e.id);
      const resumedAfter = lastId !== null && s2.events.length > 0 && s2.events.every((e) => e.id !== null && Number(e.id) > Number(lastId));
      const completed = s2.events.some((e) => isTerminal(e.name));
      rec.fixture('run-resume-first', 'v1/runs events', s1);
      rec.fixture('run-resume-second', 'v1/runs events', s2);
      rec.answer({
        id: 'q4',
        question: 'Does Last-Event-ID resume a run event stream?',
        answer: lastId === null ? 'no' : resumedAfter && completed ? 'yes' : 'no',
        evidence: `first subscription: ${firstPart.map((e) => `${e.name}#${String(e.id)}`).join(',')} then disconnect; ${lastId === null ? 'events carry no `id:` field; ' : `Last-Event-ID ${lastId}; `}reconnect → ${String(s2.status)} ${brief(s2.errorBody ?? '', 120)} events ${s2.events.map((e) => e.name).join(',') || 'none'} ids ${ids.join(',') || 'none'}`,
      });
      s2.close();
    }
  }

  // ---------- q5 several subscribers ----------
  {
    const n = nonce('s8-subs');
    const r = await h.call('POST', 'v1/runs', { input: `S8 subscribers ${n} #scenario:multi-step` });
    const rid = runIdOf(r.json);
    if (!rid) {
      rec.answer({ id: 'q5', question: 'Can a run have several event subscribers?', answer: 'unknown', evidence: `POST v1/runs → ${String(r.status)}` });
    } else {
      const [a, b] = await Promise.all([h.sse('GET', `v1/runs/${rid}/events`), h.sse('GET', `v1/runs/${rid}/events`)]);
      await Promise.all([a.ended(delays.settleMs + 20_000), b.ended(delays.settleMs + 20_000)]);
      const na = a.events.map((e) => e.name);
      const nb = b.events.map((e) => e.name);
      const both = na.some(isTerminal) && nb.some(isTerminal) && na.join() === nb.join();
      rec.fixture('run-subscriber-a', 'v1/runs events', a);
      rec.fixture('run-subscriber-b', 'v1/runs events', b);
      rec.answer({
        id: 'q5',
        question: 'Can a run have several event subscribers (each gets every event)?',
        answer: both ? 'yes' : 'no',
        evidence: `A (${String(a.status)}): ${na.join(',') || 'none'}; B (${String(b.status)}): ${nb.join(',') || 'none'}`,
      });
      a.close();
      b.close();
    }
  }

  // ---------- q6 chat/stream after client disconnect ----------
  {
    const n = nonce('s8-drain');
    const sid = `s8-drain-${n}`;
    await h.call('POST', 'api/sessions', { id: sid, title: 'S8 disconnect probe' });
    const s = await h.sse('POST', `api/sessions/${sid}/chat/stream`, { message: `S8 disconnect ${n} #scenario:slow-short` });
    const first = await s.waitFor(() => true, 10_000);
    s.close();
    await sleep(delays.slowShortMs + delays.settleMs);
    const msgs = await h.call('GET', `api/sessions/${sid}/messages`);
    const finished = msgs.text.includes('slow-short scenario finished');
    rec.fixture('chat-stream-disconnect', 'api/sessions/{id}/chat/stream', s);
    rec.answer({
      id: 'q6',
      question: 'Does chat/stream keep running when the client disconnects?',
      answer: first ? (finished ? 'yes' : 'no') : 'unknown',
      evidence: `stream → ${String(s.status)}, disconnected after \`${first?.name ?? 'nothing'}\`; ${String((delays.slowShortMs + delays.settleMs) / 1000)} s later the session's messages ${finished ? 'hold' : 'lack'} the scripted reply (GET messages → ${String(msgs.status)})`,
    });
  }

  // ---------- q7 429 at max_concurrent_runs ----------
  let probeRunId: string | null;
  {
    const max = yamlNumber(env.configText, ['gateway', 'api_server', 'max_concurrent_runs']) ?? 4;
    const accepted: string[] = [];
    let limited: { at: number; retryAfter: string | null; body: unknown } | null = null;
    for (let i = 0; i < max + 2; i++) {
      const r = await h.call('POST', 'v1/runs', { input: `S8 slot ${String(i)} ${nonce('s8-slot')} #scenario:slow` });
      const rid = runIdOf(r.json);
      if (r.status === 429) {
        limited = { at: i, retryAfter: r.headers.get('retry-after'), body: r.json ?? r.text };
        break;
      }
      if (rid) accepted.push(rid);
      await sleep(200);
    }
    rec.facts.concurrency = { max, accepted: accepted.length, limited };
    rec.answer({
      id: 'q7',
      question: `Does a 429 come at max_concurrent_runs (${String(max)})?`,
      answer: limited ? 'yes' : 'no',
      evidence: limited
        ? `${String(accepted.length)} slow runs accepted, then 429 (Retry-After ${String(limited.retryAfter)}) ${brief(limited.body, 160)}${accepted.length < max ? ' (fewer than max: other work held slots)' : ''}`
        : `${String(accepted.length)} slow runs accepted with no 429`,
    });
    // Keep one slow run in flight across the restart (q9); stop the rest.
    probeRunId = accepted[0] ?? null;
    const stops: number[] = [];
    for (const rid of accepted.slice(1)) stops.push((await h.call('POST', `v1/runs/${rid}/stop`, {})).status);
    rec.facts.stoppedSlotRuns = stops;
  }

  // ---------- q8 the #98728 fix ----------
  {
    const s1Path = join(env.outDir, 's1', 'results.json');
    const s1 = existsSync(s1Path) ? (JSON.parse(readFileSync(s1Path, 'utf8')) as { pass?: boolean; image?: string; mode?: string }) : null;
    rec.answer({
      id: 'q8',
      question: 'Does this image carry the #98728 fix (API-run approvals surface under unattended_mode: deny)?',
      answer: s1 && s1.mode === 'fixed' ? (s1.pass ? 'yes' : 'no') : 'unknown',
      evidence: s1
        ? `S1(a) on ${String(s1.image)}: ${s1.pass ? 'approval.request surfaced, resumed on approval, denied at timeout' : 'failed (see s1/results.md)'}`
        : 'S1 has not run on this image',
    });
  }

  if (!probeRunId) {
    rec.answer({ id: 'q9', question: 'Does resolve-unknown work after a gateway restart?', answer: 'unknown', evidence: 'no slow run was accepted to leave in flight across the restart' });
  }
  const pass = rec.findings.every((f) => f.answer !== 'unknown');
  const state: State = {
    probeRunId,
    findings: rec.findings,
    facts: rec.facts,
    eventNames: Object.fromEntries([...rec.eventNames].map(([k, v]) => [k, [...v]])),
  };
  writeFileSync(statePath, `${JSON.stringify(state, null, 2)}\n`);
  if (probeRunId) writeFileSync(join(rec.dir, 'needs-restart'), `${probeRunId}\n`);
  rec.write({ image: env.imageRef, phase: 'before', pass, probeRunId });
  return { pass, needsRestart: probeRunId !== null, runsHonourSessionId: rec.facts.runsHonourSessionId === true, recorder: rec };
}
