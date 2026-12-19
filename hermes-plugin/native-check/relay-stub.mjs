// Stand-in push relay for hermes-mobile-app-connector: logs POST /notify and /activity bodies.
import { createServer } from 'node:http';
const log = [];
createServer((req, res) => {
  let body = ''; req.on('data', (c) => (body += c)); req.on('end', () => {
    if (req.method === 'GET' && req.url === '/_log') { res.setHeader('content-type', 'application/json'); res.end(JSON.stringify(log, null, 1)); return; }
    const entry = { at: new Date().toISOString(), method: req.method, path: req.url, auth: req.headers.authorization ?? null, body: body ? JSON.parse(body) : null };
    log.push(entry); console.log('RELAY', JSON.stringify(entry));
    res.setHeader('content-type', 'application/json'); res.end('{"status":"sent"}');
  });
}).listen(Number(process.env.PORT ?? 7777), '127.0.0.1', () => console.log('relay stub on 127.0.0.1:' + (process.env.PORT ?? 7777)));
