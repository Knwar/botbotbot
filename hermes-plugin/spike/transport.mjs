const [base, since] = process.argv.slice(2);
const ws = new WebSocket(`${base.replace(/^http/, 'ws')}/botbotbot/ws?since=${since}&token=spike-phone-token`);
ws.onmessage = (m) => { const e = JSON.parse(m.data); console.log('IN', JSON.stringify(e).slice(0, 330));
  if (e.type === 'approval' && e.transport) { const f = { type: 'approve', transport: true, ref: 't', request_id: e.request_id, choice: 'once' }; console.log('OUT', JSON.stringify(f)); ws.send(JSON.stringify(f)); }
  if (e.type === 'ack' && e.ref === 't') setTimeout(() => process.exit(0), 300); };
setTimeout(() => { console.log('timeout'); process.exit(1); }, 30000);
