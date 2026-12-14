import { STATUS_CODES } from 'node:http';
import type { FastifyError, FastifyInstance, FastifyReply, FastifyRequest } from 'fastify';

/** RFC 9457 problem details, as `Problem` in openapi/companion.v1.yaml. */
export interface Problem {
  type: string;
  title: string;
  status: number;
  code: string;
  detail?: string;
  correlationId: string;
  retryAfter?: number;
}

export const PROBLEM_CONTENT_TYPE = 'application/problem+json; charset=utf-8';

/**
 * An error a handler throws on purpose. Its status, code and detail reach the
 * client as they are; anything else thrown becomes a 500 with no detail.
 */
export class HttpProblem extends Error {
  override name = 'HttpProblem';
  readonly status: number;
  readonly code: string;
  readonly detail: string | undefined;
  readonly retryAfter: number | undefined;

  constructor(status: number, code: string, detail?: string, opts: { retryAfter?: number; cause?: unknown } = {}) {
    super(detail ?? code, opts.cause === undefined ? undefined : { cause: opts.cause });
    if (!Number.isInteger(status) || status < 400 || status > 599) {
      throw new RangeError(`problem status must be 4xx or 5xx, got ${String(status)}`);
    }
    if (!/^[a-z][a-z0-9_]*$/.test(code)) throw new RangeError(`problem code must be snake_case: ${code}`);
    this.status = status;
    this.code = code;
    this.detail = detail;
    this.retryAfter = opts.retryAfter;
  }
}

export function problem(
  status: number,
  code: string,
  correlationId: string,
  detail?: string,
  retryAfter?: number,
): Problem {
  return {
    type: `urn:botbotbot:problem:${code}`,
    title: STATUS_CODES[status] ?? 'Error',
    status,
    code,
    ...(detail === undefined ? {} : { detail }),
    correlationId,
    ...(retryAfter === undefined ? {} : { retryAfter }),
  };
}

export function sendProblem(reply: FastifyReply, p: Problem): FastifyReply {
  if (p.retryAfter !== undefined) void reply.header('retry-after', String(p.retryAfter));
  // Bypass the route's response serializer: a problem is never validated
  // against the success schema of the route it came from.
  return reply
    .code(p.status)
    .type(PROBLEM_CONTENT_TYPE)
    .serializer((payload: unknown) => JSON.stringify(payload))
    .send(p);
}

/** Fastify's own error codes we map to stable problem codes. */
const FASTIFY_CODES: Record<string, string> = {
  FST_ERR_CTP_INVALID_MEDIA_TYPE: 'unsupported_media_type',
  FST_ERR_CTP_BODY_TOO_LARGE: 'payload_too_large',
  FST_ERR_CTP_EMPTY_JSON_BODY: 'invalid_body',
  FST_ERR_CTP_INVALID_CONTENT_LENGTH: 'invalid_body',
  FST_ERR_CTP_INVALID_JSON_BODY: 'invalid_body',
  FST_ERR_RATE_LIMITED: 'rate_limited',
};

function toProblem(err: FastifyError | HttpProblem | Error, correlationId: string): Problem {
  if (err instanceof HttpProblem) {
    return problem(err.status, err.code, correlationId, err.detail, err.retryAfter);
  }
  const fe = err as Partial<FastifyError>;
  if (fe.validation !== undefined || fe.code === 'FST_ERR_VALIDATION') {
    return problem(400, 'validation_failed', correlationId, err.message);
  }
  const status = fe.statusCode;
  if (status !== undefined && status >= 400 && status < 500) {
    const code = (fe.code !== undefined ? FASTIFY_CODES[fe.code] : undefined) ?? 'bad_request';
    // A 4xx from Fastify itself describes the client's request; safe to echo.
    return problem(status, code, correlationId, err.message);
  }
  return problem(500, 'internal_error', correlationId);
}

/** Every error and every unknown route answers with problem+json (§4). */
export function registerErrorHandling(app: FastifyInstance): void {
  app.setErrorHandler((err: FastifyError | HttpProblem, req: FastifyRequest, reply: FastifyReply) => {
    const p = toProblem(err, req.id);
    if (p.status >= 500) req.log.error({ err }, 'request failed');
    else req.log.info({ code: p.code, status: p.status }, 'request rejected');
    return sendProblem(reply, p);
  });

  app.setNotFoundHandler((req: FastifyRequest, reply: FastifyReply) =>
    sendProblem(reply, problem(404, 'not_found', req.id, `no route for ${req.method} ${req.url.split('?', 1)[0] ?? ''}`)),
  );
}
