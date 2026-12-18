import { Ajv2020, type Options, type ValidateFunction } from 'ajv/dist/2020.js';
import addFormatsModule from 'ajv-formats';
import type { FastifyInstance } from 'fastify';

// ajv-formats is CommonJS (`module.exports = formatsPlugin`): at runtime the
// default import is the plugin function, but NodeNext types it as the module.
const addFormats = addFormatsModule as unknown as (ajv: Ajv2020) => Ajv2020;

/**
 * Request and response validation from the contract (ADR-1).
 *
 * OpenAPI 3.1 schemas are JSON Schema 2020-12, so both sides use Ajv2020
 * rather than Fastify's draft-07 default. Requests: query, params and headers
 * are coerced from strings; bodies are not. Responses are validated before
 * they are serialized: a handler that answers outside the contract fails with
 * a 500 instead of sending it.
 */

/** OpenAPI keywords and our `x-` extensions that may appear inside schemas. */
const OPENAPI_KEYWORDS = ['example', 'discriminator', 'xml', 'externalDocs'];

function makeAjv(opts: Options): Ajv2020 {
  const ajv = new Ajv2020({
    strict: true,
    strictRequired: false,
    allErrors: false,
    allowUnionTypes: true,
    ...opts,
  });
  addFormats(ajv);
  ajv.addVocabulary(OPENAPI_KEYWORDS);
  return ajv;
}

/**
 * Ajv strict mode rejects unknown keywords; register every `x-*` vendor
 * extension we meet as an annotation (never a constraint).
 */
function allowExtensions(ajv: Ajv2020, schema: unknown, seen = new Set<string>()): void {
  if (schema === null || typeof schema !== 'object') return;
  for (const [key, value] of Object.entries(schema)) {
    if (key.startsWith('x-') && !seen.has(key)) {
      seen.add(key);
      if (ajv.getKeyword(key) === false) ajv.addKeyword(key);
    }
    allowExtensions(ajv, value, seen);
  }
}

function compile(ajv: Ajv2020, schema: unknown): ValidateFunction {
  allowExtensions(ajv, schema);
  return ajv.compile(schema as object);
}

export class ResponseValidationError extends Error {
  override name = 'ResponseValidationError';
}

export function registerContractValidation(app: FastifyInstance): void {
  const coercing = makeAjv({ coerceTypes: 'array', useDefaults: true, removeAdditional: false });
  const strictBody = makeAjv({ coerceTypes: false, useDefaults: true, removeAdditional: false });
  const responses = makeAjv({ coerceTypes: false, useDefaults: false, removeAdditional: false });

  app.setValidatorCompiler(({ schema, httpPart }) => {
    // A raw body (`format: binary`, e.g. an uploaded image) arrives as a Buffer; its handler checks the bytes.
    if (httpPart === 'body' && isBinary(schema)) {
      return (data: unknown) => (Buffer.isBuffer(data) ? { value: data } : { error: new Error('body must be the raw bytes') });
    }
    const validate = compile(httpPart === 'body' ? strictBody : coercing, schema);
    return (data: unknown) => (validate(data) ? { value: data } : { error: new Error(ajvMessage(validate, httpPart)) });
  });

  app.setSerializerCompiler(({ schema, method, url, httpStatus }) => {
    const validate = compile(responses, schema);
    return (data: unknown) => {
      if (!validate(data)) {
        throw new ResponseValidationError(
          `response for ${method} ${url} (${String(httpStatus)}) breaks the contract: ${ajvMessage(validate, 'response')}`,
        );
      }
      return JSON.stringify(data);
    };
  });
}

function isBinary(schema: unknown): boolean {
  const s = schema as { type?: unknown; format?: unknown } | null;
  return s !== null && typeof s === 'object' && s.type === 'string' && s.format === 'binary';
}

function ajvMessage(validate: ValidateFunction, part: string | undefined): string {
  const err = validate.errors?.[0];
  if (err === undefined) return `${part ?? 'value'} is invalid`;
  const where = err.instancePath === '' ? (part ?? 'value') : `${part ?? 'value'}${err.instancePath.replaceAll('/', '.')}`;
  return `${where} ${err.message ?? 'is invalid'}`;
}
