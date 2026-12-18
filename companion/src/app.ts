import { randomUUID } from 'node:crypto';
import type { IncomingMessage } from 'node:http';
import { join } from 'node:path';
import Fastify, { LogController, type FastifyBaseLogger, type FastifyInstance } from 'fastify';
import { pino, type Logger, type LoggerOptions } from 'pino';
import openapiGlue from 'fastify-openapi-glue';
import { AppearanceStore, IMAGE_MAX_BYTES } from './appearance/store.ts';
import type { Config } from './config.ts';
import type { Db } from './db/db.ts';
import { registerAuth } from './auth/hook.ts';
import { DeviceStore, type Clock } from './devices/devices.ts';
import { StreamRegistry } from './devices/streams.ts';
import { TrustedProxies } from './http/proxies.ts';
import { RateLimiter } from './http/ratelimit.ts';
import { loadContract, strictResolver, type Handlers, type OpenApiDoc } from './http/contract.ts';
import { registerErrorHandling } from './http/errors.ts';
import { makeHandlers, type HandlerDeps } from './http/handlers.ts';
import { registerContractValidation } from './http/validation.ts';
import { HermesGate } from './hermes/gate.ts';
import { DEFAULT_BOT_ID, ProfileStore } from './hermes/profiles.ts';
import { loadTested, type TestedHermes } from './hermes/tested.ts';
import { Consents } from './hermes/consents.ts';
import { HermesConnection, makeConnectionHandlers } from './hermes/connection.ts';
import { RemoteProfiles } from './hermes/remote-profiles.ts';
import { SECRET_KEY_FILE, SecretBox } from './hermes/secretbox.ts';
import { HermesSignIn } from './hermes/signin.ts';
import { makeProxyHandlers } from './proxy/handlers.ts';
import { HermesClient } from './proxy/upstream.ts';
import { InboxService } from './inbox/service.ts';
import { RunHub } from './runs/hub.ts';
import { ActionService, inboxActionResolver, type ActionResolver } from './push/actions.ts';
import { makePushHandlers } from './push/handlers.ts';
import { UnifiedPushProvider, type PushProvider } from './push/provider.ts';
import { PushService } from './push/service.ts';
import { ActionTokenStore } from './push/tokens.ts';
import { MessageStore, type BotMessage } from './messages/store.ts';
import { COMPANION_VERSION } from './version.ts';
import { RunCollector } from './control/collector.ts';
import { DashboardClient } from './control/dashboard.ts';
import type { ControlDeps } from './control/deps.ts';
import { makeControlHandlers } from './control/handlers.ts';
import { PairingWatcher } from './control/pairing.ts';
import { watchRooms } from './control/rooms.ts';
import { DashboardSocket } from './control/socket.ts';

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

/** The services every handler shares; built once per app. */
export interface AppCore extends HandlerDeps {
  now: Clock;
  /** Registrations and sending; the normaliser (C6) calls `push.notify(event)`. */
  push: PushService;
  actionTokens: ActionTokenStore;
  /** A message Hermes sent on its own was stored: the event and the push. The delivery port calls it. */
  onBotMessage: (m: BotMessage) => void;
  /** What the management routes share (Hermes's dashboard, its socket). */
  controlDeps: ControlDeps;
  collector: RunCollector;
  /** Pairing requests from messaging platforms (Needs you, pushes). */
  pairing: PairingWatcher;
}

declare module 'fastify' {
  interface FastifyInstance {
    /** Devices and their open streams, for routes added by later cards (RunHub, /events). */
    core: AppCore;
  }
}

export interface AppDeps {
  config: Config;
  db: Db;
  /** The companion's pino logger; silent when left out (tests). */
  log?: Logger;
  /** Tests only: a fixed clock. */
  now?: Clock;
  /** Tests only: resolves proxy names in TRUST_PROXY. */
  resolveProxy?: (name: string) => Promise<string[]>;
  /** Hermes facts and state; main.ts passes the started ones. Left out: read from config, gate not started. */
  hermes?: HermesDeps;
  /** The RunHub (main.ts builds it and owns it). Left out: one is made here and closed with the app. */
  runs?: RunHub;
  /** Events, inbox and resolver. main.ts builds it first (its `onEvent` feeds the RunHub) and starts its timers. Left out: one is made here. */
  inbox?: InboxService;
  /** Tests only: another resolver for the action buttons (default: the inbox resolver, ADR 3). */
  actionResolver?: ActionResolver;
  /** Tests only: another push provider (default: UnifiedPush through ntfy). */
  pushProvider?: PushProvider;
  /** Tests only: how long a chat turn waits for its first event before sending headers. */
  chatHeadWaitMs?: number;
  /** Tests only: fetch for the dashboard and gateway management calls. */
  controlFetch?: typeof fetch;
  /** Tests only: a WebSocket class for the dashboard socket. */
  WebSocketImpl?: typeof WebSocket;
  /** The run collector's and pairing watcher's poll interval (default 30 s / 20 s); 0 = start neither (tests drive `tick()`). */
  collectorIntervalMs?: number;
  /** Tests only: another contract and its handlers (or a function of the core). */
  contract?: OpenApiDoc;
  handlers?: Handlers | ((core: AppCore) => Handlers);
}

export interface HermesDeps {
  tested: TestedHermes;
  profiles: ProfileStore;
  gate: HermesGate;
  /** Remote mode (an existing Hermes): its sign-in, its dashboard client and the profiles read over its API. */
  remote?: RemoteHermes;
}

export interface RemoteHermes {
  signIn: HermesSignIn;
  dashboard: DashboardClient;
  profiles: RemoteProfiles;
}

export interface HermesDepsOptions {
  log?: Logger;
  /** Remote mode keeps its sign-in in the database. */
  db?: Db;
  /** Tests only: fetch for Hermes's web listener. */
  fetch?: typeof fetch;
  /** Tests only: how often remote profiles are re-read (default 60 s). */
  remoteIntervalMs?: number;
}

/** The tested range, profile store and version gate (not started) for a config. */
export function makeHermesDeps(config: Config, opts: HermesDepsOptions = {}): HermesDeps {
  const tested = loadTested();
  let remote: RemoteHermes | undefined;
  let profiles: ProfileStore;
  if (config.hermesRemote !== null) {
    if (opts.db === undefined) throw new Error('remote mode needs the database for its sign-in');
    let source: RemoteProfiles | null = null;
    const signIn = new HermesSignIn({
      remote: config.hermesRemote,
      db: opts.db,
      box: SecretBox.fromFile(join(config.dataDir, SECRET_KEY_FILE)),
      ...(opts.fetch === undefined ? {} : { fetch: opts.fetch }),
      log: opts.log,
      onChange: () => { source?.refresh('sign-in changed'); },
    });
    const dashboard = new DashboardClient({ url: config.hermesRemote.webUrl, token: signIn, ...(opts.fetch === undefined ? {} : { fetch: opts.fetch }) });
    source = new RemoteProfiles({ dashboard, apiKey: config.hermesRemote.apiKey, log: opts.log, ...(opts.remoteIntervalMs === undefined ? {} : { intervalMs: opts.remoteIntervalMs }) });
    remote = { signIn, dashboard, profiles: source };
    profiles = source.store;
  } else {
    profiles = new ProfileStore(config.hermesDataDir, { log: opts.log });
  }
  const gate = new HermesGate({
    hermesUrl: config.hermesUrl,
    tested,
    allowUntested: config.allowUntestedHermes,
    defaultKey: () => profiles.keyFor(DEFAULT_BOT_ID),
    log: opts.log,
  });
  return { tested, profiles, gate, ...(remote === undefined ? {} : { remote }) };
}

/**
 * Body limits above BODY_LIMIT, by route: a chat turn with images (Hermes
 * takes up to 10 MB), a file for the bot (16 MiB, base64) and a recording
 * (10 MB, base64).
 */
export const LARGE_BODY_ROUTES: Readonly<Record<string, number>> = {
  '/bots/:id/hermes/api/sessions/:sid/chat/stream': 10_000_000,
  '/bots/:id/hermes/v1/runs': 10_000_000,
  '/bots/:id/files': 23 * 1024 * 1024,
  '/bots/:id/voice/transcribe': 14 * 1024 * 1024,
};

export async function buildApp(deps: AppDeps): Promise<FastifyInstance> {
  const { config, db } = deps;
  const now = deps.now ?? Date.now;
  const hermes = deps.hermes ?? makeHermesDeps(config);
  // Typed as Fastify's logger interface so the instance keeps the default generics.
  const log: FastifyBaseLogger = deps.log ?? pino({ level: 'silent' });
  // Only the TLS front's X-Forwarded-For is believed (§4).
  const proxies = new TrustedProxies(config.trustProxy, deps.resolveProxy);
  await proxies.start();
  const app = Fastify({
    loggerInstance: log,
    genReqId: correlationId,
    requestIdHeader: false,
    logController: new LogController({
      requestIdLogLabel: 'correlationId',
      // The Compose healthcheck polls every 5 s; keep it out of the logs.
      disableRequestLogging: (req) => req.url === '/healthz',
    }),
    trustProxy: proxies.empty ? false : proxies.trust,
    bodyLimit: config.bodyLimit,
    return503OnClosing: true,
    forceCloseConnections: 'idle',
  });

  const inbox =
    deps.inbox ??
    new InboxService({ db, hermesUrl: config.hermesUrl, profiles: hermes.profiles, tested: hermes.tested, now, ...(deps.log === undefined ? {} : { log: deps.log }) });
  const runs =
    deps.runs ??
    new RunHub({ db, hermesUrl: config.hermesUrl, profiles: hermes.profiles, ready: () => hermes.gate.ready, onEvent: inbox.onEvent, ...(deps.log === undefined ? {} : { log: deps.log }), now });
  inbox.attach(runs);
  const hermesClient = new HermesClient({ hermesUrl: config.hermesUrl, profiles: hermes.profiles });
  const devices = new DeviceStore(db, now);
  const streams = new StreamRegistry();
  const actionTokens = new ActionTokenStore(db, now);
  const push = new PushService({
    db,
    tokens: actionTokens,
    provider: deps.pushProvider ?? new UnifiedPushProvider({ ntfyUrl: config.ntfyUrl, password: config.ntfyCompanionPassword }),
    ntfyPublicUrl: config.ntfyPublicUrl,
    now,
    log,
  });
  // Each new item goes through the push policy (§6); a failed push never fails the event.
  inbox.normaliser.setOnItemCreated((item) => {
    const kind = item.kind === 'approval' ? 'approval.requested' : item.kind === 'clarify' ? 'clarify.requested' : 'run.failed';
    push
      .notify({ kind, inboxItemId: item.id, botId: item.botId, runId: item.runId, answerable: item.answerRoute !== null, expiresAt: item.expiresAt })
      .catch((err: unknown) => { log.warn({ err: err instanceof Error ? err.message : String(err), inboxItemId: item.id }, 'push policy failed'); });
  });
  const messages = new MessageStore(db, now);
  const onBotMessage = (m: BotMessage): void => {
    inbox.bus.publish('message.created', m.botId, null, { messageId: m.id });
    push.notifyMessage(m.botId, m.id).catch((err: unknown) => {
      log.warn({ err: err instanceof Error ? err.message : String(err), messageId: m.id }, 'message push failed');
    });
  };
  const pruneMessages = (): void => {
    try {
      messages.prune();
    } catch (err) {
      log.warn({ err: err instanceof Error ? err.message : String(err) }, 'message prune failed');
    }
  };
  pruneMessages();
  const pruneTimer = setInterval(pruneMessages, 6 * 60 * 60 * 1000);
  pruneTimer.unref();
  const dashboard =
    hermes.remote?.dashboard ??
    new DashboardClient({ url: config.hermesDashboardUrl, token: config.hermesDashboardToken, ...(deps.controlFetch === undefined ? {} : { fetch: deps.controlFetch }) });
  const consents = new Consents(db, config.hermesMode, now);
  const connection = new HermesConnection({
    config,
    gate: hermes.gate,
    profiles: hermes.profiles,
    dashboard,
    consents,
    signIn: hermes.remote?.signIn,
    remote: hermes.remote?.profiles,
    now,
  });
  const socket = new DashboardSocket(dashboard, { log, ...(deps.WebSocketImpl === undefined ? {} : { WebSocketImpl: deps.WebSocketImpl }) });
  const controlDeps: ControlDeps = {
    db,
    dashboard,
    socket,
    profiles: hermes.profiles,
    hermesUrl: config.hermesUrl,
    hermesDataDir: config.hermesDataDir,
    hermesEnv: config.hermesEnv,
    machineName: config.machineName,
    publicUrl: config.publicUrl,
    hermesContainerHome: config.hermesContainerHome,
    webhookPublicUrl: config.webhookPublicUrl,
    mode: config.hermesMode,
    remote: hermes.remote?.profiles,
    consents,
    messages,
    appearance: new AppearanceStore(db, join(config.dataDir, 'appearance'), now),
    onBotMessage,
    push,
    bus: inbox.bus,
    now,
    log,
    ...(deps.controlFetch === undefined ? {} : { fetch: deps.controlFetch }),
  };
  const collector = new RunCollector(controlDeps, deps.collectorIntervalMs || 30_000);
  if (deps.collectorIntervalMs !== 0) collector.start();
  const pairing = new PairingWatcher(controlDeps, deps.collectorIntervalMs || 20_000);
  if (deps.collectorIntervalMs !== 0) pairing.start();
  const watching = deps.collectorIntervalMs !== 0 && (dashboard.configured || hermes.remote !== undefined);
  const unwatchRooms = watching ? watchRooms(controlDeps) : () => undefined;
  // An existing Hermes: the socket follows the sign-in.
  const unwatchSignIn = hermes.remote?.signIn.onChange(() => { socket.reconnect(); }) ?? (() => undefined);
  const pushRoutes = makePushHandlers({
    push,
    actions: new ActionService(actionTokens, deps.actionResolver ?? inboxActionResolver(inbox.resolver)),
    actionLimiter: new RateLimiter(30, 60_000, now),
  });
  const core: AppCore = {
    push,
    actionTokens,
    messages,
    onBotMessage,
    pushRoutes,
    controlDeps,
    collector,
    pairing,
    control: { ...makeControlHandlers(controlDeps, pairing), ...makeConnectionHandlers(connection, { signIn: hermes.remote?.signIn, consents, remote: hermes.remote?.profiles }) },
    hermesFeatures: () => connection.featuresNow(),
    db,
    devices,
    streams,
    now,
    pairLimiter: new RateLimiter(5, 60_000, now),
    ...hermes,
    inbox,
    minAppVersion: config.minAppVersion,
    ntfyPublicUrl: config.ntfyPublicUrl,
    proxy: makeProxyHandlers({ db, messages, client: hermesClient, runs, gate: hermes.gate, tested: hermes.tested, streams, now, bus: inbox.bus, ...(deps.chatHeadWaitMs === undefined ? {} : { chatHeadWaitMs: deps.chatHeadWaitMs }) }),
  };
  app.decorate('core', core);
  // Revokes made by the CLI (another process) close streams too.
  streams.watch((ids) => devices.revokedAmong(ids));
  app.addHook('preClose', (done) => {
    streams.closeAll();
    done();
  });
  app.addHook('onClose', (_instance, done) => {
    clearInterval(pruneTimer);
    collector.stop();
    pairing.stop();
    unwatchRooms();
    unwatchSignIn();
    socket.close();
    streams.unwatch();
    proxies.stop();
    if (deps.runs === undefined) runs.close();
    if (deps.inbox === undefined) inbox.stop();
    void hermesClient.close().finally(() => { done(); });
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
  // Photos for bots' pictures and backgrounds (POST /bots/{id}/images): the raw bytes, up to their own limit.
  app.addContentTypeParser('application/octet-stream', { parseAs: 'buffer', bodyLimit: IMAGE_MAX_BYTES + 1024 }, (_req, body, done) => {
    done(null, body);
  });

  // Routes that carry attachments or recordings take bigger bodies than the rest.
  app.addHook('onRoute', (route) => {
    const limit = LARGE_BODY_ROUTES[route.url];
    if (limit !== undefined) route.bodyLimit = Math.max(limit, config.bodyLimit);
  });

  const contract = deps.contract ?? loadContract();
  registerAuth(app, { contract, devices, now });
  const handlers = typeof deps.handlers === 'function' ? deps.handlers(core) : (deps.handlers ?? makeHandlers(core));
  await app.register(openapiGlue, {
    // glue resolves $refs in place; give it a copy.
    specification: structuredClone(contract),
    operationResolver: strictResolver(contract, handlers),
  });

  return app;
}
