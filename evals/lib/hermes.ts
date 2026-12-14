// A minimal Hermes /v1/runs client for evals: start a run, poll it to the end.
//
// Shapes follow hermes-agent's gateway/platforms/api_server.py:
//   POST /v1/runs {input, model?, session_id?}  -> 202 {run_id, status: "started"}
//   GET  /v1/runs/{id} -> {run_id, status, output?, error?, usage?, created_at, updated_at}
//        status: queued | running | waiting_for_approval | stopping | completed | failed | cancelled
//   POST /v1/runs/{id}/approval {choice}  and  POST /v1/runs/{id}/stop
// `model` is an alias from the gateway's platforms.api_server.extra.model_routes, which is how a
// request picks its provider and model.

export interface HermesOptions {
  /** e.g. http://hermes:8642 */
  url: string;
  /** Named profile (served at /p/<profile>); empty for the default profile. */
  profile: string;
  apiKey: string;
  pollMs?: number;
  timeoutMs?: number;
  /** How many times to retry a 429 / 503 on run creation. */
  maxBusyRetries?: number;
  fetch?: typeof fetch;
  sleep?: (ms: number) => Promise<void>;
  now?: () => number;
}

export type AttemptStatus = 'completed' | 'failed' | 'cancelled' | 'timeout' | 'error';

export interface RunOutcome {
  status: AttemptStatus;
  runId: string | null;
  output: string;
  error: string | null;
  /** Client wall time from POST to seeing the terminal status. */
  latencyMs: number;
  /** Hermes's own updated_at - created_at for the run, when it reports them. */
  serverLatencyMs: number | null;
  /** Approval requests the harness denied (a read-only profile should raise none). */
  approvalsDenied: number;
  usage: Record<string, number> | null;
}

interface RunStatus {
  run_id?: string;
  status?: string;
  output?: unknown;
  error?: unknown;
  usage?: unknown;
  created_at?: unknown;
  updated_at?: unknown;
}

const TERMINAL = new Set(['completed', 'failed', 'cancelled']);

export class HermesClient {
  private readonly base: string;
  private readonly o: Required<Omit<HermesOptions, 'url' | 'profile' | 'apiKey'>> & { apiKey: string };

  constructor(opts: HermesOptions) {
    const url = opts.url.replace(/\/+$/, '');
    this.base = opts.profile ? `${url}/p/${encodeURIComponent(opts.profile)}` : url;
    this.o = {
      apiKey: opts.apiKey,
      pollMs: opts.pollMs ?? 500,
      timeoutMs: opts.timeoutMs ?? 180_000,
      maxBusyRetries: opts.maxBusyRetries ?? 10,
      fetch: opts.fetch ?? globalThis.fetch.bind(globalThis),
      sleep: opts.sleep ?? ((ms) => new Promise((r) => setTimeout(r, ms))),
      now: opts.now ?? (() => performance.now()),
    };
  }

  private async call(method: string, path: string, body?: unknown): Promise<{ status: number; json: unknown; headers: Headers }> {
    const init: RequestInit = {
      method,
      headers: {
        authorization: `Bearer ${this.o.apiKey}`,
        ...(body === undefined ? {} : { 'content-type': 'application/json' }),
      },
      signal: AbortSignal.timeout(30_000),
    };
    if (body !== undefined) init.body = JSON.stringify(body);
    const res = await this.o.fetch(`${this.base}${path}`, init);
    const text = await res.text();
    let json: unknown;
    try {
      json = text ? (JSON.parse(text) as unknown) : null;
    } catch {
      json = text;
    }
    return { status: res.status, json, headers: res.headers };
  }

  /** GET /health on the profile's base; throws with a readable message when Hermes is not usable. */
  async health(): Promise<void> {
    const r = await this.call('GET', '/health');
    if (r.status === 401) throw new Error('Hermes rejected the API key (401) — set HERMES_API_KEY to the eval profile key');
    if (r.status === 404) throw new Error('Hermes returned 404 for /health — does the eval profile exist?');
    if (r.status !== 200) throw new Error(`Hermes /health returned ${String(r.status)}`);
  }

  async run(input: string, model: string, sessionId?: string): Promise<RunOutcome> {
    const started = this.o.now();
    const elapsed = (): number => Math.round(this.o.now() - started);
    const fail = (status: AttemptStatus, error: string, runId: string | null = null): RunOutcome => ({
      status,
      runId,
      output: '',
      error,
      latencyMs: elapsed(),
      serverLatencyMs: null,
      approvalsDenied: 0,
      usage: null,
    });

    const body: Record<string, unknown> = { input, model };
    if (sessionId) body['session_id'] = sessionId;

    let runId: string | undefined;
    for (let attempt = 0; ; attempt++) {
      let r;
      try {
        r = await this.call('POST', '/v1/runs', body);
      } catch (e) {
        return fail('error', `POST /v1/runs: ${(e as Error).message}`);
      }
      if ((r.status === 429 || r.status === 503) && attempt < this.o.maxBusyRetries) {
        const ra = Number(r.headers.get('retry-after'));
        await this.o.sleep(Number.isFinite(ra) && ra > 0 ? ra * 1000 : 2000);
        continue;
      }
      const id = (r.json as RunStatus | null)?.run_id;
      if (r.status !== 202 && r.status !== 200) return fail('error', `POST /v1/runs returned ${String(r.status)}: ${errorText(r.json)}`);
      if (typeof id !== 'string') return fail('error', 'POST /v1/runs returned no run_id');
      runId = id;
      break;
    }

    let approvalsDenied = 0;
    let lastError: string | null = null;
    for (;;) {
      if (this.o.now() - started > this.o.timeoutMs) {
        try {
          await this.call('POST', `/v1/runs/${runId}/stop`, {});
        } catch {
          // best effort
        }
        return { ...fail('timeout', `no result within ${String(this.o.timeoutMs)} ms`, runId), approvalsDenied };
      }
      await this.o.sleep(this.o.pollMs);
      let r;
      try {
        r = await this.call('GET', `/v1/runs/${runId}`);
      } catch (e) {
        lastError = (e as Error).message;
        continue; // transient; the timeout above bounds it
      }
      if (r.status === 404) return { ...fail('error', 'run disappeared (404)', runId), approvalsDenied };
      if (r.status !== 200) {
        lastError = `GET run returned ${String(r.status)}`;
        continue;
      }
      const s = (r.json ?? {}) as RunStatus;
      if (s.status === 'waiting_for_approval') {
        // The eval profile is read-only; anything asking for approval is denied and counted.
        try {
          const a = await this.call('POST', `/v1/runs/${runId}/approval`, { choice: 'deny', all: true });
          if (a.status === 200) approvalsDenied++;
        } catch {
          // the next poll retries
        }
        continue;
      }
      if (typeof s.status === 'string' && TERMINAL.has(s.status)) {
        const created = typeof s.created_at === 'number' ? s.created_at : null;
        const updated = typeof s.updated_at === 'number' ? s.updated_at : null;
        return {
          status: s.status as AttemptStatus,
          runId,
          output: typeof s.output === 'string' ? s.output : '',
          error: s.status === 'completed' ? null : errorText(s.error) || lastError,
          latencyMs: elapsed(),
          serverLatencyMs: created !== null && updated !== null ? Math.round((updated - created) * 1000) : null,
          approvalsDenied,
          usage: isNumberRecord(s.usage) ? s.usage : null,
        };
      }
    }
  }
}

function errorText(v: unknown): string {
  if (typeof v === 'string') return v;
  if (v && typeof v === 'object') {
    const e = (v as { error?: unknown }).error;
    if (e && typeof e === 'object' && typeof (e as { message?: unknown }).message === 'string')
      return (e as { message: string }).message;
    return JSON.stringify(v);
  }
  return '';
}

function isNumberRecord(v: unknown): v is Record<string, number> {
  return typeof v === 'object' && v !== null && Object.values(v).every((x) => typeof x === 'number');
}
