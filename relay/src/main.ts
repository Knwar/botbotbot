import { ConfigError, loadConfig } from './config.ts';
import { ntfyForwarder } from './ntfy.ts';
import { createRelay, jsonLog as log } from './server.ts';
import { Store } from './store.ts';

let config;
try {
  config = loadConfig(process.env);
} catch (err) {
  if (!(err instanceof ConfigError)) throw err;
  log('error', `config: ${err.message}`);
  process.exit(2);
}

const store = new Store(config.dataDir, config);
const server = createRelay({
  config,
  store,
  forwarder: ntfyForwarder({ ntfyUrl: config.ntfyUrl, auth: config.ntfyAuth, timeoutMs: config.forwardTimeoutMs }),
  log,
});

server.listen(config.port, config.host, () => {
  log('info', 'listening', { host: config.host, port: config.port, ntfy: config.ntfyUrl.origin, installs: store.size });
});

// Finish the requests in flight (a post to ntfy takes at most FORWARD_TIMEOUT_MS), then exit.
// Every change is already on disk: the store writes as it changes.
function stop(signal: string): void {
  log('info', 'stopping', { signal });
  server.close(() => process.exit(0));
  server.closeIdleConnections();
  setTimeout(() => process.exit(0), 15_000).unref();
}
process.once('SIGTERM', () => { stop('SIGTERM'); });
process.once('SIGINT', () => { stop('SIGINT'); });
