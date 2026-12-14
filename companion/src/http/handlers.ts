import type { FastifyReply, FastifyRequest } from 'fastify';
import { listBots } from '../bots.ts';
import type { Db } from '../db/db.ts';
import type { HermesGate } from '../hermes/gate.ts';
import type { ProfileStore } from '../hermes/profiles.ts';
import { chatTransport, type TestedHermes } from '../hermes/tested.ts';
import { API_MAJOR, COMPANION_VERSION } from '../version.ts';
import type { Handlers } from './contract.ts';
import { HttpProblem } from './errors.ts';

export interface HandlerDeps {
  db: Db;
  gate: HermesGate;
  profiles: ProfileStore;
  tested: TestedHermes;
  minAppVersion: string;
  ntfyPublicUrl: string | null;
}

/** Service handlers, keyed by the contract's operationId. */
export function makeHandlers(deps: HandlerDeps): Handlers {
  return {
    // Liveness only (contract: /healthz → {status: ok}): the process serves
    // HTTP and its database handle is open. Compose polls it; it never
    // depends on Hermes, so a Hermes outage does not restart the companion.
    getHealth: async (_req: FastifyRequest, reply: FastifyReply) => {
      void reply.header('cache-control', 'no-store');
      if (!deps.db.open) throw new HttpProblem(503, 'database_closed', 'the database is not open');
      return { status: 'ok' };
    },

    // Spec §4 status: degraded while Hermes is unreachable, its version is
    // unchecked, or a profile key cannot be read (ADR-6: a UID change shows here).
    getHealthStatus: async (_req: FastifyRequest, reply: FastifyReply) => {
      void reply.header('cache-control', 'no-store');
      const hermes = deps.gate.status();
      const keysOk = deps.profiles.profiles.every((p) => p.key !== null);
      const ok = deps.db.open && hermes.reachable && hermes.checked && keysOk;
      return {
        status: ok ? 'ok' : 'degraded',
        companionVersion: COMPANION_VERSION,
        hermesReachable: hermes.reachable,
        hermesVersionChecked: hermes.checked,
      };
    },

    // Needs the version check: chatTransport and inRange come from it.
    getCapabilities: async (_req: FastifyRequest, reply: FastifyReply) => {
      deps.gate.assertReady();
      void reply.header('cache-control', 'no-store');
      const hermes = deps.gate.status();
      const { tested } = deps;
      return {
        apiVersion: API_MAJOR,
        companionVersion: COMPANION_VERSION,
        minAppVersion: deps.minAppVersion,
        hermes: {
          version: hermes.version ?? 'unknown',
          testedRange: { min: tested.min, max: tested.max, provisional: tested.provisional },
          inRange: hermes.inRange === true,
        },
        features: {
          runs: true,
          approvals: true,
          clarify: true,
          chatTransport: chatTransport(tested),
          push: ['unifiedpush'],
          ntfyUrl: deps.ntfyPublicUrl,
        },
      };
    },

    listBots: async (_req: FastifyRequest, reply: FastifyReply) => {
      void reply.header('cache-control', 'no-store');
      return listBots(deps.profiles.profiles, deps.db);
    },
  };
}
