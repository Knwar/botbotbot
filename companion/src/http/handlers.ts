import type { FastifyReply, FastifyRequest } from 'fastify';
import { deviceOf } from '../auth/hook.ts';
import { listBots } from '../bots.ts';
import type { Db } from '../db/db.ts';
import type { Device, DeviceStore } from '../devices/devices.ts';
import type { StreamRegistry } from '../devices/streams.ts';
import type { HermesGate } from '../hermes/gate.ts';
import type { ProfileStore } from '../hermes/profiles.ts';
import { chatTransport, type TestedHermes } from '../hermes/tested.ts';
import { makeInboxHandlers } from '../inbox/handlers.ts';
import type { InboxService } from '../inbox/service.ts';
import { messageJson, type MessageStore } from '../messages/store.ts';
import { API_MAJOR, COMPANION_VERSION } from '../version.ts';
import type { Handlers } from './contract.ts';
import { HttpProblem } from './errors.ts';
import type { RateLimiter } from './ratelimit.ts';

export interface HandlerDeps {
  db: Db;
  devices: DeviceStore;
  streams: StreamRegistry;
  /** POST /pair: 5/min per client address (§4). */
  pairLimiter: RateLimiter;
  gate: HermesGate;
  profiles: ProfileStore;
  tested: TestedHermes;
  minAppVersion: string;
  ntfyPublicUrl: string | null;
  /** Events, inbox and resolver (§6). */
  inbox: InboxService;
  /** The Hermes proxy's handlers (proxy/handlers.ts), merged into the service's. */
  proxy: Handlers;
  /** The push and action handlers (push/handlers.ts). */
  pushRoutes: Handlers;
  /** Messages bots sent on their own (messages/store.ts). */
  messages: MessageStore;
  /** The management routes (control/handlers.ts). */
  control: Handlers;
  /** What this Hermes has (probed; hermes/connection.ts); left out: nothing reported. */
  hermesFeatures?: () => { id: string; available: boolean; reason: string | null }[];
}

const iso = (ms: number | null): string | null => (ms === null ? null : new Date(ms).toISOString());

/** The contract's `Device` (camelCase, ISO 8601 times, no hashes). */
export function deviceJson(d: Device): Record<string, unknown> {
  return {
    id: d.id,
    name: d.name,
    platform: d.platform,
    scopes: d.scopes,
    createdAt: iso(d.createdAt),
    lastSeenAt: iso(d.lastSeenAt),
    rotatedAt: iso(d.rotatedAt),
    revokedAt: iso(d.revokedAt),
  };
}

const PAIR_PROBLEMS = {
  invalid: [401, 'pairing_code_invalid', 'the pairing code is not valid'],
  used: [409, 'pairing_code_used', 'the pairing code has already been used; make a new one'],
  expired: [410, 'pairing_code_expired', 'the pairing code has expired; make a new one'],
} as const;

/** Service handlers, keyed by the contract's operationId. */
export function makeHandlers(deps: HandlerDeps): Handlers {
  return {
    ...deps.proxy,
    ...makeInboxHandlers({ inbox: deps.inbox, streams: deps.streams, gate: deps.gate, tested: deps.tested }),
    ...deps.pushRoutes,
    ...deps.control,
    // Liveness only (contract: /healthz → {status: ok}): the process serves
    // HTTP and its database handle is open. Compose polls it; it never
    // depends on Hermes, so a Hermes outage does not restart the companion.
    getHealth: async (_req: FastifyRequest, reply: FastifyReply) => {
      void reply.header('cache-control', 'no-store');
      if (!deps.db.open) throw new HttpProblem(503, 'database_closed', 'the database is not open');
      return { status: 'ok' };
    },

    pair: async (req: FastifyRequest, reply: FastifyReply) => {
      void reply.header('cache-control', 'no-store');
      // Every attempt counts, so codes cannot be guessed faster than the limit.
      const limited = deps.pairLimiter.hit(req.ip);
      if (!limited.ok) throw new HttpProblem(429, 'rate_limited', 'too many pairing attempts', { retryAfter: limited.retryAfter });
      const body = req.body as { code: string; deviceName: string; platform: string };
      const result = deps.devices.pair(body, req.ip);
      if (!result.ok) {
        const [status, code, detail] = PAIR_PROBLEMS[result.reason];
        throw new HttpProblem(status, code, detail);
      }
      req.log.info({ deviceId: result.deviceId }, 'device paired');
      return reply.code(201).send({ deviceId: result.deviceId, token: result.token, scopes: result.scopes, companionVersion: COMPANION_VERSION });
    },

    listDevices: async (_req: FastifyRequest, reply: FastifyReply) => {
      void reply.header('cache-control', 'no-store');
      return deps.devices.list().map(deviceJson);
    },

    revokeDevice: async (req: FastifyRequest, reply: FastifyReply) => {
      const { id } = req.params as { id: string };
      const result = deps.devices.revoke(id, deviceOf(req).id);
      if (!result.found) throw new HttpProblem(404, 'device_not_found', 'no device with this ID');
      // The revoked device sees this before its streams close (§6 visibility rule).
      if (!result.alreadyRevoked) deps.inbox.bus.publish('device.revoked', '', null, { deviceId: id });
      const closed = deps.streams.closeDevice(id);
      if (!result.alreadyRevoked) req.log.info({ target: id, closedStreams: closed }, 'device revoked');
      return reply.code(204).send();
    },

    rotateToken: async (req: FastifyRequest, reply: FastifyReply) => {
      void reply.header('cache-control', 'no-store');
      return deps.devices.rotate(deviceOf(req));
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
          standing: hermes.standing ?? 'unknown',
        },
        features: {
          runs: true,
          approvals: true,
          clarify: true,
          chatTransport: chatTransport(tested),
          push: ['unifiedpush'],
          ntfyUrl: deps.ntfyPublicUrl,
          hermes: deps.hermesFeatures?.() ?? [],
        },
      };
    },

    listMessages: async (req: FastifyRequest, reply: FastifyReply) => {
      void reply.header('cache-control', 'no-store');
      const after = Number((req.query as { after?: unknown }).after ?? 0);
      return deps.messages.listAfter(Number.isSafeInteger(after) && after > 0 ? after : 0).map(messageJson);
    },

    listBots: async (req: FastifyRequest, reply: FastifyReply) => {
      void reply.header('cache-control', 'no-store');
      const includeHidden = (req.query as { includeHidden?: string }).includeHidden === 'true';
      return listBots(deps.profiles.profiles, deps.db, { includeHidden });
    },
  };
}
