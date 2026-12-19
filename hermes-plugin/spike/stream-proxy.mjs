// Re-streams the scripted fake model word by word (it sends each reply as one chunk), so
// Hermes's stream consumer has deltas to turn into edits. Port 8081 -> fake-model:8080.
import { createServer } from 'node:http';
const UP = process.env.UP ?? 'http://fake-model:8080';
createServer(async (req, res) => {
  let body = ''; for await (const c of req) body += c;
  const json = body ? JSON.parse(body) : null;
  if (!json || !json.stream) {
    const r = await fetch(UP + req.url, { method: req.method, headers: { 'content-type': 'application/json' }, body: body || undefined });
    res.writeHead(r.status, { 'content-type': r.headers.get('content-type') ?? 'application/json' }); res.end(await r.text()); return;
  }
  const r = await fetch(UP + req.url, { method: 'POST', headers: { 'content-type': 'application/json' }, body: JSON.stringify({ ...json, stream: false }) });
  const done = await r.json(); const msg = done.choices?.[0]?.message ?? {};
  res.writeHead(200, { 'content-type': 'text/event-stream' });
  const send = (delta, finish = null, extra = {}) => res.write(`data: ${JSON.stringify({ id: done.id, object: 'chat.completion.chunk', created: done.created, model: done.model, choices: [{ index: 0, delta, finish_reason: finish }], ...extra })}\n\n`);
  send({ role: 'assistant', content: '' });
  const words = (msg.content ?? '').split(/(?<= )/);
  for (const w of words) { send({ content: w }); await new Promise((r) => setTimeout(r, 120)); }
  (msg.tool_calls ?? []).forEach((tc, index) => send({ tool_calls: [{ index, ...tc }] }));
  send({}, done.choices?.[0]?.finish_reason ?? 'stop', { usage: done.usage });
  res.end('data: [DONE]\n\n');
}).listen(8081, '0.0.0.0', () => console.log('stream proxy on 8081'));
