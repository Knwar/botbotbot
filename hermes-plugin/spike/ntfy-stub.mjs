import { createServer } from 'node:http';
const log = [];
createServer((req, res) => {
  let body = '';
  req.on('data', (c) => (body += c));
  req.on('end', () => {
    if (req.method === 'GET' && req.url === '/_log') { res.setHeader('content-type','application/json'); res.end(JSON.stringify(log)); return; }
    const entry = { at: new Date().toISOString(), topic: req.url.slice(1), title: req.headers['x-title'] ?? null, tags: req.headers['x-tags'] ?? null, body };
    log.push(entry); console.log('PUSH', JSON.stringify(entry));
    res.setHeader('content-type','application/json'); res.end(JSON.stringify({ id: String(log.length), event: 'message' }));
  });
}).listen(8080, '0.0.0.0', () => console.log('ntfy stub on 8080'));
