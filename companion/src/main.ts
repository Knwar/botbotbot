import { pino } from 'pino';
import { buildApp, loggerOptions, makeHermesDeps } from './app.ts';
import { ConfigError, loadConfig, type Config } from './config.ts';
import { openDb } from './db/db.ts';

/** Exit code when Hermes's version is outside tested.json (§5). */
const EXIT_UNTESTED_HERMES = 3;

/**
 * Boot: config → logger → database (migrated) → Hermes profiles and tested
 * range → HTTP server → version gate. The server starts even when Hermes is
 * down; the gate retries every 10 s (§5).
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

  const hermes = makeHermesDeps(config, {
    log,
    onOutOfRange: () => { shutdown('hermes-version', EXIT_UNTESTED_HERMES); },
  });
  if (hermes.tested.provisional) {
    log.warn({ min: hermes.tested.min, max: hermes.tested.max }, 'tested.json holds provisional defaults until phase 0 measures them');
  }

  // Fastify gets the same pino instance, so every line has one shape.
  const server = await buildApp({ config, db, log, hermes });

  shutdown = (signal, code = 0) => {
    if (closing) return;
    closing = true;
    hermes.gate.stop();
    log.info({ signal, code }, 'shutting down');
    // Do not hang on long-lived streams during `docker compose down`.
    setTimeout(() => process.exit(code), 5000).unref();
    server
      .close()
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

  await server.listen({ host: config.host, port: config.port });
  hermes.gate.start();
}

main().catch((err: unknown) => {
  process.stderr.write(`${JSON.stringify({ level: 60, msg: 'companion failed to start', err: String(err instanceof Error ? (err.stack ?? err.message) : err) })}\n`);
  process.exit(1);
});
