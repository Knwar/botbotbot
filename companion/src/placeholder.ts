import { createServer, type Server } from 'node:http';

/**
 * Phase-0 placeholder for the companion (card "Compose v0 stack").
 *
 * It only answers the liveness route from openapi/companion.v1.yaml
 * (`GET /healthz` → `{"status":"ok"}`) so the Compose stack, its healthchecks
 * and the Tailscale front can be exercised before the real Fastify service
 * (routes registered from the contract, ADR-1) lands. Everything else is 404.
 */
export function createPlaceholderServer(): Server {
  return createServer((req, res) => {
    const path = (req.url ?? '/').split('?', 1)[0];
    if (path === '/healthz' && (req.method === 'GET' || req.method === 'HEAD')) {
      const body = JSON.stringify({ status: 'ok' });
      res.writeHead(200, {
        'content-type': 'application/json',
        'content-length': Buffer.byteLength(body),
        'cache-control': 'no-store',
      });
      res.end(req.method === 'HEAD' ? undefined : body);
      return;
    }
    const body = JSON.stringify({ error: 'not_found' });
    res.writeHead(404, {
      'content-type': 'application/json',
      'content-length': Buffer.byteLength(body),
    });
    res.end(body);
  });
}
