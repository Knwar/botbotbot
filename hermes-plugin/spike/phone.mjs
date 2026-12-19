// Phone simulator: node phone.mjs <base> <since> <scriptJSON>
// script: list of steps {send:{bot,chat,text}} | {waitFor:{type,match?,bot?}} | {answer:"approval"|"clarify", choice} | {close:true} | {sleep:ms}
const [base, since, script] = [process.argv[2], Number(process.argv[3] ?? 0), JSON.parse(process.argv[4] ?? '[]')];
const token = process.env.TOKEN ?? 'spike-phone-token';
const ws = new WebSocket(`${base.replace(/^http/, 'ws')}/botbotbot/ws?since=${since}&token=${token}`);
const seen = []; let waiters = [];
const t0 = Date.now(); const ts = () => ((Date.now() - t0) / 1000).toFixed(2).padStart(6);
ws.onmessage = (m) => {
  const e = JSON.parse(m.data); seen.push(e);
  const show = { ...e }; if (show.text && show.text.length > 90) show.text = show.text.slice(0, 90) + '…'; delete show.at;
  console.log(ts(), 'IN ', JSON.stringify(show));
  waiters = waiters.filter((w) => !(w.test(e) && (w.resolve(e), true)));
};
const waitFor = (test, ms = 60000) => new Promise((resolve, reject) => {
  const hit = seen.find(test); if (hit) return resolve(hit);
  waiters.push({ test, resolve }); setTimeout(() => reject(new Error('timeout waiting')), ms);
});
await new Promise((r) => (ws.onopen = r));
console.log(ts(), 'connected since', since);
let last = null;
for (const step of script) {
  if (step.send) { const f = { type: 'send', ref: 'r' + Date.now(), ...step.send }; console.log(ts(), 'OUT', JSON.stringify(f).slice(0, 200)); ws.send(JSON.stringify(f)); }
  if (step.sleep) await new Promise((r) => setTimeout(r, step.sleep));
  if (step.waitFor) { const w = step.waitFor; last = await waitFor((e) => e.type === w.type && (!w.bot || e.bot === w.bot) && (!w.match || JSON.stringify(e).includes(w.match)) && e.seq > (w.after ?? 0), w.ms); }
  if (step.answer === 'approval') { const f = { type: 'approve', ref: 'a', session_key: last.session_key, request_id: last.request_id, choice: step.choice }; console.log(ts(), 'OUT', JSON.stringify(f)); ws.send(JSON.stringify(f)); }
  if (step.answer === 'clarify') { const f = { type: 'clarify', ref: 'c', clarify_id: last.clarify_id, response: step.choice }; console.log(ts(), 'OUT', JSON.stringify(f)); ws.send(JSON.stringify(f)); }
  if (step.close) { ws.close(); console.log(ts(), 'closed by phone; last seq', seen.at(-1)?.seq); process.exit(0); }
}
await new Promise((r) => setTimeout(r, 1500));
console.log(ts(), 'done; last seq', seen.at(-1)?.seq); ws.close(); process.exit(0);
