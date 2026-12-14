/**
 * A stand-in Hermes API server for the spike unit tests. It is not a model of
 * any Hermes release: it implements the behaviour the spikes look for, so the
 * tests can check that each spike reads it correctly, in both directions.
 *
 * - `fixed`: approval.request / clarify.request on the run stream with
 *   prompt_id and execution_generation, answered by POST v1/runs/{id}/approval
 *   and /clarify, denied at the timeout; SSE `id:` lines with Last-Event-ID
 *   replay; any number of subscribers; Idempotency-Key; X-Hermes-Session-Id;
 *   429 at maxConcurrentRuns; chat/stream carries the real run ID; resolve-unknown.
 * - `buggy`: the pre-#98728 behaviour (a guarded command is denied with no
 *   approval.request), and none of the S8 extras: no `id:`, one subscriber,
 *   no idempotency, header ignored, chat/stream run IDs not registered.
 *
 * The agent loop calls the real fake model (test/contract/fake-model), so the
 * spikes' check on the fake model's recorded tool results works as in CI.
 */
import { randomUUID } from 'node:crypto';
import { createServer, type IncomingMessage, type Server, type ServerResponse } from 'node:http';

export type StubMode = 'fixed' | 'buggy';

export interface StubOptions {
  mode: StubMode;
  key: string;
  fakeModelUrl: string;
  approvalTimeoutMs: number;
  clarifyTimeoutMs: number;
  maxConcurrentRuns: number;
}

interface Pending {
  kind: 'approval' | 'clarify';
  promptId: string;
  resolve: (answer: string | null) => void;
}

interface Run {
  id: string;
  status: string;
  sessionId: string | null;
  events: { seq: number; name: string; data: Record<string, unknown> }[];
  subscribers: Set<ServerResponse>;
  pending: Pending | null;
  stopped: boolean;
  /** Only for chat/stream turns. */
  chatSink: ((name: string, data: Record<string, unknown>) => void) | null;
}

const TOOLS = [
  { type: 'function', function: { name: 'terminal', parameters: { type: 'object' } } },
  { type: 'function', function: { name: 'clarify', parameters: { type: 'object' } } },
];

export function createStubHermes(opts: StubOptions): { server: Server; restart: () => void } {
  let runs = new Map<string, Run>();
  const issued = new Set<string>();
  const idem = new Map<string, string>();
  const sessions = new Map<string, { role: string; content: string }[]>();
  const fixed = opts.mode === 'fixed';

  const active = () => [...runs.values()].filter((r) => !/completed|failed|cancelled/.test(r.status)).length;

  function emit(run: Run, name: string, data: Record<string, unknown>): void {
    const seq = run.events.length + 1;
    const payload = { event: name, run_id: run.id, timestamp: Date.now() / 1000, ...data };
    run.events.push({ seq, name, data: payload });
    for (const res of run.subscribers) writeRunEvent(res, seq, payload);
    run.chatSink?.(name, payload);
    if (/^run\.(completed|failed|cancelled)$/.test(name)) {
      for (const res of run.subscribers) res.end(': stream closed\n\n');
      run.subscribers.clear();
    }
  }

  function writeRunEvent(res: ServerResponse, seq: number, payload: Record<string, unknown>): void {
    res.write(`${fixed ? `id: ${String(seq)}\n` : ''}data: ${JSON.stringify(payload)}\n\n`);
  }

  function ask(run: Run, kind: 'approval' | 'clarify', data: Record<string, unknown>, timeoutMs: number): Promise<string | null> {
    return new Promise((resolve) => {
      const promptId = `p_${randomUUID().slice(0, 8)}`;
      const timer = setTimeout(() => {
        run.pending = null;
        run.status = 'running';
        resolve(null);
      }, timeoutMs);
      run.pending = {
        kind,
        promptId,
        resolve: (a) => {
          clearTimeout(timer);
          run.pending = null;
          run.status = 'running';
          resolve(a);
        },
      };
      run.status = kind === 'approval' ? 'waiting_for_approval' : 'waiting_for_clarify';
      emit(run, `${kind}.request`, { ...data, prompt_id: promptId, execution_generation: 1 });
    });
  }

  async function model(messages: unknown[]): Promise<{ content: string | null; tool_calls?: { id: string; function: { name: string; arguments: string } }[] }> {
    const r = await fetch(`${opts.fakeModelUrl}/v1/chat/completions`, {
      method: 'POST',
      headers: { 'content-type': 'application/json' },
      body: JSON.stringify({ model: 'fake-model', messages, tools: TOOLS }),
    });
    const body = (await r.json()) as { choices: { message: { content: string | null; tool_calls?: { id: string; function: { name: string; arguments: string } }[] } }[] };
    return body.choices[0]?.message ?? { content: null };
  }

  async function tool(run: Run, name: string, args: Record<string, unknown>): Promise<string> {
    if (name === 'terminal') {
      const command = str(args.command);
      if (!/\brm\s+-[^\s]*r/.test(command)) return 'Mon Dec 14 00:00:00 UTC 2026';
      if (!fixed) return 'BLOCKED: approval required but this session is unattended (unattended_mode: deny).';
      const a = await ask(run, 'approval', { command, description: 'recursive delete', choices: ['once', 'session', 'always', 'deny'] }, opts.approvalTimeoutMs);
      if (a === null) return 'BLOCKED: Action timed out without user response. Silence is not consent.';
      if (a === 'deny') return 'BLOCKED: Action denied by user.';
      return '{"output": "s1-probe-42", "exit_code": 0}';
    }
    if (name === 'clarify') {
      const a = await ask(run, 'clarify', { question: args.question, choices: args.choices }, opts.clarifyTimeoutMs);
      return a === null ? '{"error": "no response (timed out)"}' : JSON.stringify({ question: args.question, user_response: a });
    }
    return 'unknown tool';
  }

  async function agent(run: Run, input: string): Promise<void> {
    run.status = 'running';
    emit(run, 'run.started', {});
    const messages: Record<string, unknown>[] = [{ role: 'user', content: input }];
    try {
      for (let step = 0; step < 6; step++) {
        const msg = await model(messages);
        if (run.stopped) break;
        if (!msg.tool_calls?.length) {
          const text = msg.content ?? '';
          emit(run, 'message.delta', { delta: text });
          if (run.sessionId) sessions.get(run.sessionId)?.push({ role: 'user', content: input }, { role: 'assistant', content: text });
          run.status = 'completed';
          emit(run, 'run.completed', { output: text });
          return;
        }
        messages.push({ role: 'assistant', content: msg.content, tool_calls: msg.tool_calls });
        for (const tc of msg.tool_calls) {
          emit(run, 'tool.started', { tool: tc.function.name });
          const out = await tool(run, tc.function.name, JSON.parse(tc.function.arguments) as Record<string, unknown>);
          emit(run, 'tool.completed', { tool: tc.function.name, error: out.startsWith('BLOCKED') });
          messages.push({ role: 'tool', tool_call_id: tc.id, content: out });
        }
      }
      run.status = 'cancelled';
      emit(run, 'run.cancelled', {});
    } catch (e) {
      run.status = 'failed';
      emit(run, 'run.failed', { error: String(e) });
    }
  }

  function newRun(sessionId: string | null): Run {
    const run: Run = { id: `run_${randomUUID().replace(/-/g, '')}`, status: 'queued', sessionId, events: [], subscribers: new Set(), pending: null, stopped: false, chatSink: null };
    runs.set(run.id, run);
    issued.add(run.id);
    return run;
  }

  async function handle(req: IncomingMessage, res: ServerResponse): Promise<unknown> {
    const url = new URL(req.url ?? '/', 'http://stub');
    const path = url.pathname;
    const method = req.method ?? 'GET';
    if (path === '/health') return json(res, 200, { status: 'ok', platform: 'hermes-agent', version: fixed ? '1.0.3-stub' : '0.21.6-stub' });
    if (req.headers.authorization !== `Bearer ${opts.key}`) return json(res, 401, { error: 'unauthorized' });
    const body = method === 'POST' ? await readJson(req) : {};
    let m: RegExpExecArray | null;

    if (method === 'GET' && path === '/v1/capabilities') {
      return json(res, 200, { object: 'hermes.api_server.capabilities', endpoints: { run_approval: { method: 'POST', path: '/v1/runs/{run_id}/approval' } } });
    }
    if (method === 'POST' && path === '/v1/runs') {
      const key = req.headers['idempotency-key'];
      if (fixed && typeof key === 'string' && idem.has(key)) return json(res, 202, { run_id: idem.get(key), status: 'started' });
      if (active() >= opts.maxConcurrentRuns) {
        res.setHeader('retry-after', '1');
        return json(res, 429, { error: { message: `Too many concurrent runs (max ${String(opts.maxConcurrentRuns)})`, code: 'rate_limit_exceeded' } });
      }
      const header = req.headers['x-hermes-session-id'];
      const sid = (fixed && typeof header === 'string' ? header : null) ?? (typeof body.session_id === 'string' ? body.session_id : null);
      const run = newRun(sid && sessions.has(sid) ? sid : null);
      if (fixed && typeof key === 'string') idem.set(key, run.id);
      void agent(run, str(body.input));
      return json(res, 202, { run_id: run.id, status: 'started' });
    }
    if ((m = /^\/v1\/runs\/([^/]+)(?:\/([a-z-]+))?$/.exec(path))) {
      const id = m[1] ?? '';
      const action = m[2];
      if (method === 'POST' && action === 'resolve-unknown') {
        if (!issued.has(id)) return json(res, 404, { error: { code: 'run_not_found' } });
        return json(res, 200, { run_id: id, status: 'lost' });
      }
      const run = runs.get(id);
      if (!run) return json(res, 404, { error: { message: `Run not found: ${id}`, code: 'run_not_found' } });
      if (method === 'GET' && !action) {
        return json(res, 200, {
          object: 'hermes.run',
          run_id: id,
          status: run.status,
          session_id: run.sessionId,
          ...(fixed ? { pending_controls: run.pending ? [{ kind: run.pending.kind, prompt_id: run.pending.promptId }] : [] } : {}),
        });
      }
      if (method === 'GET' && action === 'events') {
        if (!fixed && run.subscribers.size > 0) return json(res, 409, { error: 'already subscribed' });
        res.writeHead(200, { 'content-type': 'text/event-stream', 'cache-control': 'no-cache' });
        const after = Number(req.headers['last-event-id'] ?? '0');
        const replay = fixed ? run.events.filter((e) => e.seq > after) : run.events;
        for (const e of replay) writeRunEvent(res, e.seq, e.data);
        if (/completed|failed|cancelled/.test(run.status)) {
          res.end(': stream closed\n\n');
          return;
        }
        run.subscribers.add(res);
        res.on('close', () => run.subscribers.delete(res));
        return;
      }
      if (method === 'POST' && (action === 'approval' || action === 'clarify')) {
        if (run.pending?.kind !== action) return json(res, 409, { error: { code: `${action}_not_pending` } });
        if (body.prompt_id !== run.pending.promptId) return json(res, 409, { error: { code: 'stale_prompt' } });
        const answer = action === 'approval' ? str(body.choice) : typeof body.response === 'string' ? body.response : null;
        if (answer === null || answer === '') return json(res, 400, { error: { code: 'invalid_answer' } });
        run.pending.resolve(answer);
        emit(run, `${action}.responded`, { choice: answer });
        return json(res, 200, { run_id: id, resolved: 1 });
      }
      if (method === 'POST' && action === 'stop') {
        run.stopped = true;
        run.pending?.resolve(null);
        return json(res, 200, { run_id: id, status: 'stopping' });
      }
      return json(res, 404, { error: 'no route' });
    }
    if (method === 'POST' && path === '/api/sessions') {
      const id = typeof body.id === 'string' ? body.id : `api_${randomUUID().slice(0, 8)}`;
      sessions.set(id, []);
      return json(res, 201, { id, object: 'hermes.session' });
    }
    if ((m = /^\/api\/sessions\/([^/]+)\/messages$/.exec(path)) && method === 'GET') {
      const s = sessions.get(m[1] ?? '');
      return s ? json(res, 200, { object: 'list', data: s }) : json(res, 404, { error: 'no session' });
    }
    if ((m = /^\/api\/sessions\/([^/]+)\/chat\/stream$/.exec(path)) && method === 'POST') {
      const sid = m[1] ?? '';
      if (!sessions.has(sid)) return json(res, 404, { error: 'no session' });
      res.writeHead(200, { 'content-type': 'text/event-stream' });
      const run = newRun(sid);
      if (!fixed) runs.delete(run.id); // pre-fix: a locally minted ID, unknown to v1/runs
      let open = true;
      res.on('close', () => {
        open = false;
      });
      run.chatSink = (name, data) => {
        if (open) res.write(`event: ${name}\ndata: ${JSON.stringify({ ...data, session_id: sid })}\n\n`);
        if (open && /^run\.(completed|failed|cancelled)$/.test(name)) {
          res.write(`event: done\ndata: {}\n\n`);
          res.end();
        }
      };
      void agent(run, str(body.message));
      return true;
    }
    return json(res, 404, { error: `no route ${method} ${path}` });
  }

  const server = createServer((req, res) => {
    handle(req, res).catch((e: unknown) => {
      if (!res.headersSent) json(res, 500, { error: String(e) });
    });
  });
  return {
    server,
    restart: () => {
      for (const r of runs.values()) {
        r.stopped = true;
        r.pending?.resolve(null);
        for (const s of r.subscribers) s.destroy();
      }
      runs = new Map();
    },
  };
}

async function readJson(req: IncomingMessage): Promise<Record<string, unknown>> {
  const chunks: Buffer[] = [];
  for await (const c of req) chunks.push(c as Buffer);
  try {
    return JSON.parse(Buffer.concat(chunks).toString('utf8')) as Record<string, unknown>;
  } catch {
    return {};
  }
}

function json(res: ServerResponse, status: number, value: unknown): true {
  const text = JSON.stringify(value);
  res.writeHead(status, { 'content-type': 'application/json' });
  res.end(text);
  return true;
}

const str = (v: unknown): string => (typeof v === 'string' ? v : '');
