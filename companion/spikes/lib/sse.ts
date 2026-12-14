/**
 * A small SSE reader for the spikes: keeps the raw bytes (the .sse fixture)
 * and parses events as they arrive.
 *
 * Hermes uses two framings (hermes_agent 0.19.0 gateway/platforms/api_server.py,
 * to confirm in CI on the pinned tag):
 * - `GET /v1/runs/{id}/events`: `data: {"event": "<name>", ...}` lines, no `event:`;
 * - `POST /api/sessions/{id}/chat/stream`: `event: <name>` + `data: {...}`.
 * `name` is the `event:` field when present, else the JSON's `event` field.
 *
 * Only `node:` built-ins and fetch: the spike runner runs this file directly.
 */

export interface SseEvent {
  /** `event:` field, else data.event, else "message". */
  name: string;
  /** The `id:` field, if the server sent one. */
  id: string | null;
  /** Parsed JSON of `data:`, or null when it is not JSON. */
  data: Record<string, unknown> | null;
  rawData: string;
  /** Milliseconds since the stream opened. */
  at: number;
}

/** Parses complete SSE blocks out of a buffer; returns the events and the unparsed rest. */
export function parseSseChunk(buffer: string, startedAt: number, now = Date.now()): { events: SseEvent[]; rest: string } {
  const events: SseEvent[] = [];
  const normalised = buffer.replace(/\r\n?/g, '\n');
  const blocks = normalised.split('\n\n');
  const rest = blocks.pop() ?? '';
  for (const block of blocks) {
    let field: string | null = null;
    let id: string | null = null;
    const data: string[] = [];
    for (const line of block.split('\n')) {
      if (line === '' || line.startsWith(':')) continue;
      const colon = line.indexOf(':');
      const key = colon === -1 ? line : line.slice(0, colon);
      let value = colon === -1 ? '' : line.slice(colon + 1);
      if (value.startsWith(' ')) value = value.slice(1);
      if (key === 'event') field = value;
      else if (key === 'id') id = value;
      else if (key === 'data') data.push(value);
    }
    if (data.length === 0 && field === null) continue; // comment-only block (keepalive)
    const rawData = data.join('\n');
    let parsed: Record<string, unknown> | null = null;
    try {
      const v = JSON.parse(rawData) as unknown;
      if (typeof v === 'object' && v !== null && !Array.isArray(v)) parsed = v as Record<string, unknown>;
    } catch {
      parsed = null;
    }
    const inner = parsed && typeof parsed.event === 'string' ? parsed.event : null;
    events.push({ name: field ?? inner ?? 'message', id, data: parsed, rawData, at: now - startedAt });
  }
  return { events, rest };
}

export interface SseStream {
  status: number;
  headers: Headers;
  /** Every event so far (grows while the stream is open). */
  events: SseEvent[];
  /** The raw body so far: the fixture. */
  raw(): string;
  /** Resolves with the first event (past or future) that matches, or null after timeoutMs or at stream end. */
  waitFor(pred: (e: SseEvent) => boolean, timeoutMs: number): Promise<SseEvent | null>;
  /** Resolves when the stream ends (or timeoutMs passes; then false). */
  ended(timeoutMs: number): Promise<boolean>;
  /** Abort from the client side (a disconnect). */
  close(): void;
  /** The non-2xx body, when status is not 2xx. */
  errorBody: string | null;
}

export async function openSse(url: string, init: RequestInit = {}): Promise<SseStream> {
  const controller = new AbortController();
  const startedAt = Date.now();
  const res = await fetch(url, { ...init, signal: controller.signal });
  const events: SseEvent[] = [];
  let raw = '';
  let done = false;
  const waiters = new Set<() => void>();
  const wake = () => {
    for (const w of waiters) w();
  };

  let errorBody: string | null = null;
  if (!res.ok || !res.body) {
    errorBody = await res.text().catch(() => '');
    done = true;
  } else {
    const body = res.body;
    void (async () => {
      const decoder = new TextDecoder();
      let buffer = '';
      try {
        for await (const chunk of body as unknown as AsyncIterable<Uint8Array>) {
          const text = decoder.decode(chunk, { stream: true });
          raw += text;
          buffer += text;
          const parsed = parseSseChunk(buffer, startedAt);
          buffer = parsed.rest;
          if (parsed.events.length > 0) {
            events.push(...parsed.events);
            wake();
          }
        }
        const tail = parseSseChunk(`${buffer}\n\n`, startedAt);
        events.push(...tail.events);
      } catch {
        // aborted by close(), or the server dropped the connection
      } finally {
        done = true;
        wake();
      }
    })();
  }

  const waitUntil = <T>(check: () => T | undefined, timeoutMs: number, onTimeout: T): Promise<T> =>
    new Promise((resolve) => {
      const tryNow = () => {
        const v = check();
        if (v !== undefined) {
          cleanup();
          resolve(v);
        }
      };
      const timer = setTimeout(() => {
        cleanup();
        resolve(onTimeout);
      }, timeoutMs);
      const cleanup = () => {
        clearTimeout(timer);
        waiters.delete(tryNow);
      };
      waiters.add(tryNow);
      tryNow();
    });

  return {
    status: res.status,
    headers: res.headers,
    events,
    errorBody,
    raw: () => raw,
    waitFor: (pred, timeoutMs) =>
      waitUntil<SseEvent | null>(() => events.find(pred) ?? (done ? null : undefined), timeoutMs, null),
    ended: (timeoutMs) => waitUntil<boolean>(() => (done ? true : undefined), timeoutMs, false),
    close: () => {
      controller.abort();
    },
  };
}
