/**
 * Scripted OpenAI-compatible fake model (spec §Testing, ADR-7).
 *
 * Hermes is pointed at it by deploy/compose.test.yaml. Replies are deterministic:
 *
 * - A user message containing `#scenario:<name>` selects `scenarios/<name>.json`.
 *   The step played is the number of assistant messages sent since that user
 *   message, so the server is stateless: Hermes's own transcript says where the
 *   script is. Past the last step, the last step is repeated.
 * - Without a tag the reply echoes the last user message (`fake-model: <text>`).
 * - A request without `tools` (title generation, compression and other
 *   auxiliary calls) never gets tool calls: it gets the step's text, or a fixed
 *   line when the step has none.
 *
 * Every chat request is recorded and readable on `GET /_fake/requests`, so a
 * test can prove that Hermes really used this model, and (from the recorded
 * tool result) whether a guarded command ran or was blocked.
 *
 * Only `node:` imports: the container runs this file directly with Node's type
 * stripping, no build and no node_modules.
 */
import { readFile } from 'node:fs/promises';
import { createServer, type IncomingMessage, type Server, type ServerResponse } from 'node:http';
import { join } from 'node:path';

export const FAKE_MODEL_ID = 'fake-model';

export interface ScriptedToolCall {
  name: string;
  arguments: Record<string, unknown>;
}

export interface ScenarioStep {
  content?: string;
  tool_calls?: ScriptedToolCall[];
  /** Wait this long before answering (E2's slow run, timeouts). */
  delay_ms?: number;
}

export interface Scenario {
  description?: string;
  steps: ScenarioStep[];
}

interface ChatMessage {
  role: string;
  content?: unknown;
}

interface ChatRequest {
  model?: string;
  messages?: ChatMessage[];
  stream?: boolean;
  tools?: unknown[];
}

export interface RecordedRequest {
  at: string;
  model: string | null;
  scenario: string | null;
  step: number;
  stream: boolean;
  tools: number;
  /** The last user message, cut to 200 characters (spikes tag theirs with a nonce). */
  user: string;
  /**
   * The newest tool result in the transcript, cut to 2,000 characters, or null.
   * S1 reads it to tell whether a guarded command ran or was blocked.
   */
  lastToolResult: string | null;
}

/** The newest `role: tool` message's text (pure; exported for tests). */
export function lastToolResultOf(messages: ChatMessage[]): string | null {
  for (let i = messages.length - 1; i >= 0; i--) {
    const m = messages[i];
    if (m?.role === 'user') return null;
    if (m?.role === 'tool') return textOf(m.content).slice(0, 2000);
  }
  return null;
}

export interface FakeModelOptions {
  scenariosDir: string;
  /** Upper bound on delay_ms, so a test can shorten slow scripts. */
  maxDelayMs?: number;
}

const SCENARIO_TAG = /#scenario:([a-z0-9][a-z0-9-]*)/i;
const AUX_REPLY = 'fake-model';

export function textOf(content: unknown): string {
  if (typeof content === 'string') return content;
  if (Array.isArray(content)) {
    return content
      .map((part: unknown) =>
        typeof part === 'object' && part !== null && 'text' in part && typeof part.text === 'string'
          ? part.text
          : '',
      )
      .join('');
  }
  return '';
}

/** Which scenario and step a transcript is at (pure; exported for tests). */
export function locate(messages: ChatMessage[]): { scenario: string | null; step: number; lastUser: string } {
  let lastUser = '';
  for (let i = messages.length - 1; i >= 0; i--) {
    const m = messages[i];
    if (m?.role === 'user') {
      lastUser = textOf(m.content);
      break;
    }
  }
  for (let i = messages.length - 1; i >= 0; i--) {
    const m = messages[i];
    if (m?.role !== 'user') continue;
    const match = SCENARIO_TAG.exec(textOf(m.content));
    if (match?.[1] !== undefined) {
      const step = messages.slice(i + 1).filter((x) => x.role === 'assistant').length;
      return { scenario: match[1].toLowerCase(), step, lastUser };
    }
  }
  return { scenario: null, step: 0, lastUser };
}

export function createFakeModel(options: FakeModelOptions): { server: Server; requests: RecordedRequest[] } {
  const requests: RecordedRequest[] = [];
  const cache = new Map<string, Scenario>();

  async function loadScenario(name: string): Promise<Scenario | null> {
    const cached = cache.get(name);
    if (cached) return cached;
    try {
      const raw = await readFile(join(options.scenariosDir, `${name}.json`), 'utf8');
      const parsed = JSON.parse(raw) as Scenario;
      if (!Array.isArray(parsed.steps) || parsed.steps.length === 0) return null;
      cache.set(name, parsed);
      return parsed;
    } catch {
      return null;
    }
  }

  async function chat(body: ChatRequest, res: ServerResponse): Promise<void> {
    const messages = Array.isArray(body.messages) ? body.messages : [];
    const hasTools = Array.isArray(body.tools) && body.tools.length > 0;
    const { scenario: name, step, lastUser } = locate(messages);
    requests.push({
      at: new Date().toISOString(),
      model: typeof body.model === 'string' ? body.model : null,
      scenario: name,
      step,
      stream: body.stream === true,
      tools: hasTools ? (body.tools?.length ?? 0) : 0,
      user: lastUser.slice(0, 200),
      lastToolResult: lastToolResultOf(messages),
    });

    let reply: ScenarioStep;
    if (name === null) {
      reply = { content: `fake-model: ${lastUser}` };
    } else {
      const scenario = await loadScenario(name);
      if (!scenario) {
        sendJson(res, 400, { error: { message: `unknown scenario: ${name}`, type: 'invalid_request_error' } });
        return;
      }
      reply = scenario.steps[Math.min(step, scenario.steps.length - 1)] ?? { content: AUX_REPLY };
    }
    if (!hasTools) reply = { content: reply.content ?? AUX_REPLY };

    const delay = Math.min(reply.delay_ms ?? 0, options.maxDelayMs ?? Number.POSITIVE_INFINITY);
    if (delay > 0) await new Promise((r) => setTimeout(r, delay));

    const id = `chatcmpl-fake-${String(requests.length)}`;
    const created = Math.floor(Date.now() / 1000);
    const toolCalls = (reply.tool_calls ?? []).map((tc, i) => ({
      id: `call_${String(step)}_${String(i)}`,
      type: 'function' as const,
      function: { name: tc.name, arguments: JSON.stringify(tc.arguments) },
    }));
    const finish = toolCalls.length > 0 ? 'tool_calls' : 'stop';
    const usage = { prompt_tokens: 1, completion_tokens: 1, total_tokens: 2 };

    if (body.stream === true) {
      res.writeHead(200, {
        'content-type': 'text/event-stream',
        'cache-control': 'no-cache',
        connection: 'keep-alive',
      });
      const chunk = (delta: Record<string, unknown>, finishReason: string | null, extra: Record<string, unknown> = {}) =>
        `data: ${JSON.stringify({
          id,
          object: 'chat.completion.chunk',
          created,
          model: FAKE_MODEL_ID,
          choices: [{ index: 0, delta, finish_reason: finishReason }],
          ...extra,
        })}\n\n`;
      res.write(chunk({ role: 'assistant', content: '' }, null));
      if (reply.content) res.write(chunk({ content: reply.content }, null));
      toolCalls.forEach((tc, index) => {
        res.write(chunk({ tool_calls: [{ index, ...tc }] }, null));
      });
      res.write(chunk({}, finish, { usage }));
      res.end('data: [DONE]\n\n');
      return;
    }

    sendJson(res, 200, {
      id,
      object: 'chat.completion',
      created,
      model: FAKE_MODEL_ID,
      choices: [
        {
          index: 0,
          message: {
            role: 'assistant',
            content: reply.content ?? null,
            ...(toolCalls.length > 0 ? { tool_calls: toolCalls } : {}),
          },
          finish_reason: finish,
        },
      ],
      usage,
    });
  }

  const server = createServer((req, res) => {
    handle(req, res).catch((err: unknown) => {
      if (!res.headersSent) sendJson(res, 500, { error: { message: String(err), type: 'server_error' } });
      else res.destroy();
    });
  });

  async function handle(req: IncomingMessage, res: ServerResponse): Promise<void> {
    const path = (req.url ?? '/').split('?', 1)[0];
    if (req.method === 'GET' && (path === '/health' || path === '/v1/health')) {
      sendJson(res, 200, { status: 'ok' });
    } else if (req.method === 'GET' && path === '/v1/models') {
      sendJson(res, 200, {
        object: 'list',
        data: [{ id: FAKE_MODEL_ID, object: 'model', created: 0, owned_by: 'botbotbot-tests' }],
      });
    } else if (req.method === 'POST' && path === '/v1/chat/completions') {
      const body = await readJson(req);
      if (body === null) {
        sendJson(res, 400, { error: { message: 'invalid JSON body', type: 'invalid_request_error' } });
        return;
      }
      await chat(body as ChatRequest, res);
    } else if (req.method === 'GET' && path === '/_fake/requests') {
      sendJson(res, 200, { count: requests.length, requests });
    } else if (req.method === 'DELETE' && path === '/_fake/requests') {
      requests.length = 0;
      res.writeHead(204).end();
    } else {
      sendJson(res, 404, { error: { message: `no route ${req.method ?? ''} ${path ?? ''}`, type: 'not_found' } });
    }
  }

  return { server, requests };
}

async function readJson(req: IncomingMessage): Promise<unknown> {
  const chunks: Buffer[] = [];
  for await (const c of req) chunks.push(c as Buffer);
  try {
    return JSON.parse(Buffer.concat(chunks).toString('utf8')) as unknown;
  } catch {
    return null;
  }
}

function sendJson(res: ServerResponse, status: number, value: unknown): void {
  const body = JSON.stringify(value);
  res.writeHead(status, { 'content-type': 'application/json', 'content-length': Buffer.byteLength(body) });
  res.end(body);
}
