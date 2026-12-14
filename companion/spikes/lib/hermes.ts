/**
 * What every spike needs: a Hermes client with the API server key, the fake
 * model's request log, the test config's timeouts, and a findings recorder
 * that writes results.json, results.md and .sse fixtures.
 *
 * Environment (set by compose.test.yaml's spike-runner, or by a unit test):
 *   HERMES_URL        http://hermes:8642
 *   HERMES_ENV_FILE   /hermes/.env (API_SERVER_KEY=...)  or HERMES_API_KEY directly
 *   HERMES_CONFIG     /hermes/config.yaml (timeouts, max_concurrent_runs)
 *   FAKE_MODEL_URL    http://fake-model:8080
 *   SPIKE_OUT         /out (results go to $SPIKE_OUT/<spike id>/)
 *   HERMES_IMAGE_REF  the image under test (for the record)
 *
 * Only `node:` built-ins: the spike runner runs these files directly.
 */
import { mkdirSync, readFileSync, writeFileSync } from 'node:fs';
import { join } from 'node:path';
import { openSse, type SseStream } from './sse.ts';

export interface HermesResponse {
  status: number;
  headers: Headers;
  text: string;
  json: unknown;
}

export interface SpikeEnv {
  hermesUrl: string;
  apiKey: string;
  fakeModelUrl: string;
  configText: string;
  outDir: string;
  imageRef: string;
}

export function readEnv(env: NodeJS.ProcessEnv = process.env): SpikeEnv {
  const hermesUrl = (env.HERMES_URL ?? 'http://hermes:8642').replace(/\/$/, '');
  let apiKey = env.HERMES_API_KEY ?? '';
  if (!apiKey) {
    const file = env.HERMES_ENV_FILE ?? '/hermes/.env';
    const m = /^API_SERVER_KEY=(.*)$/m.exec(readFileSync(file, 'utf8'));
    apiKey = m?.[1]?.trim() ?? '';
    if (!apiKey) throw new Error(`no API_SERVER_KEY in ${file}`);
  }
  let configText: string;
  try {
    configText = readFileSync(env.HERMES_CONFIG ?? '/hermes/config.yaml', 'utf8');
  } catch {
    configText = '';
  }
  return {
    hermesUrl,
    apiKey,
    fakeModelUrl: (env.FAKE_MODEL_URL ?? 'http://fake-model:8080').replace(/\/$/, ''),
    configText,
    outDir: env.SPIKE_OUT ?? '/out',
    imageRef: env.HERMES_IMAGE_REF ?? 'unknown',
  };
}

/**
 * A scalar at `block.key` (or `block.sub.key`) in a plain YAML file: enough for
 * the few numbers the spikes need, without a YAML dependency. Indentation
 * decides nesting; comments are ignored.
 */
export function yamlNumber(text: string, path: string[]): number | null {
  const stack: { indent: number; key: string }[] = [];
  for (const rawLine of text.split('\n')) {
    const line = rawLine.replace(/\s+#.*$/, '');
    if (!line.trim() || line.trim().startsWith('#') || line.trim().startsWith('-')) continue;
    const m = /^(\s*)([A-Za-z0-9_.-]+):\s*(.*)$/.exec(line);
    if (!m) continue;
    const indent = m[1]?.length ?? 0;
    const key = m[2] ?? '';
    const value = (m[3] ?? '').trim();
    while (stack.length > 0 && (stack.at(-1)?.indent ?? 0) >= indent) stack.pop();
    const here = [...stack.map((s) => s.key), key];
    if (value === '') stack.push({ indent, key });
    else if (here.length === path.length && here.every((k, i) => k === path[i])) {
      const n = Number(value.replace(/^["']|["']$/g, ''));
      return Number.isFinite(n) ? n : null;
    }
  }
  return null;
}

export class Hermes {
  readonly base: string;
  readonly key: string;

  constructor(base: string, key: string) {
    this.base = base;
    this.key = key;
  }

  headers(extra: Record<string, string> = {}): Record<string, string> {
    return { authorization: `Bearer ${this.key}`, 'content-type': 'application/json', ...extra };
  }

  async call(method: string, path: string, body?: unknown, extra: Record<string, string> = {}): Promise<HermesResponse> {
    const res = await fetch(`${this.base}/${path.replace(/^\//, '')}`, {
      method,
      headers: this.headers(extra),
      ...(body === undefined ? {} : { body: JSON.stringify(body) }),
    });
    const text = await res.text();
    let json: unknown;
    try {
      json = JSON.parse(text) as unknown;
    } catch {
      json = null;
    }
    return { status: res.status, headers: res.headers, text, json };
  }

  sse(method: string, path: string, body?: unknown, extra: Record<string, string> = {}): Promise<SseStream> {
    return openSse(`${this.base}/${path.replace(/^\//, '')}`, {
      method,
      headers: this.headers({ accept: 'text/event-stream', ...extra }),
      ...(body === undefined ? {} : { body: JSON.stringify(body) }),
    });
  }
}

export interface FakeRequest {
  scenario: string | null;
  step: number;
  user: string;
  lastToolResult: string | null;
  tools: number;
}

/** The fake model's recorded requests whose user message carries `nonce` (requests with tools only). */
export async function fakeRequests(fakeModelUrl: string, nonce: string): Promise<FakeRequest[]> {
  const res = await fetch(`${fakeModelUrl}/_fake/requests`);
  const body = (await res.json()) as { requests: FakeRequest[] };
  return body.requests.filter((r) => r.user.includes(nonce) && r.tools > 0);
}

export type Answer = 'yes' | 'no' | 'unknown';

export interface Finding {
  id: string;
  question: string;
  answer: Answer;
  /** One line a reader can check: what was sent and what came back. */
  evidence: string;
  /** Extra structured facts (event names, fields, routes). */
  facts?: Record<string, unknown>;
}

export class Recorder {
  readonly spike: string;
  readonly dir: string;
  readonly findings: Finding[] = [];
  readonly facts: Record<string, unknown> = {};
  readonly eventNames = new Map<string, Set<string>>();
  private readonly quiet: boolean;

  constructor(spike: string, outDir: string, quiet = false) {
    this.spike = spike;
    this.dir = join(outDir, spike);
    this.quiet = quiet;
    mkdirSync(join(this.dir, 'fixtures'), { recursive: true });
  }

  answer(f: Finding): void {
    this.findings.push(f);
    if (!this.quiet) console.log(`[${this.spike}] ${f.id} ${f.answer.toUpperCase()}: ${f.question}\n    ${f.evidence}`);
  }

  log(line: string): void {
    if (!this.quiet) console.log(`[${this.spike}] ${line}`);
  }

  /** Saves a stream's raw bytes as fixtures/<name>.sse and notes its event names under `transport`. */
  fixture(name: string, transport: string, stream: SseStream): void {
    writeFileSync(join(this.dir, 'fixtures', `${name}.sse`), stream.raw());
    const set = this.eventNames.get(transport) ?? new Set<string>();
    for (const e of stream.events) set.add(e.name);
    this.eventNames.set(transport, set);
  }

  write(extra: Record<string, unknown> = {}): void {
    const eventNames = Object.fromEntries([...this.eventNames].map(([k, v]) => [k, [...v].sort()]));
    const doc = { spike: this.spike, at: new Date().toISOString(), ...extra, facts: this.facts, eventNames, findings: this.findings };
    writeFileSync(join(this.dir, 'results.json'), `${JSON.stringify(doc, null, 2)}\n`);
    const md = [
      `## ${this.spike.toUpperCase()} results`,
      '',
      ...Object.entries(extra).map(([k, v]) => `- ${k}: \`${typeof v === 'string' ? v : JSON.stringify(v)}\``),
      '',
      '| # | Question | Answer | Evidence |',
      '| --- | --- | --- | --- |',
      ...this.findings.map(
        (f) => `| ${f.id} | ${f.question} | **${f.answer}** | ${f.evidence.replace(/\|/g, '\\|').replace(/\n/g, ' ')} |`,
      ),
      '',
      '### Event names seen',
      '',
      ...Object.entries(eventNames).map(([k, v]) => `- ${k}: ${v.map((n) => `\`${n}\``).join(', ')}`),
      '',
    ].join('\n');
    writeFileSync(join(this.dir, 'results.md'), md);
  }
}

export const sleep = (ms: number): Promise<void> => new Promise((r) => setTimeout(r, ms));

export function nonce(prefix: string): string {
  return `${prefix}-${Date.now().toString(36)}${Math.random().toString(36).slice(2, 6)}`;
}

/** A short JSON excerpt for evidence lines. */
export function brief(value: unknown, max = 240): string {
  const s = typeof value === 'string' ? value : JSON.stringify(value);
  return s.length > max ? `${s.slice(0, max)}…` : s;
}

/** Every key path in `value` whose last key matches `re`, with its value (for "which field carries X"). */
export function findKeys(value: unknown, re: RegExp, path = ''): { path: string; value: unknown }[] {
  const out: { path: string; value: unknown }[] = [];
  if (typeof value !== 'object' || value === null) return out;
  for (const [k, v] of Object.entries(value as Record<string, unknown>)) {
    const p = path ? `${path}.${k}` : k;
    if (re.test(k)) out.push({ path: p, value: v });
    out.push(...findKeys(v, re, p));
  }
  return out;
}

/** True for the names Hermes uses for terminal run events (run.completed/failed/cancelled, or done). */
export const isTerminal = (name: string): boolean => /^run\.(completed|failed|cancelled)$/.test(name) || name === 'done';
