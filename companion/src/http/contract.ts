import { readFileSync } from 'node:fs';
import { fileURLToPath } from 'node:url';
import type { RouteHandlerMethod } from 'fastify';
import { parse } from 'yaml';

export const CONTRACT_PATH = fileURLToPath(new URL('../../openapi/companion.v1.yaml', import.meta.url));

export type OpenApiDoc = Record<string, unknown> & { paths?: Record<string, Record<string, unknown>> };

export function loadContract(path: string = CONTRACT_PATH): OpenApiDoc {
  return parse(readFileSync(path, 'utf8')) as OpenApiDoc;
}

const METHODS = new Set(['get', 'put', 'post', 'delete', 'options', 'head', 'patch', 'trace']);

/** Every operationId in the contract, in document order. */
export function operationIds(doc: OpenApiDoc): string[] {
  const ids: string[] = [];
  for (const item of Object.values(doc.paths ?? {})) {
    for (const [method, op] of Object.entries(item)) {
      if (!METHODS.has(method)) continue;
      const id = (op as { operationId?: unknown }).operationId;
      if (typeof id !== 'string') throw new Error(`contract: an operation under ${method.toUpperCase()} has no operationId`);
      ids.push(id);
    }
  }
  return ids;
}

export type Handlers = Record<string, RouteHandlerMethod>;

/**
 * An operationResolver for fastify-openapi-glue that is strict both ways: a
 * contract operation without a handler fails the boot (instead of glue's
 * "not implemented" 500 at request time), and so does a handler with no
 * operation in the contract (a route missing from the spec cannot exist).
 */
export function strictResolver(doc: OpenApiDoc, handlers: Handlers): (operationId: string) => RouteHandlerMethod {
  const ids = new Set(operationIds(doc));
  const missing = [...ids].filter((id) => !(id in handlers));
  const extra = Object.keys(handlers).filter((id) => !ids.has(id));
  if (missing.length > 0 || extra.length > 0) {
    throw new Error(
      `handlers do not match the contract: ${[
        missing.length > 0 ? `missing ${missing.join(', ')}` : '',
        extra.length > 0 ? `not in the contract ${extra.join(', ')}` : '',
      ]
        .filter(Boolean)
        .join('; ')}`,
    );
  }
  return (operationId) => {
    const handler = handlers[operationId];
    if (handler === undefined) throw new Error(`no handler for ${operationId}`);
    return handler;
  };
}
