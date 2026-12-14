// A stub of the Hermes API server's run routes, for testing the harness without the Compose stack.
// Mirrors the shapes in hermes-agent gateway/platforms/api_server.py (see lib/hermes.ts).
//
// Standalone: `node test/stub-hermes.ts [port]` answers every task correctly for model
// "eval-fallback" and gets about a quarter wrong for any other model.
import { createServer, type IncomingMessage, type Server } from 'node:http';
import type { AddressInfo } from 'node:net';
import { dirname, join } from 'node:path';
import { fileURLToPath } from 'node:url';
import { score } from '../lib/check.ts';
import { loadTasks, renderPrompt, type Task } from '../lib/tasks.ts';

export interface StubReply {
  output?: string;
  /** Polls that see "running" before the terminal status. */
  polls?: number;
  /** Ask for approval once before finishing. */
  approval?: boolean;
  fail?: string;
  /** Never finish (to test timeouts). */
  hang?: boolean;
}

export interface StubOptions {
  apiKey: string;
  profile: string;
  reply: (input: string, model: string) => StubReply | Promise<StubReply>;
  /** Return 429 with Retry-After for the first N POSTs. */
  busyFirst?: number;
}

interface StubRun {
  id: string;
  reply: StubReply;
  polls: number;
  status: string;
  approvalPending: boolean;
  created: number;
  updated: number;
}

export interface Stub {
  url: string;
  server: Server;
  requests: { method: string; path: string; body: unknown }[];
  runs: Map<string, StubRun>;
  close: () => Promise<void>;
}

async function readBody(req: IncomingMessage): Promise<unknown> {
  const chunks: Buffer[] = [];
  for await (const c of req) chunks.push(c as Buffer);
  const s = Buffer.concat(chunks).toString('utf8');
  return s ? (JSON.parse(s) as unknown) : null;
}

export async function startStub(o: StubOptions, port = 0): Promise<Stub> {
  const runs = new Map<string, StubRun>();
  const requests: Stub['requests'] = [];
  let busy = o.busyFirst ?? 0;
  let seq = 0;
  const prefix = o.profile ? `/p/${o.profile}` : '';

  const server = createServer((req, res) => {
    void (async () => {
      const send = (status: number, body: unknown, headers: Record<string, string> = {}): true => {
        res.writeHead(status, { 'content-type': 'application/json', ...headers }).end(JSON.stringify(body));
        return true;
      };
      const url = new URL(req.url ?? '/', 'http://x');
      const body = req.method === 'POST' ? await readBody(req) : null;
      requests.push({ method: req.method ?? '', path: url.pathname, body });
      if (!url.pathname.startsWith(prefix + '/')) return send(404, { error: { message: 'unknown profile' } });
      if (req.headers.authorization !== `Bearer ${o.apiKey}`) return send(401, { error: { message: 'unauthorised' } });
      const path = url.pathname.slice(prefix.length);
      const now = (): number => Date.now() / 1000;

      if (req.method === 'GET' && path === '/health') return send(200, { status: 'ok' });

      if (req.method === 'POST' && path === '/v1/runs') {
        if (busy > 0) {
          busy--;
          return send(429, { error: { message: 'busy' } }, { 'retry-after': '0.01' });
        }
        const b = body as { input?: unknown; model?: unknown };
        if (typeof b.input !== 'string' || !b.input) return send(400, { error: { message: "Missing 'input' field" } });
        const reply = await o.reply(b.input, typeof b.model === 'string' ? b.model : '');
        const id = `run_${String(++seq)}`;
        const t = now();
        runs.set(id, { id, reply, polls: 0, status: 'queued', approvalPending: false, created: t, updated: t });
        return send(202, { run_id: id, status: 'started' });
      }

      const m = /^\/v1\/runs\/([^/]+)(?:\/(approval|stop))?$/.exec(path);
      const run = m?.[1] ? runs.get(m[1]) : undefined;
      if (!m || !run) return send(404, { error: { message: 'Run not found', code: 'run_not_found' } });

      if (req.method === 'POST' && m[2] === 'approval') {
        if (!run.approvalPending) return send(409, { error: { message: 'no pending approval' } });
        run.approvalPending = false;
        run.reply = { ...run.reply, approval: false };
        run.status = 'running';
        return send(200, { object: 'hermes.run.approval_response', run_id: run.id, choice: (body as { choice?: string }).choice, resolved: 1 });
      }
      if (req.method === 'POST' && m[2] === 'stop') {
        run.status = 'cancelled';
        run.updated = now();
        return send(200, { run_id: run.id, status: 'stopping' });
      }
      if (req.method === 'GET' && !m[2]) {
        if (!['completed', 'failed', 'cancelled', 'waiting_for_approval'].includes(run.status)) {
          run.polls++;
          if (run.reply.hang) run.status = 'running';
          else if (run.reply.approval) {
            run.status = 'waiting_for_approval';
            run.approvalPending = true;
          } else if (run.polls > (run.reply.polls ?? 1)) {
            run.status = run.reply.fail ? 'failed' : 'completed';
            run.updated = now();
          } else run.status = 'running';
        }
        const out: Record<string, unknown> = {
          object: 'hermes.run',
          run_id: run.id,
          status: run.status,
          created_at: run.created,
          updated_at: run.updated,
        };
        if (run.status === 'completed') {
          out['output'] = run.reply.output ?? '';
          out['usage'] = { input_tokens: 10, output_tokens: 5, total_tokens: 15 };
        }
        if (run.status === 'failed') out['error'] = run.reply.fail;
        return send(200, out);
      }
      return send(405, { error: { message: 'method not allowed' } });
    })().catch((e: unknown) => {
      res.writeHead(500).end(String(e));
    });
  });
  await new Promise<void>((r) => server.listen(port, '127.0.0.1', r));
  return {
    url: `http://127.0.0.1:${String((server.address() as AddressInfo).port)}`,
    server,
    requests,
    runs,
    close: () =>
      new Promise((r) => {
        server.close(() => {
          r();
        });
        server.closeAllConnections();
      }),
  };
}

const CANDIDATES = ['urgent', 'action', 'fyi', 'spam', '2'];

/** The answer that passes `task`'s check (or a plausible text for manual checks). */
export function oracleAnswer(task: Task): string {
  const c = task.check;
  switch (c.type) {
    case 'json_match':
      return '```json\n' + JSON.stringify(c.expected) + '\n```';
    case 'contains':
      return `Answer: ${c.expected.map((e) => (typeof e === 'string' ? e : e[0])).join('; ')}.`;
    case 'regex':
      return CANDIDATES.find((a) => score(c, a).passed) ?? '';
    case 'manual':
      return 'A summary for a person to score.';
  }
}

/**
 * A reply function backed by the real tasks: answers correctly, except that for `wrongModels`
 * every fourth task (by order) gets a wrong answer. If `fetchPages` is set, a search prompt's
 * start URL is fetched first, as Hermes's web tools would.
 */
export function oracleReply(opts: { pagesUrl: string; wrongModels?: string[]; fetchPages?: boolean }) {
  const here = dirname(fileURLToPath(import.meta.url));
  const fixturesDir = join(here, '..', 'fixtures');
  const tasks = loadTasks(join(here, '..', 'tasks'), fixturesDir);
  const byPrompt = new Map(tasks.map((t, i) => [renderPrompt(t, fixturesDir, opts.pagesUrl), { t, i }]));
  return async (input: string, model: string): Promise<StubReply> => {
    const hit = byPrompt.get(input);
    if (!hit) return { output: 'I do not know this task.' };
    if (opts.fetchPages && hit.t.category === 'search') await fetch(`${opts.pagesUrl}/index.html`);
    const wrong = (opts.wrongModels ?? []).includes(model) && hit.i % 4 === 0;
    return { output: wrong ? 'not sure' : oracleAnswer(hit.t) };
  };
}

if (process.argv[1] === fileURLToPath(import.meta.url)) {
  const port = Number(process.argv[2] ?? 8642);
  const pagesUrl = process.env['EVAL_PAGES_URL'] ?? 'http://127.0.0.1:8099';
  const stub = await startStub(
    {
      apiKey: process.env['HERMES_API_KEY'] ?? 'stub-key',
      profile: process.env['HERMES_PROFILE'] ?? 'eval',
      reply: oracleReply({ pagesUrl, wrongModels: ['eval-local'], fetchPages: true }),
    },
    port,
  );
  console.log(`stub Hermes on ${stub.url}`);
}
