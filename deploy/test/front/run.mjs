// Client for deploy/test/front.sh, run in a container on `backend` (service
// `front-test`, compose.test.yaml). It talks to the companion through the
// front (FRONT_URL) and checks:
//
//   1. SSE is not buffered: a run on the fake model's `multi-step` scenario
//      emits its first event at once and its last about 5 s later; the first
//      event must reach this client while the run is still going.
//   2. X-Forwarded-For reaches the companion: a bad pairing attempt through
//      the front is recorded by the companion with THIS container's address,
//      not the front's (front.sh reads the audit log and compares). A second
//      attempt straight to the companion, with a forged X-Forwarded-For, must
//      not take the forged address either.
//
// Prints `MY_IP=<address>` for front.sh. Exits 0 when its own checks pass.
import { networkInterfaces } from 'node:os';
import { randomUUID } from 'node:crypto';

const FRONT = process.env.FRONT_URL;
const DIRECT = process.env.COMPANION_URL;
const CODE = process.env.PAIRING_CODE;
const FORGED = '203.0.113.9';
const MIN_SPREAD_MS = 3000; // the scenario's own pause is 5 s

const failures = [];
const check = (ok, what) => {
  console.log(`${ok ? 'ok  ' : 'FAIL'} ${what}`);
  if (!ok) failures.push(what);
};
const fatal = (msg) => {
  console.log(`FAIL ${msg}`);
  process.exit(1);
};

if (!FRONT || !DIRECT || !CODE) fatal('FRONT_URL, COMPANION_URL and PAIRING_CODE must be set');

const myIp = Object.values(networkInterfaces())
  .flat()
  .find((i) => i && i.family === 'IPv4' && !i.internal)?.address;
if (!myIp) fatal('this container has no address');
console.log(`MY_IP=${myIp}`);

const json = { 'content-type': 'application/json' };

// ── pair through the front ────────────────────────────────────────────────
const paired = await fetch(`${FRONT}/pair`, {
  method: 'POST',
  headers: json,
  body: JSON.stringify({ code: CODE, deviceName: 'front-test', platform: 'linux' }),
});
if (paired.status !== 201) fatal(`POST /pair through the front: HTTP ${paired.status} ${await paired.text()}`);
const { token } = await paired.json();
const auth = { authorization: `Bearer ${token}` };
check(true, 'pairing works through the front');

// ── 1. SSE through the front ──────────────────────────────────────────────
const started = await fetch(`${FRONT}/bots/default/hermes/v1/runs`, {
  method: 'POST',
  headers: { ...json, ...auth, 'idempotency-key': randomUUID() },
  body: JSON.stringify({ input: 'front test #scenario:multi-step' }),
});
if (started.status !== 202 && started.status !== 200) fatal(`POST runs: HTTP ${started.status} ${await started.text()}`);
const runId = (await started.json()).run_id;
if (!runId) fatal('POST runs did not return a run_id');

const t0 = Date.now();
const events = await fetch(`${FRONT}/bots/default/hermes/v1/runs/${runId}/events`, { headers: { ...auth, accept: 'text/event-stream' } });
check(events.status === 200, `GET events through the front: HTTP ${events.status}`);
check((events.headers.get('content-type') ?? '').startsWith('text/event-stream'), `content-type is ${events.headers.get('content-type')}`);

const arrivals = []; // ms since the request, one per chunk that carries data
const reader = events.body.getReader();
const decoder = new TextDecoder();
const deadline = setTimeout(() => reader.cancel().catch(() => {}), 40_000);
let text = '';
for (;;) {
  const { done, value } = await reader.read();
  if (done) break;
  const chunk = decoder.decode(value, { stream: true });
  text += chunk;
  if (/(^|\n)data:/.test(chunk)) arrivals.push(Date.now() - t0);
}
clearTimeout(deadline);
console.log(`event chunks arrived at (ms): ${arrivals.join(', ')}`);
check(arrivals.length >= 2, `the stream delivered ${arrivals.length} separate data chunks (need at least 2)`);
if (arrivals.length >= 2) {
  const spread = arrivals[arrivals.length - 1] - arrivals[0];
  check(spread >= MIN_SPREAD_MS, `first and last event ${spread} ms apart (>= ${MIN_SPREAD_MS}): events are delivered as they happen, not in one block at the end`);
}
check(/finished/i.test(text) || /completed/i.test(text), 'the stream reaches the run\'s end');

// ── 2. X-Forwarded-For ────────────────────────────────────────────────────
// Wrong code on purpose: the companion audits `pair.failed` with the client
// address it believes. Row 1: through the front. Row 2: straight to the
// companion (not a trusted proxy), with a forged header.
const bad = (url, headers = {}) =>
  fetch(`${url}/pair`, { method: 'POST', headers: { ...json, ...headers }, body: JSON.stringify({ code: 'AAAAAAAAAAAAAAAAAAAAAAAAAA', deviceName: 'x', platform: 'linux' }) });
const viaFront = await bad(FRONT, { 'x-forwarded-for': FORGED });
check(viaFront.status === 401, `bad code through the front (with a forged header): HTTP ${viaFront.status}`);
const direct = await bad(DIRECT, { 'x-forwarded-for': FORGED });
check(direct.status === 401, `bad code straight to the companion (forged header): HTTP ${direct.status}`);

if (failures.length > 0) {
  console.log(`\n${failures.length} check(s) failed`);
  process.exit(1);
}
console.log('\nfront checks passed (front.sh now compares the recorded client addresses)');
