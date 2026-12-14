import type { FastifyInstance, FastifyReply, FastifyRequest } from 'fastify';
import type { OpenApiDoc } from '../http/contract.ts';
import { HttpProblem } from '../http/errors.ts';
import { RateLimiter } from '../http/ratelimit.ts';
import { SCOPES, type AuthedDevice, type Clock, type DeviceStore, type Scope } from '../devices/devices.ts';

declare module 'fastify' {
  interface FastifyRequest {
    /** The authenticated device; set on every route that is not public. */
    device?: AuthedDevice;
  }
}

/** `x-scope` values: a device scope, or `any` for any paired device. */
export type RouteScope = Scope | 'any';
export type RoutePolicy = { public: true } | { public: false; scope: RouteScope };

const METHODS = new Set(['get', 'put', 'post', 'delete', 'options', 'head', 'patch', 'trace']);

/**
 * Each operation's access rule, from the contract: `security: []` makes it
 * public; anything else needs a bearer token and an `x-scope`. An operation
 * with neither is an error at boot, so a route cannot be open by omission.
 */
export function routePolicies(doc: OpenApiDoc): Map<string, RoutePolicy> {
  const out = new Map<string, RoutePolicy>();
  for (const [path, item] of Object.entries(doc.paths ?? {})) {
    for (const [method, raw] of Object.entries(item)) {
      if (!METHODS.has(method)) continue;
      const op = raw as { operationId?: string; security?: unknown[]; 'x-scope'?: unknown };
      const where = `${method.toUpperCase()} ${path}`;
      if (typeof op.operationId !== 'string') throw new Error(`contract: ${where} has no operationId`);
      const scope = op['x-scope'];
      if (Array.isArray(op.security) && op.security.length === 0) {
        if (scope !== undefined) throw new Error(`contract: ${where} is public (security: []) but has x-scope`);
        out.set(op.operationId, { public: true });
        continue;
      }
      if (scope !== 'any' && !(SCOPES as readonly unknown[]).includes(scope)) {
        throw new Error(`contract: ${where} needs x-scope (${[...SCOPES, 'any'].join(', ')}) or security: []`);
      }
      out.set(op.operationId, { public: false, scope: scope as RouteScope });
    }
  }
  return out;
}

const AUTH_PROBLEMS = {
  missing: ['unauthorized', 'a bearer token is required'],
  malformed: ['unauthorized', 'the bearer token is malformed'],
  unknown: ['unauthorized', 'the token is not valid'],
  revoked: ['device_revoked', 'this device has been revoked; pair it again'],
} as const;

export interface AuthOptions {
  contract: OpenApiDoc;
  devices: DeviceStore;
  /** Per device, on every authenticated route (§4: 300/min). */
  perDeviceLimit?: number;
  now?: Clock;
}

/**
 * Authenticates every non-public route and enforces its `x-scope` (§4), then
 * applies the per-device rate limit. Runs in onRequest, before the body is
 * read. Requests that match no route fall through to the 404 handler.
 */
export function registerAuth(app: FastifyInstance, opts: AuthOptions): void {
  const policies = routePolicies(opts.contract);
  const limiter = new RateLimiter(opts.perDeviceLimit ?? 300, 60_000, opts.now);

  app.addHook('onRequest', async (req: FastifyRequest, reply: FastifyReply) => {
    const operationId = (req.routeOptions.schema as { operationId?: string } | undefined)?.operationId;
    if (operationId === undefined) return; // not found
    const policy = policies.get(operationId);
    // A route registered from the contract always has a policy; anything else is closed.
    if (policy === undefined) throw new HttpProblem(401, 'unauthorized', 'a bearer token is required');
    if (policy.public) return;

    const result = opts.devices.authenticate(req.headers.authorization);
    if (!result.ok) {
      const [code, detail] = AUTH_PROBLEMS[result.reason];
      void reply.header('www-authenticate', code === 'unauthorized' ? 'Bearer' : 'Bearer error="invalid_token"');
      throw new HttpProblem(401, code, detail);
    }
    const { device } = result;
    req.device = device;
    req.log = req.log.child({ deviceId: device.id });
    if (policy.scope !== 'any' && !device.scopes.has(policy.scope)) {
      throw new HttpProblem(403, 'insufficient_scope', `this route needs the "${policy.scope}" scope`);
    }
    const limited = limiter.hit(device.id);
    if (!limited.ok) throw new HttpProblem(429, 'rate_limited', 'too many requests from this device', { retryAfter: limited.retryAfter });
  });
}

/** For handlers: the authenticated device (the hook guarantees it on non-public routes). */
export function deviceOf(req: FastifyRequest): AuthedDevice {
  if (req.device === undefined) throw new HttpProblem(401, 'unauthorized', 'a bearer token is required');
  return req.device;
}
