// Client for deploy/test/front.sh, run in a container on `backend` (service
// `front-test`, compose.test.yaml). It does what a phone does, through the
// front (Caddy on plain HTTP, the same Caddyfile as at home):
//
//   1. Web Access answers (/api/status);
//   2. signs in with the username and password (Hermes's native flow);
//   3. opens Hermes's socket (/api/ws) and chats: a reply on the fake model's
//      `multi-step` scenario must stream, its first delta arriving while the
//      reply is still going (the front does not hold the socket's frames back);
//   4. the push relay and ntfy answer on their own names.
//
// Exits 0 when every check passes.
import { createHash, randomBytes, randomUUID } from 'node:crypto';

const WEB = process.env.WEB_URL;
const NTFY = process.env.NTFY_URL;
const RELAY = process.env.RELAY_URL;
const USER = process.env.WEB_USER;
const PASSWORD = process.env.WEB_PASSWORD;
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
if (!WEB || !NTFY || !RELAY || !USER || !PASSWORD) fatal('WEB_URL, NTFY_URL, RELAY_URL, WEB_USER and WEB_PASSWORD must be set');

// ── 1. Web Access ─────────────────────────────────────────────────────────
const status = await fetch(`${WEB}/api/status`);
const version = status.ok ? (await status.json()).version : null;
check(status.ok && typeof version === 'string', `Web Access through the front: /api/status ${status.status}, Hermes ${version}`);

// ── 2. sign in ────────────────────────────────────────────────────────────
const b64url = (b) => b.toString('base64url');
const verifier = b64url(randomBytes(32));
const challenge = b64url(createHash('sha256').update(verifier).digest());
const q = new URLSearchParams({
  provider: 'basic', code_challenge: challenge, code_challenge_method: 'S256',
  redirect_uri: 'http://127.0.0.1:9/x', state: 's', public_host_hop: '1',
});
const authorize = await fetch(`${WEB}/auth/native/authorize?${q}`, { redirect: 'manual' });
const cookie = authorize.headers.getSetCookie().map((c) => c.split(';')[0]).join('; ');
const login = await fetch(`${WEB}/auth/password-login`, {
  method: 'POST',
  headers: { 'content-type': 'application/json', cookie },
  body: JSON.stringify({ provider: 'basic', username: USER, password: PASSWORD, next: '' }),
});
if (!login.ok) fatal(`password-login through the front: HTTP ${login.status} ${await login.text()}`);
const code = new URL((await login.json()).next).searchParams.get('code');
const tokenRes = await fetch(`${WEB}/auth/native/token`, {
  method: 'POST',
  headers: { 'content-type': 'application/json' },
  body: JSON.stringify({ code, code_verifier: verifier }),
});
if (!tokenRes.ok) fatal(`native token through the front: HTTP ${tokenRes.status}`);
const { access_token: token } = await tokenRes.json();
check(typeof token === 'string' && token.length > 0, 'signed in through the front (username and password)');
const profiles = await fetch(`${WEB}/api/profiles`, { headers: { authorization: `Bearer ${token}` } });
check(profiles.ok, `the dashboard API takes the sign-in: /api/profiles ${profiles.status}`);

// ── 3. the socket ─────────────────────────────────────────────────────────
const wsUrl = `${WEB.replace(/^http/, 'ws')}/api/ws?token=${encodeURIComponent(token)}`;
const ws = new WebSocket(wsUrl);
await new Promise((resolve, reject) => {
  ws.addEventListener('open', resolve, { once: true });
  ws.addEventListener('error', () => reject(new Error('socket did not open')), { once: true });
}).catch((e) => fatal(e.message));
check(true, 'socket (/api/ws) opens through the front');
let next = 0;
const waiting = new Map();
const events = [];
ws.addEventListener('message', (m) => {
  const f = JSON.parse(m.data);
  if (f.id !== undefined && waiting.has(f.id)) {
    waiting.get(f.id)(f);
    waiting.delete(f.id);
  } else if (f.params?.type) {
    events.push({ at: Date.now(), type: f.params.type, payload: f.params.payload ?? f.params });
  }
});
const call = (method, params) => new Promise((resolve, reject) => {
  const id = ++next;
  waiting.set(id, (f) => (f.error ? reject(new Error(`${method}: ${JSON.stringify(f.error)}`)) : resolve(f.result)));
  ws.send(JSON.stringify({ jsonrpc: '2.0', id, method, params }));
  setTimeout(() => reject(new Error(`${method}: no answer`)), 30_000).unref();
});
const created = await call('session.create', {});
const sid = created.session_id;
const sentAt = Date.now();
await call('prompt.submit', { session_id: sid, text: 'front test #scenario:multi-step', submission_id: randomUUID() });
const end = Date.now() + 60_000;
while (Date.now() < end && !events.some((e) => e.type === 'message.complete')) {
  await new Promise((r) => setTimeout(r, 200));
}
const first = events.find((e) => e.type === 'message.delta' || e.type === 'tool.start');
const done = events.find((e) => e.type === 'message.complete');
check(Boolean(done), `a reply completes over the socket (${events.length} events)`);
if (first && done) {
  const spread = done.at - first.at;
  check(spread >= MIN_SPREAD_MS, `events stream through the front: first ${first.at - sentAt} ms after sending, ${spread} ms before the end`);
}
ws.close();

// ── 4. relay and ntfy ─────────────────────────────────────────────────────
const relay = await fetch(`${RELAY}/healthz`).catch(() => null);
check(relay?.ok === true, `push relay through the front: /healthz ${relay?.status}`);
const ntfy = await fetch(`${NTFY}/v1/health`).catch(() => null);
const healthy = ntfy?.ok ? (await ntfy.json()).healthy : false;
check(healthy === true, `ntfy through the front: /v1/health ${ntfy?.status}`);

if (failures.length > 0) process.exit(1);
console.log('front client: all checks passed');
