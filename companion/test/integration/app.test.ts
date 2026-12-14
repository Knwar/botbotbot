import { Writable } from 'node:stream';
import { Ajv2020 } from 'ajv/dist/2020.js';
import type { FastifyInstance } from 'fastify';
import { pino } from 'pino';
import { afterAll, beforeAll, describe, expect, it } from 'vitest';
import { buildApp } from '../../src/app.ts';
import { loadConfig } from '../../src/config.ts';
import { openDb, type Db } from '../../src/db/db.ts';
import { loadContract, operationIds, type OpenApiDoc } from '../../src/http/contract.ts';

const contract = loadContract();
const schemas = (contract.components as { schemas: Record<string, object> }).schemas;
const ajv = new Ajv2020({ strict: false });
const isProblem = ajv.compile(schemas.Problem ?? {});
const isHealth = ajv.compile(schemas.Health ?? {});

function expectProblem(res: { statusCode: number; headers: Record<string, unknown>; json: () => unknown }, status: number, code: string): void {
  expect(res.statusCode).toBe(status);
  expect(res.headers['content-type']).toBe('application/problem+json; charset=utf-8');
  const body = res.json() as { code: string; status: number; correlationId: string };
  expect(isProblem(body), JSON.stringify(isProblem.errors)).toBe(true);
  expect(body.code).toBe(code);
  expect(body.status).toBe(status);
  expect(body.correlationId).toBe(res.headers['x-correlation-id']);
}

describe('companion app on the real contract', () => {
  let db: Db;
  let app: FastifyInstance;
  const lines: Record<string, unknown>[] = [];

  beforeAll(async () => {
    db = openDb(':memory:');
    const sink = new Writable({
      write(chunk: Buffer, _enc, cb) {
        for (const l of chunk.toString().split('\n')) if (l) lines.push(JSON.parse(l) as Record<string, unknown>);
        cb();
      },
    });
    app = await buildApp({ config: loadConfig({}), db, log: pino({ level: 'info' }, sink) });
    await app.ready();
  });
  afterAll(async () => {
    await app.close();
    db.close();
  });

  it('registers a route for every operation in companion.v1.yaml', () => {
    const paths = contract.paths ?? {};
    let count = 0;
    for (const [path, item] of Object.entries(paths)) {
      for (const method of Object.keys(item)) {
        if (!['get', 'put', 'post', 'delete', 'patch'].includes(method)) continue;
        const url = path.replace(/\{(\w+)\}/g, ':$1');
        expect(app.hasRoute({ method: method.toUpperCase(), url }), `${method} ${path}`).toBe(true);
        count++;
      }
    }
    expect(count).toBe(operationIds(contract).length);
    expect(count).toBeGreaterThan(0);
  });

  it('GET /healthz answers the contract Health', async () => {
    const res = await app.inject({ method: 'GET', url: '/healthz' });
    expect(res.statusCode).toBe(200);
    expect(res.headers['content-type']).toBe('application/json; charset=utf-8');
    expect(res.headers['cache-control']).toBe('no-store');
    expect(isHealth(res.json())).toBe(true);
    expect(res.json()).toEqual({ status: 'ok' });
  });

  it('echoes a well-formed X-Correlation-Id and logs it', async () => {
    const res = await app.inject({ method: 'GET', url: '/nowhere', headers: { 'x-correlation-id': 'abc-123' } });
    expect(res.headers['x-correlation-id']).toBe('abc-123');
    expect(lines.filter((l) => l.correlationId === 'abc-123').length).toBeGreaterThanOrEqual(2);
  });

  it('generates a correlation ID when it is missing or malformed', async () => {
    for (const headers of [{}, { 'x-correlation-id': 'bad id\twith spaces' }, { 'x-correlation-id': 'x'.repeat(200) }]) {
      const res = await app.inject({ method: 'GET', url: '/healthz', headers });
      expect(res.headers['x-correlation-id']).toMatch(/^[0-9a-f-]{36}$/);
    }
  });

  it('keeps /healthz out of the request log', async () => {
    await app.inject({ method: 'GET', url: '/healthz', headers: { 'x-correlation-id': 'hc-1' } });
    expect(lines.some((l) => l.correlationId === 'hc-1')).toBe(false);
  });

  it('answers unknown routes and methods with problem+json 404', async () => {
    expectProblem(await app.inject({ method: 'GET', url: '/v1/nothing' }), 404, 'not_found');
    expectProblem(await app.inject({ method: 'POST', url: '/healthz' }), 404, 'not_found');
  });

  it('redacts the Authorization header in logs', async () => {
    await app.inject({ method: 'GET', url: '/x', headers: { authorization: 'Bearer bbb_secret', 'x-correlation-id': 'redact-1' } });
    const text = JSON.stringify(lines.filter((l) => l.correlationId === 'redact-1'));
    expect(text).not.toContain('bbb_secret');
  });
});

/** A contract with a body, a query and a broken handler, to exercise validation. */
const testContract: OpenApiDoc = {
  openapi: '3.1.0',
  info: { title: 't', version: '1.0.0' },
  paths: {
    '/echo': {
      post: {
        operationId: 'echo',
        security: [],
        parameters: [{ name: 'n', in: 'query', required: true, schema: { type: 'integer', minimum: 1 } }],
        requestBody: {
          required: true,
          content: { 'application/json': { schema: { type: 'object', required: ['msg'], additionalProperties: false, properties: { msg: { type: 'string', maxLength: 5 } } } } },
        },
        responses: { '200': { description: 'ok', content: { 'application/json': { schema: { $ref: '#/components/schemas/Echo' } } } } },
      },
    },
    '/broken': {
      get: {
        operationId: 'broken',
        security: [],
        responses: { '200': { description: 'ok', content: { 'application/json': { schema: { $ref: '#/components/schemas/Echo' } } } } },
      },
    },
    '/crash': {
      get: { operationId: 'crash', security: [], responses: { '204': { description: 'never' } } },
    },
  },
  components: {
    schemas: {
      Echo: { type: 'object', required: ['msg', 'n'], properties: { msg: { type: 'string' }, n: { type: 'integer' } } },
    },
  },
};

describe('contract validation', () => {
  let db: Db;
  let app: FastifyInstance;

  beforeAll(async () => {
    db = openDb(':memory:');
    app = await buildApp({
      config: loadConfig({}),
      db,
      contract: testContract,
      handlers: {
        echo: (req) => Promise.resolve({ msg: (req.body as { msg: string }).msg, n: (req.query as { n: number }).n }),
        broken: () => Promise.resolve({ msg: 42 }),
        crash: () => Promise.reject(new Error('secret internal detail')),
      },
    });
    await app.ready();
  });
  afterAll(async () => {
    await app.close();
    db.close();
  });

  it('accepts a request that matches and coerces the query', async () => {
    const res = await app.inject({ method: 'POST', url: '/echo?n=3', payload: { msg: 'hi' } });
    expect(res.statusCode).toBe(200);
    expect(res.json()).toEqual({ msg: 'hi', n: 3 });
  });

  it.each([
    ['/echo?n=0', { msg: 'hi' }],
    ['/echo?n=x', { msg: 'hi' }],
    ['/echo', { msg: 'hi' }],
    ['/echo?n=1', { msg: 'too long' }],
    ['/echo?n=1', { msg: 'hi', extra: true }],
    ['/echo?n=1', { msg: 5 }],
  ])('rejects %s %o with 400 validation_failed', async (url, payload) => {
    expectProblem(await app.inject({ method: 'POST', url, payload }), 400, 'validation_failed');
  });

  it('rejects malformed JSON and the wrong media type as problems', async () => {
    expectProblem(await app.inject({ method: 'POST', url: '/echo?n=1', headers: { 'content-type': 'application/json' }, payload: '{nope' }), 400, 'invalid_body');
    expectProblem(await app.inject({ method: 'POST', url: '/echo?n=1', headers: { 'content-type': 'text/csv' }, payload: 'a,b' }), 415, 'unsupported_media_type');
  });

  it('refuses to send a response that breaks the contract', async () => {
    const res = await app.inject({ method: 'GET', url: '/broken' });
    expectProblem(res, 500, 'internal_error');
    // The bad handler's value must not leak. Leave out the correlation ID:
    // it is a random UUID and sometimes contains "42" itself.
    const body = res.json<Record<string, unknown>>();
    delete body.correlationId;
    expect(JSON.stringify(body)).not.toContain('42');
  });

  it('hides internal error details', async () => {
    const res = await app.inject({ method: 'GET', url: '/crash' });
    expectProblem(res, 500, 'internal_error');
    expect(res.body).not.toContain('secret');
  });

  it('fails the boot when handlers and the contract disagree', async () => {
    await expect(buildApp({ config: loadConfig({}), db, contract: testContract, handlers: { echo: () => Promise.resolve({}) } })).rejects.toThrow(/missing broken, crash/);
    await expect(
      buildApp({ config: loadConfig({}), db, handlers: { getHealth: () => Promise.resolve({}), getSecret: () => Promise.resolve({}) } }),
    ).rejects.toThrow(/not in the contract getSecret/);
  });
});
