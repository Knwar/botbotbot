import type { FastifyReply, FastifyRequest } from 'fastify';
import { deviceOf } from '../auth/hook.ts';
import type { Handlers } from '../http/contract.ts';
import { HttpProblem } from '../http/errors.ts';
import type { RateLimiter } from '../http/ratelimit.ts';
import type { ActionService } from './actions.ts';
import { PushError } from './provider.ts';
import { RegistrationError, type PushService, type RegistrationInput } from './service.ts';

export interface PushHandlerDeps {
  push: PushService;
  actions: ActionService;
  /** POST /actions/{token}: 30/min per client address (§4). */
  actionLimiter: RateLimiter;
}

/** Handlers for the push and action operations of the contract. */
export function makePushHandlers(deps: PushHandlerDeps): Handlers {
  return {
    putPushRegistration: async (req: FastifyRequest, reply: FastifyReply) => {
      try {
        deps.push.register(deviceOf(req).id, req.body as RegistrationInput);
      } catch (err) {
        if (err instanceof RegistrationError) {
          throw new HttpProblem(err.code === 'push_not_configured' ? 409 : 400, err.code, err.message);
        }
        throw err;
      }
      return reply.code(204).send();
    },

    sendTestPush: async (req: FastifyRequest, reply: FastifyReply) => {
      void reply.header('cache-control', 'no-store');
      const device = deviceOf(req);
      if (deps.push.registrationOf(device.id) === null) throw new HttpProblem(409, 'no_push_registration', 'register for push first');
      try {
        const msgId = await deps.push.sendTest(device.id);
        return await reply.code(202).send({ msgId });
      } catch (err) {
        if (err instanceof PushError) throw new HttpProblem(502, 'push_failed', `the push server did not take the message (${err.reason})`);
        throw err;
      }
    },

    ackPush: async (req: FastifyRequest, reply: FastifyReply) => {
      deps.push.ack(deviceOf(req).id, (req.body as { msgId: string }).msgId);
      return reply.code(204).send();
    },

    // The token is the credential (public route): rate limited per client address.
    redeemActionToken: async (req: FastifyRequest, reply: FastifyReply) => {
      void reply.header('cache-control', 'no-store');
      const limited = deps.actionLimiter.hit(req.ip);
      if (!limited.ok) throw new HttpProblem(429, 'rate_limited', 'too many action requests', { retryAfter: limited.retryAfter });
      const { token } = req.params as { token: string };
      return { outcome: await deps.actions.redeem(token) };
    },
  };
}
