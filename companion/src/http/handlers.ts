import type { FastifyReply, FastifyRequest } from 'fastify';
import type { Db } from '../db/db.ts';
import type { Handlers } from './contract.ts';
import { HttpProblem } from './errors.ts';

export interface HandlerDeps {
  db: Db;
}

/** Service handlers, keyed by the contract's operationId. */
export function makeHandlers(deps: HandlerDeps): Handlers {
  return {
    // Liveness only (contract: /healthz → {status: ok}): the process serves
    // HTTP and its database handle is open. Hermes reachability and version
    // belong to /capabilities and `doctor` (card C3).
    getHealth: async (_req: FastifyRequest, reply: FastifyReply) => {
      void reply.header('cache-control', 'no-store');
      if (!deps.db.open) throw new HttpProblem(503, 'database_closed', 'the database is not open');
      return { status: 'ok' };
    },
  };
}
