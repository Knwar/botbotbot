import { randomUUID } from 'node:crypto';
import type { IncomingMessage } from 'node:http';
import Fastify, { LogController, type FastifyBaseLogger, type FastifyInstance } from 'fastify';
import { pino, type Logger, type LoggerOptions } from 'pino';
import openapiGlue from 'fastify-openapi-glue';
import type { Config } from './config.ts';
import type { Db } from './db/db.ts';
import { loadContract, strictResolver, type Handlers, type OpenApiDoc } from './http/contract.ts';
import { registerErrorHandling } from './http/errors.ts';
import { makeHandlers } from './http/handlers.ts';
import { registerContractValidation } from './http/validation.ts';
import { HermesGate } from './hermes/gate.ts';
import { DEFAULT_BOT_ID, ProfileStore } from './hermes/profiles.ts';
import { loadTested, type TestedHermes } from './hermes/tested.ts';
import { COMPANION_VERSION } from './version.ts';

export const CORRELATION_HEADER = 'x-correlation-id';
const CORRELATION_ID = /^[A-Za-z0-9._:-]{1,128}$/;

/** The client's X-Correlation-Id when it is well formed, else a fresh UUID (§4). */
export function correlationId(req: IncomingMessage): string {
  const given = req.headers[CORRELATION_HEADER];
  return typeof given === 'string' && CORRELATION_ID.test(given) ? given : randomUUID();
}

/** pino options: JSON lines, the correlation ID on every request line, no secrets. */
export function loggerOptions(config: Pick<Config, 'logLevel'>): LoggerOptions {
  return {
    level: config.logLevel,
    base: { service: 'companion', version: COMPANION_VERSION },
    timestamp: () => `,"time":"${new Date().toISOString()}"`,
    redact: {
      paths: [
        'req.headers.authorization',
        'req.headers.cookie',
        'res.headers["set-cookie"]',
        '*.token',
        '*.apiKey',
      ],
      censor: '[redacted]',
    },
  };
}

export interface AppDeps {
  config: Config;
  db: Db;
  /** The companion's pino logger; silent when left out (tests). */
  log?: Logger;
  /** Hermes facts and state; main.ts passes the started ones. Left out: read from config, gate not started. */
  hermes?: HermesDeps;
  /** Tests only: another contract and its handlers. */
  contract?: OpenApiDoc;
  handlers?: Handlers;
}

export interface HermesDeps {
  tested: TestedHermes;
  profiles: ProfileStore;
  gate: HermesGate;
}

/** The tested range, profile store and version gate (not started) for a config. */
export function makeHermesDeps(config: Config, opts: { log?: Logger; onOutOfRange?: (version: string) => void } = {}): HermesDeps {
  const tested = loadTested();
  const profiles = new ProfileStore(config.hermesDataDir, { log: opts.log });
  const gate = new HermesGate({
    hermesUrl: config.hermesUrl,
    tested,
    allowUntested: config.allowUntestedHermes,
    defaultKey: () => profiles.keyFor(DEFAULT_BOT_ID),
    onOutOfRange: opts.onOutOfRange ?? (() => undefined),
    log: opts.log,
  });
  return { tested, profiles, gate };
}

export async function buildApp(deps: AppDeps): Promise<FastifyInstance> {
  const { config, db } = deps;
  const hermes = deps.hermes ?? makeHermesDeps(config);
  // Typed as Fastify's logger interface so the instance keeps the default generics.
  const log: FastifyBaseLogger = deps.log ?? pino({ level: 'silent' });
  const app = Fastify({
    loggerInstance: log,
    genReqId: correlationId,
    requestIdHeader: false,
    logController: new LogController({
      requestIdLogLabel: 'correlationId',
      // The Compose healthcheck polls every 5 s; keep it out of the logs.
      disableRequestLogging: (req) => req.url === '/healthz',
    }),
    trustProxy: config.trustProxy.length > 0 ? config.trustProxy : false,
    bodyLimit: config.bodyLimit,
    return503OnClosing: true,
    forceCloseConnections: 'idle',
  });

  app.addHook('onRequest', async (req, reply) => {
    void reply.header(CORRELATION_HEADER, req.id);
  });

  registerContractValidation(app);
  registerErrorHandling(app);
  // Clients may send problem documents back (e.g. in logs); parse them as JSON.
  app.addContentTypeParser(
    'application/problem+json',
    { parseAs: 'string' },
    app.getDefaultJsonParser('error', 'error'),
  );

  const contract = deps.contract ?? loadContract();
  await app.register(openapiGlue, {
    // glue resolves $refs in place; give it a copy.
    specification: structuredClone(contract),
    operationResolver: strictResolver(contract, deps.handlers ?? makeHandlers({ db, ...hermes, minAppVersion: config.minAppVersion, ntfyPublicUrl: config.ntfyPublicUrl })),
  });

  return app;
}
