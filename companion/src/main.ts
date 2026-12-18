import { pino } from 'pino';
import { buildApp, loggerOptions, makeHermesDeps } from './app.ts';
import { ConfigError, loadConfig, type Config } from './config.ts';
import { openDb } from './db/db.ts';
import { InboxService } from './inbox/service.ts';
import { buildIngress } from './messages/ingress.ts';
import { RunHub } from './runs/hub.ts';

/**
 * Boot: config → logger → database (migrated) → Hermes profiles and tested
 * range → HTTP server → version gate. The server starts even when Hermes is
 * down or too old; the gate retries (§5, docs/design/existing-hermes.md).
 */
async function main(): Promise<void> {
  let config: Config;
  try {
    config = loadConfig();
  } catch (err) {
    if (err instanceof ConfigError) {
      // No logger yet with a level; one JSON line, like pino would.
      process.stderr.write(`${JSON.stringify({ level: 60, msg: `invalid configuration: ${err.message}` })}\n`);
      process.exit(78); // EX_CONFIG
    }
    throw err;
  }

  const log = pino(loggerOptions(config));
  const db = openDb(config.dbPath, { log });

  let closing = false;
  let shutdown: (signal: string, code?: number) => void = (signal, code = 0) => {
    log.info({ signal, code }, 'stopping before the server started');
    process.exit(code);
  };

  const hermes = makeHermesDeps(config, { log, db });
  if (hermes.remote !== undefined) {
    log.info({ web: config.hermesRemote?.webUrl, api: config.hermesUrl, auth: config.hermesRemote?.auth }, 'using an existing Hermes (HERMES_MODE=remote)');
    // The bots, before the first request; Hermes being down only leaves the main bot listed.
    await Promise.race([hermes.remote.profiles.load('boot'), new Promise((r) => setTimeout(r, 10_000))]);
  }
  if (hermes.tested.provisional) {
    log.warn({ min: hermes.tested.min, max: hermes.tested.max }, 'tested.json holds provisional defaults until phase 0 measures them');
  }

  // RunHub (§5, ADR 2): its upstream calls wait for the version check. The proxy (C4) takes it from here.
  // The inbox service (normaliser, resolver, expiry sweeper) takes every run event the hub sees.
  const inbox = new InboxService({ db, hermesUrl: config.hermesUrl, profiles: hermes.profiles, tested: hermes.tested, log });
  const runs = new RunHub({ db, hermesUrl: config.hermesUrl, profiles: hermes.profiles, ready: () => hermes.gate.ready, onEvent: inbox.onEvent, log });

  // Fastify gets the same pino instance, so every line has one shape.
  const server = await buildApp({ config, db, log, hermes, runs, inbox });
  // The delivery port (messages/ingress.ts): only with a token, never published.
  const ingress =
    config.hermesDeliveryToken === null
      ? null
      : await buildIngress({
          token: config.hermesDeliveryToken,
          messages: server.core.messages,
          isBot: (botId) => hermes.profiles.profile(botId) !== undefined,
          onMessage: server.core.onBotMessage,
          log: log.child({ listener: 'delivery' }),
        });

  shutdown = (signal, code = 0) => {
    if (closing) return;
    closing = true;
    hermes.gate.stop();
    hermes.remote?.profiles.stop();
    runs.close();
    inbox.stop();
    log.info({ signal, code }, 'shutting down');
    // Do not hang on long-lived streams during `docker compose down`.
    setTimeout(() => process.exit(code), 5000).unref();
    Promise.all([server.close(), ingress?.close()])
      .then(() => {
        db.close();
        process.exit(code);
      })
      .catch((err: unknown) => {
        log.error({ err }, 'error while shutting down');
        process.exit(1);
      });
  };
  process.on('SIGTERM', () => { shutdown('SIGTERM'); });
  process.on('SIGINT', () => { shutdown('SIGINT'); });
  // ADR-6: re-read the per-profile keys and approvals.timeout.
  process.on('SIGHUP', () => { hermes.profiles.reload('SIGHUP'); });
  hermes.remote?.profiles.start();

  await server.listen({ host: config.host, port: config.port });
  if (ingress === null) log.info('no HERMES_DELIVERY_TOKEN: the delivery port is off');
  else await ingress.listen({ host: config.host, port: config.deliveryPort });
  hermes.gate.start();
  // Resubscribe the runs the last process left open; fail its open chat turns.
  runs.resume();
  inbox.start();
}

main().catch((err: unknown) => {
  process.stderr.write(`${JSON.stringify({ level: 60, msg: 'companion failed to start', err: String(err instanceof Error ? (err.stack ?? err.message) : err) })}\n`);
  process.exit(1);
});
