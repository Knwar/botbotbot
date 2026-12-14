import { pino } from 'pino';
import { buildApp, loggerOptions } from './app.ts';
import { ConfigError, loadConfig, type Config } from './config.ts';
import { openDb } from './db/db.ts';

/** Boot: config → logger → database (migrated) → HTTP server. */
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
  // Fastify gets the same pino instance, so every line has one shape.
  const server = await buildApp({ config, db, log });

  let closing = false;
  const shutdown = (signal: string): void => {
    if (closing) return;
    closing = true;
    log.info({ signal }, 'shutting down');
    // Do not hang on long-lived streams during `docker compose down`.
    setTimeout(() => process.exit(0), 5000).unref();
    server
      .close()
      .then(() => {
        db.close();
        process.exit(0);
      })
      .catch((err: unknown) => {
        log.error({ err }, 'error while shutting down');
        process.exit(1);
      });
  };
  process.on('SIGTERM', () => { shutdown('SIGTERM'); });
  process.on('SIGINT', () => { shutdown('SIGINT'); });

  await server.listen({ host: config.host, port: config.port });
}

main().catch((err: unknown) => {
  process.stderr.write(`${JSON.stringify({ level: 60, msg: 'companion failed to start', err: String(err instanceof Error ? (err.stack ?? err.message) : err) })}\n`);
  process.exit(1);
});
