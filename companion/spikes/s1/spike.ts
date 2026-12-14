/**
 * Spike S1 (spec §9): do API runs surface approvals and clarify requests, and
 * how are those raised in a chat-stream turn answered (ADR 8)?
 *
 * (a) Via POST /v1/runs, with the fake model's guarded terminal call
 *     (`approval-terminal`) and clarify request (`clarify`):
 *     - an approval request arrives on the run stream; POST .../approval
 *       resumes the run and the command really runs (the fake model sees
 *       `s1-probe-42` in the tool result);
 *     - left unanswered, it is denied at approvals.timeout (the command does
 *       not run);
 *     - the same for clarify (POST .../clarify, agent.clarify_timeout).
 * (b) Via POST /api/sessions/{sid}/chat/stream: whether the stream carries a
 *     real run ID (which event and field), how the requests appear, which
 *     route answers them, and whether GET /v1/runs/{rid} shows them. Gives
 *     chatApprovals = run | session | none for tested.json (§5).
 *
 * Mode `bug` (S1_EXPECT=bug, run on a tag before the #98728 fix): only the
 * (a) approval case; passes when the bug shows, i.e. no approval request
 * reaches the run stream and the run ends without one.
 */
import {
  brief,
  fakeRequests,
  findKeys,
  Hermes,
  isTerminal,
  nonce,
  Recorder,
  yamlNumber,
  type SpikeEnv,
} from '../lib/hermes.ts';
import type { SseEvent, SseStream } from '../lib/sse.ts';

export type S1Mode = 'fixed' | 'bug';

export interface S1Options {
  mode: S1Mode;
  /** How long to wait for a request event to show up (ms). */
  requestWaitMs?: number;
  /** Slack added to the Hermes timeouts when waiting for a denial (ms). */
  slackMs?: number;
  quiet?: boolean;
}

export interface S1Result {
  pass: boolean;
  /** For tested.json (§5), when (b) ran. */
  tested?: { chatApprovals: 'run' | 'session' | 'none'; chatApprovalPath?: string; chatClarifyPath?: string };
  recorder: Recorder;
}

const EXECUTED = 's1-probe-42';
const CLARIFY_ANSWER = 'blue';

export const isApprovalRequest = (name: string): boolean => /approval/i.test(name) && /request|required|pending/i.test(name);
export const isClarifyRequest = (name: string): boolean => /clarif/i.test(name) && /request|required|pending|question/i.test(name);

/** Fields an answer echoes back from the request event, when Hermes sent them. */
export function idsOf(e: SseEvent | null): Record<string, unknown> {
  const out: Record<string, unknown> = {};
  for (const k of ['prompt_id', 'execution_generation', 'approval_id', 'clarify_id', 'request_id']) {
    const v = e?.data?.[k];
    if (v !== undefined && v !== null) out[k] = v;
  }
  return out;
}

/** Field names of a request event, for the record (values only for the id-like ones). */
function shapeOf(e: SseEvent): Record<string, unknown> {
  return { name: e.name, sseId: e.id, fields: Object.keys(e.data ?? {}).sort(), ids: idsOf(e) };
}

export function fillTemplate(t: string, v: { sid?: string; rid?: string; promptId?: string }): string {
  return t
    .replace(/^\/+/, '')
    .replace(/\{(session_id|sid|id)\}/g, v.sid ?? '')
    .replace(/\{(run_id|rid)\}/g, v.rid ?? '')
    .replace(/\{prompt_id\}/g, v.promptId ?? '');
}

/** Session-scoped answer routes to try: those /v1/capabilities lists, then the spec's guesses (§5). */
export function sessionCandidates(capabilities: unknown, kind: 'approval' | 'clarify'): string[] {
  const out: string[] = [];
  const endpoints = (capabilities as { endpoints?: Record<string, { method?: string; path?: string }> } | null)?.endpoints ?? {};
  for (const ep of Object.values(endpoints)) {
    const p = ep.path ?? '';
    if ((ep.method ?? 'POST').toUpperCase() !== 'POST') continue;
    if (!p.includes(kind === 'approval' ? 'approv' : 'clarif')) continue;
    if (/\/v1\/runs\//.test(p)) continue;
    out.push(p.replace(/^\/+/, ''));
  }
  const plural = kind === 'approval' ? 'approvals' : 'clarifications';
  for (const g of [`api/sessions/{session_id}/${kind}`, `api/sessions/{session_id}/${plural}`, `api/sessions/{session_id}/${kind}/{prompt_id}`]) {
    if (!out.includes(g)) out.push(g);
  }
  return out;
}

function answerBodies(kind: 'approval' | 'clarify', ids: Record<string, unknown>): Record<string, unknown>[] {
  if (kind === 'approval') return [{ choice: 'once', ...ids }];
  return [
    { response: CLARIFY_ANSWER, ...ids },
    { answer: CLARIFY_ANSWER, ...ids },
    { choice: CLARIFY_ANSWER, ...ids },
  ];
}

export async function runS1(env: SpikeEnv, opts: S1Options): Promise<S1Result> {
  const h = new Hermes(env.hermesUrl, env.apiKey);
  const rec = new Recorder('s1', env.outDir, opts.quiet ?? false);
  const approvalTimeoutS = yamlNumber(env.configText, ['approvals', 'timeout']) ?? 60;
  const clarifyTimeoutS = yamlNumber(env.configText, ['agent', 'clarify_timeout']) ?? 3600;
  const requestWaitMs = opts.requestWaitMs ?? 60_000;
  const slackMs = opts.slackMs ?? 60_000;
  rec.facts.approvalTimeoutS = approvalTimeoutS;
  rec.facts.clarifyTimeoutS = clarifyTimeoutS;
  rec.log(`Hermes ${env.hermesUrl}, image ${env.imageRef}, mode ${opts.mode}`);

  const executedFor = async (n: string): Promise<{ executed: boolean; toolResult: string | null }> => {
    const reqs = await fakeRequests(env.fakeModelUrl, n);
    const after = reqs.filter((r) => r.step >= 1 && r.lastToolResult !== null);
    const toolResult = after[0]?.lastToolResult ?? null;
    return { executed: toolResult?.includes(EXECUTED) ?? false, toolResult };
  };

  /** POST /v1/runs and subscribe to its events. */
  const startRun = async (label: string, scenario: string, n: string): Promise<{ rid: string | null; stream: SseStream | null; evidence: string }> => {
    const r = await h.call('POST', 'v1/runs', { input: `S1 ${label} ${n} #scenario:${scenario}` });
    const rid = (r.json as { run_id?: unknown } | null)?.run_id;
    if (typeof rid !== 'string') return { rid: null, stream: null, evidence: `POST v1/runs → ${String(r.status)} ${brief(r.text)}` };
    const stream = await h.sse('GET', `v1/runs/${rid}/events`);
    return { rid, stream, evidence: `POST v1/runs → ${String(r.status)} run_id ${rid}; events → ${String(stream.status)}` };
  };

  // ---------- (a) approval answered ----------
  let approvalOk = false;
  let bugReproduced = false;
  {
    const n = nonce('s1a-approve');
    const { rid, stream, evidence } = await startRun('approve', 'approval-terminal', n);
    if (!rid || !stream) {
      rec.answer({ id: 'a1', question: 'approval.request arrives on the run stream', answer: 'unknown', evidence });
    } else {
      const req = await stream.waitFor((e) => isApprovalRequest(e.name) || isTerminal(e.name), requestWaitMs);
      const got = req && isApprovalRequest(req.name) ? req : null;
      if (got) rec.facts.runApprovalRequest = shapeOf(got);
      let status = null as unknown;
      if (got) {
        const g = await h.call('GET', `v1/runs/${rid}`);
        status = g.json;
        rec.facts.runStatusWhilePending = { http: g.status, body: g.json, pendingKeys: findKeys(g.json, /pending/i).map((k) => k.path) };
      }
      rec.answer({
        id: 'a1',
        question: 'approval.request arrives on the run stream (POST v1/runs, guarded terminal call)',
        answer: got ? 'yes' : 'no',
        evidence: got
          ? `${evidence}; event \`${got.name}\` after ${String(got.at)} ms, fields ${(shapeOf(got).fields as string[]).join(',')}; GET run status ${brief((status as { status?: unknown } | null)?.status ?? null)}`
          : `${evidence}; no approval event within ${String(requestWaitMs)} ms; events: ${stream.events.map((e) => e.name).join(',')}`,
      });

      if (opts.mode === 'bug') {
        await stream.ended(slackMs + approvalTimeoutS * 1000);
        const terminal = stream.events.find((e) => isTerminal(e.name));
        const ex = await executedFor(n);
        bugReproduced = !got && terminal !== undefined;
        rec.answer({
          id: 'a-bug',
          question: 'Pre-#98728 tag: the run ends without ever raising approval.request (the bug the fixed-mode S1(a) catches)',
          answer: bugReproduced ? 'yes' : 'no',
          evidence: `approval event: ${got ? got.name : 'none'}; terminal: ${terminal?.name ?? 'none'}; command ran: ${String(ex.executed)}; tool result: ${brief(ex.toolResult, 160)}`,
        });
        rec.fixture('run-approval-prefix', 'v1/runs events (pre-fix tag)', stream);
        stream.close();
      } else {
        let answered = false;
        if (got) {
          const a = await h.call('POST', `v1/runs/${rid}/approval`, { choice: 'once', ...idsOf(got) });
          answered = a.status >= 200 && a.status < 300;
          rec.facts.runApprovalAnswer = { route: 'v1/runs/{run_id}/approval', body: { choice: 'once', ...idsOf(got) }, http: a.status, response: a.json };
        }
        await stream.ended(slackMs);
        const terminal = stream.events.find((e) => isTerminal(e.name));
        const ex = await executedFor(n);
        approvalOk = !!got && answered && ex.executed && terminal?.name === 'run.completed';
        rec.answer({
          id: 'a2',
          question: 'POST v1/runs/{id}/approval {choice: once} resumes the run and the command runs',
          answer: approvalOk ? 'yes' : got ? 'no' : 'unknown',
          evidence: `approval POST → ${brief(rec.facts.runApprovalAnswer ?? 'not sent')}; events after: ${stream.events
            .filter((e) => !got || e.at >= got.at)
            .map((e) => e.name)
            .join(',')}; command ran: ${String(ex.executed)}`,
        });
        rec.fixture('run-approval-answered', 'v1/runs events', stream);
        stream.close();
      }
    }
  }

  if (opts.mode === 'bug') {
    rec.write({ image: env.imageRef, mode: opts.mode, bugReproduced });
    return { pass: bugReproduced, recorder: rec };
  }

  // ---------- (a) approval timeout ----------
  let timeoutOk = false;
  {
    const n = nonce('s1a-timeout');
    const { rid, stream, evidence } = await startRun('timeout', 'approval-terminal', n);
    if (rid && stream) {
      const got = await stream.waitFor((e) => isApprovalRequest(e.name), requestWaitMs);
      await stream.ended(approvalTimeoutS * 1000 + slackMs);
      const terminal = stream.events.find((e) => isTerminal(e.name));
      const ex = await executedFor(n);
      timeoutOk = !!got && !ex.executed && terminal !== undefined && ex.toolResult !== null;
      rec.answer({
        id: 'a3',
        question: `An unanswered approval is denied at approvals.timeout (${String(approvalTimeoutS)} s)`,
        answer: got ? (timeoutOk ? 'yes' : 'no') : 'unknown',
        evidence: `${evidence}; request at ${String(got?.at ?? '-')} ms, terminal \`${terminal?.name ?? 'none'}\` at ${String(terminal?.at ?? '-')} ms; command ran: ${String(ex.executed)}; tool result: ${brief(ex.toolResult, 160)}`,
      });
      rec.fixture('run-approval-timeout', 'v1/runs events', stream);
      stream.close();
    } else {
      rec.answer({ id: 'a3', question: 'An unanswered approval is denied at approvals.timeout', answer: 'unknown', evidence });
    }
  }

  // ---------- (a) clarify answered and timed out ----------
  let clarifyRoute: string | null = null;
  for (const variant of ['answer', 'timeout'] as const) {
    const n = nonce(`s1a-clarify-${variant}`);
    const { rid, stream, evidence } = await startRun(`clarify ${variant}`, 'clarify', n);
    const qid = variant === 'answer' ? 'a4' : 'a5';
    if (!rid || !stream) {
      rec.answer({ id: qid, question: `clarify (${variant})`, answer: 'unknown', evidence });
      continue;
    }
    const got = await stream.waitFor((e) => isClarifyRequest(e.name) || isTerminal(e.name), requestWaitMs);
    const req = got && isClarifyRequest(got.name) ? got : null;
    if (req) rec.facts.runClarifyRequest = shapeOf(req);
    if (variant === 'answer') {
      const tries: { body: unknown; http: number; response: unknown }[] = [];
      if (req) {
        for (const body of answerBodies('clarify', idsOf(req))) {
          const a = await h.call('POST', `v1/runs/${rid}/clarify`, body);
          tries.push({ body, http: a.status, response: a.json ?? a.text });
          if (a.status >= 200 && a.status < 300) {
            clarifyRoute = 'v1/runs/{run_id}/clarify';
            break;
          }
          if (a.status === 404 || a.status === 405) break; // no such route: other bodies won't help
        }
      }
      rec.facts.runClarifyAnswer = tries;
      await stream.ended(slackMs);
      const ex = await executedFor(n);
      const ok = !!req && clarifyRoute !== null && (ex.toolResult?.includes(CLARIFY_ANSWER) ?? false);
      rec.answer({
        id: qid,
        question: 'clarify.request arrives on the run stream and POST v1/runs/{id}/clarify answers it',
        answer: req ? (ok ? 'yes' : 'no') : 'no',
        evidence: req
          ? `${evidence}; event \`${req.name}\` fields ${(shapeOf(req).fields as string[]).join(',')}; answers tried ${brief(tries, 400)}; tool result: ${brief(ex.toolResult, 160)}`
          : `${evidence}; no clarify event; events: ${stream.events.map((e) => e.name).join(',')}; tool result: ${brief(ex.toolResult, 160)}`,
      });
      rec.fixture('run-clarify-answered', 'v1/runs events', stream);
    } else {
      await stream.ended(clarifyTimeoutS * 1000 + slackMs);
      const terminal = stream.events.find((e) => isTerminal(e.name));
      const ex = await executedFor(n);
      const ok = !!req && terminal !== undefined && !(ex.toolResult?.includes(CLARIFY_ANSWER) ?? false);
      rec.answer({
        id: qid,
        question: `An unanswered clarify ends at agent.clarify_timeout (${String(clarifyTimeoutS)} s) and the run goes on`,
        answer: req ? (ok ? 'yes' : 'no') : 'unknown',
        evidence: `${evidence}; request at ${String(req?.at ?? '-')} ms, terminal \`${terminal?.name ?? 'none'}\` at ${String(terminal?.at ?? '-')} ms; tool result: ${brief(ex.toolResult, 160)}`,
      });
      rec.fixture('run-clarify-timeout', 'v1/runs events', stream);
    }
    stream.close();
  }

  // ---------- (b) chat-stream turns ----------
  const caps = await h.call('GET', 'v1/capabilities');
  const routes: { approval: string | null; clarify: string | null; runIdOk: boolean } = { approval: null, clarify: null, runIdOk: false };
  for (const kind of ['approval', 'clarify'] as const) {
    const n = nonce(`s1b-${kind}`);
    const sid = `s1b-${kind}-${n}`;
    const created = await h.call('POST', 'api/sessions', { id: sid, title: `S1(b) ${kind}` });
    const stream = await h.sse('POST', `api/sessions/${sid}/chat/stream`, {
      message: `S1b ${kind} ${n} #scenario:${kind === 'approval' ? 'approval-terminal' : 'clarify'}`,
    });
    const isReq = kind === 'approval' ? isApprovalRequest : isClarifyRequest;
    const got = await stream.waitFor((e) => isReq(e.name) || isTerminal(e.name), requestWaitMs);
    const req = got && isReq(got.name) ? got : null;

    // (1) run ID: the first event carrying a run_id-like field
    let runId: { event: string; field: string; value: string } | null = null;
    for (const e of stream.events) {
      const hit = findKeys(e.data, /^(run_id|runId|hermes_run_id)$/).find((k) => typeof k.value === 'string');
      if (hit) {
        runId = { event: e.name, field: hit.path, value: hit.value as string };
        break;
      }
    }
    // Is it a real Hermes run? GET v1/runs/{rid} while the request is pending (4).
    let runLookup: { http: number; status: unknown; pendingKeys: string[] } | null = null;
    if (runId) {
      const g = await h.call('GET', `v1/runs/${runId.value}`);
      runLookup = {
        http: g.status,
        status: (g.json as { status?: unknown } | null)?.status ?? null,
        pendingKeys: findKeys(g.json, /pending/i).map((k) => k.path),
      };
    }
    const realRun = runLookup?.http === 200;
    if (kind === 'approval') routes.runIdOk = realRun;

    // (3) which route answers it
    const tries: { route: string; http: number; response: unknown }[] = [];
    let answeredBy: string | null = null;
    if (req) {
      const ids = idsOf(req);
      const promptId = typeof ids.prompt_id === 'string' ? ids.prompt_id : undefined;
      const candidates: string[] = [];
      if (runId) candidates.push(`v1/runs/{run_id}/${kind}`);
      candidates.push(...sessionCandidates(caps.json, kind));
      outer: for (const template of candidates) {
        const path = fillTemplate(template, { sid, ...(runId ? { rid: runId.value } : {}), ...(promptId ? { promptId } : {}) });
        if (path.includes('//') || path.endsWith('/')) continue;
        for (const body of answerBodies(kind, ids)) {
          const a = await h.call('POST', path, body);
          tries.push({ route: template, http: a.status, response: a.json ?? brief(a.text, 120) });
          if (a.status >= 200 && a.status < 300) {
            answeredBy = template;
            break outer;
          }
          if (a.status === 404 || a.status === 405) break;
        }
      }
    }
    await stream.ended((kind === 'approval' ? approvalTimeoutS : clarifyTimeoutS) * 1000 + slackMs);
    const ex = await executedFor(n);
    const effective = kind === 'approval' ? ex.executed : (ex.toolResult?.includes(CLARIFY_ANSWER) ?? false);
    const works = answeredBy !== null && effective;
    if (works) routes[kind] = answeredBy;

    rec.facts[`chatStream_${kind}`] = {
      sessionCreate: { http: created.status, body: created.json },
      runId,
      runLookup,
      request: req ? shapeOf(req) : null,
      tries,
      answeredBy,
      effective,
      events: stream.events.map((e) => e.name),
    };
    rec.answer({
      id: kind === 'approval' ? 'b1' : 'b5',
      question: `chat/stream (${kind}): does the stream carry a real Hermes run ID, and where?`,
      answer: runId ? (realRun ? 'yes' : 'no') : 'no',
      evidence: runId
        ? `event \`${runId.event}\` field \`${runId.field}\` = ${runId.value}; GET v1/runs/{id} → ${String(runLookup?.http)}`
        : `no run_id-like field in ${String(stream.events.length)} events`,
    });
    rec.answer({
      id: kind === 'approval' ? 'b2' : 'b6',
      question: `chat/stream (${kind}): how does the request appear in the stream?`,
      answer: req ? 'yes' : 'no',
      evidence: req
        ? `event \`${req.name}\`, sse id ${String(req.id)}, fields ${(shapeOf(req).fields as string[]).join(',')}, ids ${brief(idsOf(req))}`
        : `no ${kind} event; events: ${stream.events.map((e) => e.name).join(',')}; tool result: ${brief(ex.toolResult, 160)}`,
    });
    rec.answer({
      id: kind === 'approval' ? 'b3' : 'b7',
      question: `chat/stream (${kind}): which endpoint answers it?`,
      answer: works ? 'yes' : 'no',
      evidence: `${answeredBy ? `\`POST ${answeredBy}\`` : 'none'}; ${kind === 'approval' ? 'command ran' : 'answer reached the model'}: ${String(effective)}; tried ${brief(tries, 400)}`,
    });
    rec.answer({
      id: kind === 'approval' ? 'b4' : 'b8',
      question: `chat/stream (${kind}): does GET v1/runs/{rid} show the turn's pending control?`,
      answer: runLookup && runLookup.pendingKeys.length > 0 ? 'yes' : 'no',
      evidence: runLookup ? `GET → ${String(runLookup.http)}, status ${brief(runLookup.status)}, pending keys ${runLookup.pendingKeys.join(',') || 'none'}` : 'no run ID to look up',
    });
    rec.fixture(`chat-stream-${kind}`, 'api/sessions/{id}/chat/stream', stream);
    stream.close();
  }

  // chatApprovals (§5): run when the run route answers both; session when another route does; else none.
  let tested: NonNullable<S1Result['tested']>;
  if (routes.runIdOk && routes.approval === 'v1/runs/{run_id}/approval') {
    tested = { chatApprovals: 'run' };
  } else if (routes.approval !== null) {
    tested = { chatApprovals: 'session', chatApprovalPath: routes.approval, ...(routes.clarify ? { chatClarifyPath: routes.clarify } : {}) };
  } else {
    tested = { chatApprovals: 'none' };
  }
  rec.facts.clarifyRunRoute = clarifyRoute;
  rec.answer({
    id: 'b9',
    question: 'chatApprovals for tested.json',
    answer: tested.chatApprovals === 'none' ? 'no' : 'yes',
    evidence: `${JSON.stringify(tested)} (clarify answered by ${routes.clarify ?? 'no route'})`,
  });

  const pass = approvalOk && timeoutOk;
  rec.write({ image: env.imageRef, mode: opts.mode, pass, tested });
  return { pass, tested, recorder: rec };
}
