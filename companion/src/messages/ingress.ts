import { PassThrough } from 'node:stream';
import Fastify, { type FastifyBaseLogger, type FastifyInstance, type FastifyReply, type FastifyRequest } from 'fastify';
import { sameHash, sha256 } from '../auth/secrets.ts';
import { PROFILE_NAME } from '../hermes/profiles.ts';
import { MAX_BODY_CHARS, type BotMessage, type MessageStore } from './store.ts';

/**
 * The delivery port: where Hermes hands over messages it sends on its own
 * (a scheduled job's result, a reminder). It speaks just enough of ntfy's
 * HTTP API for Hermes's bundled ntfy platform to use it as its server:
 *
 * - `POST /{topic}` (or PUT), plain-text body: one message. The topic is the
 *   bot ID. Answered like ntfy (`{id, time, event: "message", …}`).
 * - `GET /{topic}/json`: the platform's inbound subscription. It is held open
 *   with keep-alives and never carries a message, so nothing can reach
 *   Hermes through this port.
 *
 * It is a separate listener from the app's API: Compose exposes it on the
 * `backend` network only, it is never published, and every request must
 * carry the delivery token as a bearer token (HERMES_DELIVERY_TOKEN; Hermes
 * has it as NTFY_TOKEN).
 */

export const KEEPALIVE_MS = 45_000;
const BODY_LIMIT = 64 * 1024;

export interface IngressDeps {
  token: string;
  messages: MessageStore;
  /** Whether a bot (Hermes profile) of this ID exists. */
  isBot: (botId: string) => boolean;
  /** A message was stored: tell the app (event, push). Must not throw. */
  onMessage: (m: BotMessage) => void;
  log?: FastifyBaseLogger;
  /** Tests: a shorter keep-alive. */
  keepaliveMs?: number;
}

class Refusal extends Error {
  readonly status: number;
  constructor(status: number, message: string) {
    super(message);
    this.status = status;
  }
}

export async function buildIngress(deps: IngressDeps): Promise<FastifyInstance> {
  const app = Fastify({ ...(deps.log === undefined ? {} : { loggerInstance: deps.log }), bodyLimit: BODY_LIMIT, forceCloseConnections: true });
  const tokenHash = sha256(deps.token);
  const open = new Set<() => void>();

  // Hermes sends text/plain; take any body as text.
  app.removeAllContentTypeParsers();
  app.addContentTypeParser('*', { parseAs: 'string' }, (_req, body, done) => { done(null, body); });

  app.setErrorHandler((err: Error & { statusCode?: number }, _req, reply) => {
    const status = err instanceof Refusal ? err.status : (err.statusCode ?? 500);
    void reply.code(status).send({ code: status, http: status, error: status >= 500 ? 'internal error' : err.message });
  });

  const authorize = (req: FastifyRequest): string => {
    const auth = req.headers.authorization ?? '';
    const m = /^Bearer (\S+)$/.exec(auth);
    if (m === null || !sameHash(sha256(m[1] ?? ''), tokenHash)) throw new Refusal(401, 'unauthorized');
    const { topic } = req.params as { topic: string };
    if (!PROFILE_NAME.test(topic) || !deps.isBot(topic)) throw new Refusal(404, 'no bot with this ID');
    return topic;
  };

  const publish = async (req: FastifyRequest, reply: FastifyReply) => {
    const botId = authorize(req);
    const text = typeof req.body === 'string' ? req.body.trim() : '';
    if (text === '') throw new Refusal(400, 'empty message');
    const m = deps.messages.add(botId, text.slice(0, MAX_BODY_CHARS));
    req.log.info({ botId, messageId: m.id, chars: text.length }, 'message delivered by Hermes');
    deps.onMessage(m);
    return reply.send({ id: String(m.id), time: Math.floor(m.createdAt / 1000), event: 'message', topic: botId });
  };
  app.post('/:topic', publish);
  app.put('/:topic', publish);

  app.get('/:topic/json', async (req, reply) => {
    const topic = authorize(req);
    const out = new PassThrough();
    const line = (event: string): void => {
      out.write(`${JSON.stringify({ id: `${event}-${String(Date.now())}`, time: Math.floor(Date.now() / 1000), event, topic })}\n`);
    };
    const timer = setInterval(() => { line('keepalive'); }, deps.keepaliveMs ?? KEEPALIVE_MS);
    timer.unref();
    const close = (): void => {
      clearInterval(timer);
      open.delete(close);
      if (!out.destroyed) out.end();
    };
    open.add(close);
    req.raw.once('close', close);
    line('open');
    void reply.header('content-type', 'application/x-ndjson; charset=utf-8').header('cache-control', 'no-cache');
    return reply.send(out);
  });

  app.addHook('preClose', (done) => {
    for (const close of [...open]) close();
    done();
  });
  return app;
}
