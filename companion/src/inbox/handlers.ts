import { PassThrough } from 'node:stream';
import type { FastifyReply, FastifyRequest } from 'fastify';
import { deviceOf } from '../auth/hook.ts';
import type { StreamRegistry } from '../devices/streams.ts';
import type { HermesGate } from '../hermes/gate.ts';
import type { Handlers } from '../http/contract.ts';
import { HttpProblem } from '../http/errors.ts';
import { SSE_HEADERS } from '../proxy/upstream.ts';
import type { Answer } from './resolver.ts';
import type { InboxService } from './service.ts';
import { itemJson } from './store.ts';

export const PING_INTERVAL_MS = 15_000;

export interface InboxHandlerDeps {
  inbox: InboxService;
  streams: StreamRegistry;
  gate: HermesGate;
  /** Tests: a shorter keep-alive. */
  pingMs?: number;
}

/** The body of POST /inbox/{id}/resolve as one Answer, or a 400 when it names none or several. */
export function answerOf(body: Record<string, unknown>): Answer {
  const keys = ['choice', 'answer', 'choiceId', 'dismiss'].filter((k) => body[k] !== undefined);
  if (keys.length !== 1) throw new HttpProblem(400, 'invalid_body', 'send exactly one of choice, answer, choiceId or dismiss');
  if (body.dismiss === true) return { dismiss: true };
  if (typeof body.choice === 'string') return { choice: body.choice as 'once' | 'session' | 'always' | 'deny' };
  if (typeof body.answer === 'string') return { answer: body.answer };
  if (typeof body.choiceId === 'string') return { choiceId: body.choiceId };
  throw new HttpProblem(400, 'invalid_body', 'the answer is not valid');
}

/** Inbox and event routes, keyed by operationId. */
export function makeInboxHandlers(deps: InboxHandlerDeps): Handlers {
  const { inbox } = deps;
  return {
    listInbox: async (req: FastifyRequest, reply: FastifyReply) => {
      void reply.header('cache-control', 'no-store');
      const { status = 'pending' } = req.query as { status?: string };
      return inbox.store.list(status).map(itemJson);
    },

    resolveInboxItem: async (req: FastifyRequest, reply: FastifyReply) => {
      deps.gate.assertReady();
      void reply.header('cache-control', 'no-store');
      const { id } = req.params as { id: string };
      const device = deviceOf(req);
      const item = await inbox.resolver.resolve(id, answerOf(req.body as Record<string, unknown>), {
        deviceId: device.id,
        canApprove: device.scopes.has('approve'),
      });
      return itemJson(item);
    },

    retryInboxItem: async (req: FastifyRequest, reply: FastifyReply) => {
      deps.gate.assertReady();
      void reply.header('cache-control', 'no-store');
      const { id } = req.params as { id: string };
      return inbox.retry(id, deviceOf(req).id, req.id);
    },

    streamEvents: async (req: FastifyRequest, reply: FastifyReply) => {
      const device = deviceOf(req);
      const lastEventId = typeof req.headers['last-event-id'] === 'string' ? req.headers['last-event-id'] : undefined;
      const out = new PassThrough();
      let closed = false;
      let unsubscribe: () => void = () => undefined;
      const ping = setInterval(() => { if (!out.destroyed) out.write(': ping\n\n'); }, deps.pingMs ?? PING_INTERVAL_MS);
      ping.unref();
      let done: () => void = () => undefined;
      const finish = (): void => {
        if (closed) return;
        closed = true;
        unsubscribe();
        clearInterval(ping);
        done();
        if (!out.destroyed) out.end();
      };
      // Revocation ends the stream after what was already written (the `device.revoked` frame) has flushed.
      done = deps.streams.open(device.id, finish);
      out.write(': connected\n\n');
      unsubscribe = inbox.bus.open(device.id, lastEventId, (sse) => {
        if (!out.destroyed) out.write(sse);
      });
      out.once('close', finish);
      req.raw.once('close', finish);
      for (const [k, v] of Object.entries(SSE_HEADERS)) void reply.header(k, v);
      return reply.send(out);
    },
  };
}
