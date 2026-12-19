// Minimal ntfy: POST/PUT /<topic> publishes (body = message, X-Title/X-Tags headers), GET /<topic>/json streams
// (poll=false), GET /_log returns everything published. Enough for Hermes's ntfy platform adapter.
import { createServer } from 'node:http';
const log = []; const subs = new Map(); let n = 0;
createServer((req, res) => {
  const url = new URL(req.url, 'http://x'); const parts = url.pathname.split('/').filter(Boolean);
  if (req.method === 'GET' && url.pathname === '/_log') { res.setHeader('content-type', 'application/json'); res.end(JSON.stringify(log, null, 1)); return; }
  if (req.method === 'GET' && parts.length === 2 && parts[1] === 'json') {
    const topic = parts[0]; res.writeHead(200, { 'content-type': 'application/x-ndjson' });
    res.write(JSON.stringify({ id: 'open' + (++n), time: Math.floor(Date.now() / 1000), event: 'open', topic }) + '\n');
    if (!subs.has(topic)) subs.set(topic, new Set()); subs.get(topic).add(res);
    const ka = setInterval(() => res.write(JSON.stringify({ id: 'ka' + (++n), time: Math.floor(Date.now() / 1000), event: 'keepalive', topic }) + '\n'), 30000);
    req.on('close', () => { clearInterval(ka); subs.get(topic)?.delete(res); }); return;
  }
  let body = ''; req.on('data', (c) => (body += c)); req.on('end', () => {
    if ((req.method === 'POST' || req.method === 'PUT') && parts.length === 1) {
      const topic = parts[0]; const tags = req.headers['x-tags'] ? String(req.headers['x-tags']).split(',') : [];
      const ev = { id: 'm' + (++n), time: Math.floor(Date.now() / 1000), event: 'message', topic, message: body, tags, title: req.headers['x-title'] };
      log.push({ ...ev, auth: req.headers.authorization ?? null, markdown: req.headers['x-markdown'] ?? null });
      console.log('PUBLISH', JSON.stringify(ev));
      for (const s of subs.get(topic) ?? []) s.write(JSON.stringify(ev) + '\n');
      res.setHeader('content-type', 'application/json'); res.end(JSON.stringify(ev)); return;
    }
    res.statusCode = 404; res.end('{"code":40401}');
  });
}).listen(8080, '0.0.0.0', () => console.log('ntfy-mini on 8080'));
