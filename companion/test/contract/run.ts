/**
 * Contract test (spec §Testing "Contract", card C8), run by
 * deploy/test/run-contract.sh in the contract-runner container of
 * compose.test.yaml, against a real Hermes and the fake model, **through the
 * companion** (every Hermes call goes to COMPANION_URL/bots/default/hermes/...
 * with a paired device token).
 *
 *   1. run + approval: POST v1/runs → approval.request on the proxied run
 *      stream → resolve → run.completed, and the guarded command really ran;
 *   2. run + clarify: the same for clarify;
 *   3. chat-stream turn needing approval, then one needing clarify: the request
 *      appears in the stream, is answered by the route tested.json's
 *      chatApprovals mode names (run | session), and the turn completes. Under
 *      `none` it asserts the configured fallback instead: a main-thread turn as
 *      a run carrying X-Hermes-Session-Id, with approval, which must complete;
 *   4. chat stream with tool chips (tool.started / tool.completed, then done).
 *
 * It also checks the proxied responses against companion/openapi/companion.v1.yaml,
 * FAILS when any upstream event name is missing from src/events/mapping.ts,
 * and records every stream as <fixtures>/<tag>/*.sse.
 *
 * How a request is resolved: through the companion's inbox when its OpenAPI has
 * one (GET /inbox, POST /inbox/{id}/resolve; the item must carry an
 * `answer_route`); until it has, straight to Hermes on the internal network.
 * The results say which one ran (`resolver`).
 *
 * Env: COMPANION_URL, PAIRING_CODE, HERMES_URL, HERMES_ENV_FILE, FAKE_MODEL_URL,
 * HERMES_IMAGE_REF, COMPANION_DIR (the repo's companion/), CONTRACT_OUT.
 */
import { mkdirSync, readFileSync, writeFileSync } from 'node:fs';
import { join } from 'node:path';
import { parse as parseYaml } from 'yaml';
import { fakeRequests, nonce, readEnv, sleep } from '../../spikes/lib/hermes.ts';
import { openSse, type SseEvent, type SseStream } from '../../spikes/lib/sse.ts';
import { isApprovalRequest, isClarifyRequest, idsOf } from '../../spikes/s1/spike.ts';
import { loadTested } from '../../src/hermes/tested.ts';
import type { Transport } from '../../src/events/mapping.ts';
import {
  chatAnswerRoute,
  upstreamName,
  fixtureName,
  fixtureTag,
  hasInbox,
  openApiProblems,
  unmappedEvents,
  type Kind,
  type Observed,
  type SeenEvents,
} from './lib.ts';

const EXECUTED = 's1-probe-42';
const CLARIFY_ANSWER = 'blue';
const WAIT_MS = Number(process.env.CONTRACT_WAIT_MS ?? 60_000);

const env = readEnv();
const companionUrl = (process.env.COMPANION_URL ?? 'http://companion:8080').replace(/\/$/, '');
const companionDir = process.env.COMPANION_DIR ?? '/companion';
const outDir = process.env.CONTRACT_OUT ?? '/out';
const tested = loadTested(join(companionDir, 'src/hermes/tested.json'));
const openapi = parseYaml(readFileSync(join(companionDir, 'openapi/companion.v1.yaml'), 'utf8')) as Parameters<typeof hasInbox>[0];

const observed: Observed[] = [];
const seen: SeenEvents[] = [];
const results: { id: string; title: string; ok: boolean; detail: string }[] = [];
const fixtures: { name: string; transport: Transport; raw: string }[] = [];
let token = '';

const record = (id: string, title: string, ok: boolean, detail: string): boolean => {
  results.push({ id, title, ok, detail });
  console.log(`[contract] ${ok ? 'PASS' : 'FAIL'} ${id} ${title}\n    ${detail}`);
  return ok;
};

const nm = (e: SseEvent): string => upstreamName(e);
const isTerminal = (e: SseEvent): boolean => /^run\.(completed|failed|cancelled)$/.test(nm(e)) || nm(e) === 'done' || nm(e) === 'error';

async function companion(method: string, path: string, body?: unknown, extra: Record<string, string> = {}): Promise<{ status: number; json: unknown; text: string }> {
  const res = await fetch(`${companionUrl}/${path.replace(/^\//, '')}`, {
    method,
    headers: { authorization: `Bearer ${token}`, 'content-type': 'application/json', ...extra },
    ...(body === undefined ? {} : { body: JSON.stringify(body) }),
  });
  const text = await res.text();
  let json: unknown = null;
  try {
    json = JSON.parse(text);
  } catch {
    // not JSON
  }
  observed.push({ method, path: `/${path.replace(/^\//, '')}`.split('?')[0] ?? path, status: res.status, contentType: res.headers.get('content-type') });
  return { status: res.status, json, text };
}

const hermesPath = (p: string): string => `bots/default/hermes/${p.replace(/^\//, '')}`;

async function stream(method: string, path: string, body?: unknown, extra: Record<string, string> = {}): Promise<SseStream> {
  const s = await openSse(`${companionUrl}/${hermesPath(path)}`, {
    method,
    headers: { authorization: `Bearer ${token}`, accept: 'text/event-stream', 'content-type': 'application/json', ...extra },
    ...(body === undefined ? {} : { body: JSON.stringify(body) }),
  });
  observed.push({ method, path: `/${hermesPath(path)}`, status: s.status, contentType: s.headers.get('content-type') });
  return s;
}

/** Finishes with a stream: keeps its events for the mapping check and its bytes as a fixture. */
function keep(s: SseStream, scenario: string, transport: Transport): void {
  seen.push({ stream: scenario, transport, names: [...new Set(s.events.map(nm))] });
  fixtures.push({ name: fixtureName(transport, scenario), transport, raw: s.raw() });
  s.close();
}

async function toolResultFor(n: string): Promise<string | null> {
  const reqs = await fakeRequests(env.fakeModelUrl, n);
  return reqs.filter((r) => r.step >= 1 && r.lastToolResult !== null)[0]?.lastToolResult ?? null;
}

let resolver: 'inbox' | 'hermes-direct' = 'hermes-direct';

/** Answers a request: via the inbox (item must have an answer_route) or, until it exists, directly. */
async function resolveRequest(kind: Kind, rid: string, req: SseEvent, route: string, sid?: string): Promise<{ ok: boolean; detail: string }> {
  const choice = kind === 'approval' ? 'once' : CLARIFY_ANSWER;
  if (resolver === 'inbox') {
    const deadline = Date.now() + 10_000;
    for (;;) {
      const list = await companion('GET', 'inbox');
      const items = (Array.isArray(list.json) ? list.json : []) as Record<string, unknown>[];
      // Spec §4: InboxItem is camelCase and does not expose the answer route (the resolver uses it internally).
      // A chat-stream item's runId may be the companion's own `chat:<session>:<turn>` key, so match by session too.
      const item = items.find(
        (i) => i.kind === kind && i.status !== 'resolved' && ((rid && i.runId === rid) || (sid && i.sessionId === sid)),
      );
      if (item) {
        if (item.answerable !== true) return { ok: false, detail: `inbox item ${String(item.id)} is not answerable (status ${String(item.status)})` };
        const r = await companion('POST', `inbox/${String(item.id)}/resolve`, kind === 'approval' ? { choice } : { answer: choice });
        return { ok: r.status >= 200 && r.status < 300, detail: `inbox ${String(item.id)} resolve → ${String(r.status)}` };
      }
      if (Date.now() > deadline) return { ok: false, detail: 'no inbox item for the request within 10 s' };
      await sleep(500);
    }
  }
  const body = kind === 'approval' ? { choice, ...idsOf(req) } : { response: choice, ...idsOf(req) };
  const r = await fetch(`${env.hermesUrl}/${route}`, {
    method: 'POST',
    headers: { authorization: `Bearer ${env.apiKey}`, 'content-type': 'application/json' },
    body: JSON.stringify(body),
  });
  return { ok: r.ok, detail: `direct POST ${route}${sid ? ` (session ${sid})` : ''} → ${String(r.status)}` };
}

/** A run (POST v1/runs) that raises `kind`, is resolved, and completes. */
async function runScenario(id: string, kind: Kind, scenario: string, session?: string): Promise<boolean> {
  const title = `run + ${kind}${session ? ' as a main-thread run (fallback)' : ''}`;
  const n = nonce(`contract-${id}`);
  const created = await companion('POST', hermesPath('v1/runs'), { input: `contract ${id} ${n} #scenario:${scenario}` }, session ? { 'x-hermes-session-id': session } : {});
  const rid = (created.json as { run_id?: unknown } | null)?.run_id;
  if (typeof rid !== 'string') return record(id, title, false, `POST v1/runs → ${String(created.status)} ${created.text.slice(0, 160)}`);
  const s = await stream('GET', `v1/runs/${rid}/events`);
  const isReq = kind === 'approval' ? isApprovalRequest : isClarifyRequest;
  const req = await s.waitFor((e) => isReq(nm(e)) || isTerminal(e), WAIT_MS);
  if (!req || !isReq(nm(req))) {
    keep(s, `${scenario}${session ? '-session' : ''}`, 'runs');
    return record(id, title, false, `no ${kind} request on the proxied run stream; events: ${s.events.map(nm).join(',')}`);
  }
  const answered = await resolveRequest(kind, rid, req, `v1/runs/${rid}/${kind}`);
  await s.ended(WAIT_MS);
  const done = s.events.find((e) => nm(e) === 'run.completed');
  const tool = await toolResultFor(n);
  const effective = kind === 'approval' ? (tool?.includes(EXECUTED) ?? false) : (tool?.includes(CLARIFY_ANSWER) ?? false);
  keep(s, `${scenario}${session ? '-session' : ''}`, 'runs');
  return record(id, title, answered.ok && !!done && effective, `${nm(req)}; ${answered.detail}; run.completed: ${String(!!done)}; effective: ${String(effective)}`);
}

/** A chat-stream turn whose tool call needs `kind`. */
async function chatScenario(id: string, kind: Kind, scenario: string): Promise<boolean> {
  const mode = tested.chatApprovals;
  const title = `chat-stream ${kind} (chatApprovals=${mode})`;
  if (mode === 'none') {
    // Configured fallback (§5): the main-thread turn goes out as a run with the session ID, with its approval.
    const sid = `contract-${id}-${nonce('s')}`;
    await companion('POST', hermesPath('api/sessions'), { id: sid, title: `contract ${id}` });
    return runScenario(id, kind, scenario, sid);
  }
  const n = nonce(`contract-${id}`);
  const sid = `contract-${id}-${n}`;
  const created = await companion('POST', hermesPath('api/sessions'), { id: sid, title: `contract ${id}` });
  if (created.status >= 300) return record(id, title, false, `POST api/sessions → ${String(created.status)} ${created.text.slice(0, 160)}`);
  const s = await stream('POST', `api/sessions/${sid}/chat/stream`, { message: `contract ${id} ${n} #scenario:${scenario}` });
  const isReq = kind === 'approval' ? isApprovalRequest : isClarifyRequest;
  const req = await s.waitFor((e) => isReq(nm(e)) || isTerminal(e), WAIT_MS);
  if (!req || !isReq(nm(req))) {
    keep(s, kind, 'chatStream');
    return record(id, title, false, `status ${String(s.status)}; no ${kind} request in the stream; events: ${s.events.map(nm).join(',')}`);
  }
  const rid = s.events.map((e) => (e.data?.run_id as string | undefined) ?? null).find((v) => typeof v === 'string') ?? '';
  const route = chatAnswerRoute(tested, kind, { sid, rid });
  if (!route) {
    keep(s, kind, 'chatStream');
    return record(id, title, false, `tested.json has no answer route for ${kind} in mode ${mode}`);
  }
  const answered = await resolveRequest(kind, rid, req, route, sid);
  await s.ended(WAIT_MS);
  const done = s.events.find((e) => ['run.completed', 'done'].includes(nm(e)));
  const tool = await toolResultFor(n);
  const effective = kind === 'approval' ? (tool?.includes(EXECUTED) ?? false) : (tool?.includes(CLARIFY_ANSWER) ?? false);
  keep(s, kind, 'chatStream');
  return record(id, title, answered.ok && !!done && effective, `${nm(req)} (run_id ${rid || 'none'}); answered via ${route}: ${answered.detail}; turn completed: ${String(!!done)}; effective: ${String(effective)}`);
}

async function toolChips(): Promise<boolean> {
  const n = nonce('contract-chips');
  const sid = `contract-chips-${n}`;
  await companion('POST', hermesPath('api/sessions'), { id: sid, title: 'contract chips' });
  const s = await stream('POST', `api/sessions/${sid}/chat/stream`, { message: `contract chips ${n} #scenario:multi-step` });
  await s.ended(WAIT_MS);
  const names = s.events.map(nm);
  const ok = names.includes('tool.started') && names.includes('tool.completed') && names.includes('done');
  keep(s, 'chips', 'chatStream');
  return record('c5', 'chat stream with tool chips', ok, `events: ${[...new Set(names)].join(',')}`);
}

async function main(): Promise<number> {
  const pair = await fetch(`${companionUrl}/pair`, {
    method: 'POST',
    headers: { 'content-type': 'application/json' },
    body: JSON.stringify({ code: process.env.PAIRING_CODE ?? '', deviceName: 'contract-test', platform: 'ci' }),
  });
  const paired = (await pair.json().catch(() => null)) as { token?: string } | null;
  observed.push({ method: 'POST', path: '/pair', status: pair.status, contentType: pair.headers.get('content-type') });
  if (pair.status !== 201 || !paired?.token) {
    console.log(`[contract] FAIL pairing → ${String(pair.status)}`);
    return 1;
  }
  token = paired.token;
  const caps = await companion('GET', 'capabilities');
  const hermesVersion = (caps.json as { hermes?: { version?: string } } | null)?.hermes?.version ?? null;
  resolver = hasInbox(openapi) ? 'inbox' : 'hermes-direct';
  console.log(`[contract] image ${env.imageRef}; hermes ${String(hermesVersion)}; chatApprovals=${tested.chatApprovals}; resolver=${resolver}`);

  await runScenario('c1', 'approval', 'approval-terminal');
  await runScenario('c2', 'clarify', 'clarify');
  await chatScenario('c3', 'approval', 'approval-terminal');
  await chatScenario('c4', 'clarify', 'clarify');
  await toolChips();

  const problems = openApiProblems(openapi, observed);
  record('o1', 'proxied responses match the OpenAPI subset', problems.length === 0, problems.join('; ') || `${String(observed.length)} responses checked`);
  const unmapped = unmappedEvents(seen);
  record(
    'm1',
    'every upstream event name is in events/mapping.ts',
    unmapped.length === 0,
    unmapped.map((u) => `${u.transport}:${u.name} (${u.stream})`).join(', ') || `${String(new Set(seen.flatMap((s) => s.names)).size)} distinct names`,
  );

  const tag = fixtureTag(env.imageRef, hermesVersion);
  const dir = join(outDir, 'fixtures', 'hermes', tag);
  mkdirSync(dir, { recursive: true });
  for (const f of fixtures) writeFileSync(join(dir, f.name), f.raw);
  const failed = results.filter((r) => !r.ok);
  const doc = { image: env.imageRef, hermesVersion, tag, chatApprovals: tested.chatApprovals, resolver, at: new Date().toISOString(), pass: failed.length === 0, results };
  writeFileSync(join(outDir, 'contract-results.json'), `${JSON.stringify(doc, null, 2)}\n`);
  const md = [
    '## Contract test',
    '',
    `Image \`${env.imageRef}\` (Hermes ${String(hermesVersion)}), chatApprovals \`${tested.chatApprovals}\`, resolver \`${resolver}\`.`,
    '',
    '| # | Case | Result | Detail |',
    '| --- | --- | --- | --- |',
    ...results.map((r) => `| ${r.id} | ${r.title} | ${r.ok ? 'pass' : '**FAIL**'} | ${r.detail.replace(/\|/g, '\\|')} |`),
    '',
    `Fixtures: \`fixtures/hermes/${tag}/\` (${String(fixtures.length)} files).`,
    '',
  ].join('\n');
  writeFileSync(join(outDir, 'contract-results.md'), md);
  return failed.length === 0 ? 0 : 1;
}

process.exit(await main().catch((e: unknown) => {
  console.error('[contract] crashed:', e);
  return 1;
}));
