import type { Logger } from 'pino';
import { HttpProblem } from '../http/errors.ts';
import type { DashboardClient } from './dashboard.ts';

/**
 * One JSON-RPC 2.0 connection to the dashboard's `/api/ws` (the wire the
 * Hermes desktop app uses). Rooms (`groups.*`) and bot metadata
 * (`profiles.configure`) exist only here. Connected on first use, kept open
 * while someone listens for `groups.changed`, reconnected with backoff.
 */
export interface RpcError {
  code: number;
  message: string;
  data?: { reason?: string; detail?: string; field?: string };
}

type Pending = { resolve: (v: unknown) => void; reject: (e: unknown) => void; timer: NodeJS.Timeout };

export class DashboardSocket {
  private ws: WebSocket | null = null;
  private opening: Promise<WebSocket> | null = null;
  private nextId = 1;
  private readonly pending = new Map<number, Pending>();
  private readonly listeners = new Set<(event: string, payload: Record<string, unknown>) => void>();
  private ping: NodeJS.Timeout | null = null;
  private retry: NodeJS.Timeout | null = null;
  private backoffMs = 1000;
  private closed = false;
  private readonly dashboard: DashboardClient;
  private readonly opts: { log?: Pick<Logger, 'info' | 'warn'> | undefined; timeoutMs?: number; WebSocketImpl?: typeof WebSocket };

  constructor(dashboard: DashboardClient, opts: { log?: Pick<Logger, 'info' | 'warn'> | undefined; timeoutMs?: number; WebSocketImpl?: typeof WebSocket } = {}) {
    this.dashboard = dashboard;
    this.opts = opts;
  }

  /** Calls `fn` with each server event (`groups.changed`, ...). Keeps the socket open while any listener is set. */
  onEvent(fn: (event: string, payload: Record<string, unknown>) => void): () => void {
    this.listeners.add(fn);
    if (this.dashboard.configured) void this.connect().catch(() => { this.scheduleRetry(); });
    return () => { this.listeners.delete(fn); };
  }

  /** Opens the socket again with the current credential (after a sign-in or sign-out). */
  reconnect(): void {
    if (this.closed) return;
    const old = this.ws;
    this.ws = null;
    if (this.ping !== null) clearInterval(this.ping);
    this.ping = null;
    old?.close();
    this.failAll(new HttpProblem(502, 'hermes_unavailable', 'the sign-in to Hermes changed', { retryAfter: 1 }));
    if (this.listeners.size > 0 && this.dashboard.configured) void this.connect().catch(() => { this.scheduleRetry(); });
  }

  async call<T = unknown>(method: string, params: Record<string, unknown> = {}): Promise<T> {
    const ws = await this.connect().catch((err: unknown) => {
      throw err instanceof HttpProblem ? err : new HttpProblem(502, 'hermes_unavailable', 'Hermes cannot be reached', { cause: err, retryAfter: 10 });
    });
    const id = this.nextId++;
    return new Promise<T>((resolve, reject) => {
      const timer = setTimeout(() => {
        this.pending.delete(id);
        reject(new HttpProblem(502, 'hermes_unavailable', 'Hermes did not answer in time', { retryAfter: 10 }));
      }, this.opts.timeoutMs ?? 30_000);
      this.pending.set(id, { resolve: resolve as (v: unknown) => void, reject, timer });
      ws.send(JSON.stringify({ jsonrpc: '2.0', id, method, params }));
    });
  }

  close(): void {
    this.closed = true;
    if (this.retry !== null) clearTimeout(this.retry);
    if (this.ping !== null) clearInterval(this.ping);
    this.ws?.close();
    this.ws = null;
    this.failAll(new HttpProblem(503, 'shutting_down', 'the companion is stopping'));
  }

  private connect(): Promise<WebSocket> {
    if (this.closed) return Promise.reject(new HttpProblem(503, 'shutting_down', 'the companion is stopping'));
    if (this.ws !== null && this.ws.readyState === 1) return Promise.resolve(this.ws);
    if (this.opening !== null) return this.opening;
    const url = this.dashboard.wsUrl('/api/ws');
    const Impl = this.opts.WebSocketImpl ?? WebSocket;
    this.opening = new Promise<WebSocket>((resolve, reject) => {
      const ws = new Impl(url);
      let settled = false;
      const giveUp = setTimeout(() => {
        if (!settled) { settled = true; ws.close(); reject(new Error('websocket open timed out')); }
      }, 10_000);
      ws.addEventListener('open', () => {
        clearTimeout(giveUp);
        settled = true;
        this.ws = ws;
        this.backoffMs = 1000;
        this.ping = setInterval(() => { void this.call('gateway.ping').catch(() => undefined); }, 25_000);
        this.ping.unref();
        resolve(ws);
      });
      ws.addEventListener('message', (ev: MessageEvent) => { this.onMessage(String(ev.data)); });
      ws.addEventListener('error', () => {
        if (!settled) { settled = true; clearTimeout(giveUp); reject(new Error('websocket error')); }
      });
      ws.addEventListener('close', () => {
        clearTimeout(giveUp);
        if (!settled) { settled = true; reject(new Error('websocket closed')); }
        if (this.ws === ws) {
          this.ws = null;
          if (this.ping !== null) clearInterval(this.ping);
          this.ping = null;
          this.failAll(new HttpProblem(502, 'hermes_unavailable', 'the connection to Hermes closed', { retryAfter: 5 }));
          if (this.listeners.size > 0) this.scheduleRetry();
        }
      });
    }).finally(() => { this.opening = null; });
    return this.opening;
  }

  private scheduleRetry(): void {
    if (this.closed || this.retry !== null) return;
    this.retry = setTimeout(() => {
      this.retry = null;
      void this.connect().catch(() => { this.scheduleRetry(); });
    }, this.backoffMs);
    this.retry.unref();
    this.backoffMs = Math.min(this.backoffMs * 2, 60_000);
  }

  private failAll(err: unknown): void {
    for (const [id, p] of this.pending) {
      clearTimeout(p.timer);
      p.reject(err);
      this.pending.delete(id);
    }
  }

  private onMessage(text: string): void {
    for (const line of text.split('\n')) {
      if (line.trim() === '') continue;
      let msg: { id?: unknown; result?: unknown; error?: RpcError; method?: unknown; params?: { type?: unknown; payload?: unknown } };
      try {
        msg = JSON.parse(line) as typeof msg;
      } catch {
        continue;
      }
      if (typeof msg.id === 'number' && this.pending.has(msg.id)) {
        const p = this.pending.get(msg.id);
        this.pending.delete(msg.id);
        if (p === undefined) continue;
        clearTimeout(p.timer);
        if (msg.error !== undefined) p.reject(rpcProblem(msg.error));
        else p.resolve(msg.result);
      } else if (msg.method === 'event' && typeof msg.params?.type === 'string') {
        const payload = (typeof msg.params.payload === 'object' && msg.params.payload !== null ? msg.params.payload : {}) as Record<string, unknown>;
        for (const fn of this.listeners) {
          try {
            fn(msg.params.type, payload);
          } catch (err) {
            this.opts.log?.warn({ err: err instanceof Error ? err.message : String(err) }, 'socket listener failed');
          }
        }
      }
    }
  }
}

export function rpcProblem(e: RpcError): HttpProblem {
  const reason = e.data?.reason ?? e.message;
  const detail = [reason, e.data?.field, e.data?.detail].filter((x) => typeof x === 'string' && x !== '').join(': ').slice(0, 300);
  if (e.code >= 5000) return new HttpProblem(503, 'hermes_busy', detail || 'Hermes could not do that now', { retryAfter: 5 });
  if (reason === 'not_found' || reason === 'room_not_found') return new HttpProblem(404, 'hermes_not_found', detail);
  return new HttpProblem(400, 'hermes_rejected', detail || 'Hermes refused the request');
}
