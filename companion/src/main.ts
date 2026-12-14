import { createPlaceholderServer } from './placeholder.ts';

const port = Number(process.env.PORT ?? '8080');
const host = process.env.HOST ?? '0.0.0.0';

const server = createPlaceholderServer();
server.listen(port, host, () => {
  console.log(`companion (placeholder) listening on http://${host}:${String(port)}`);
});

for (const signal of ['SIGTERM', 'SIGINT'] as const) {
  process.on(signal, () => {
    server.close(() => process.exit(0));
    // Do not hang on keep-alive sockets during `docker compose down`.
    setTimeout(() => process.exit(0), 2000).unref();
  });
}
