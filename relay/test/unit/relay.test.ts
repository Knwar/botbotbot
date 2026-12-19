import { afterEach, beforeEach, describe, expect, it } from 'vitest';
import { installId } from '../../src/store.ts';
import { fakeNtfy, KEY, post, startRelay, type Relay } from '../support/harness.ts';

let ntfy: Awaited<ReturnType<typeof fakeNtfy>>;
let relay: Relay;
const bearer = { authorization: `Bearer ${KEY}` };
const body = { title: 'Hermes Agent', body: 'New activity.', kind: 'reply', hermes: { session_id: 's1', sealed: { v: 1, data: 'QUJD' }, event_id: 'e1' } };

async function register(endpoint: string, headers: Record<string, string> = {}) {
  return post(`${relay.url}/register`, { install_key: KEY, endpoint }, headers);
}

beforeEach(async () => {
  ntfy = await fakeNtfy();
  relay = await startRelay(ntfy.url, { NTFY_USER: 'relay', NTFY_PASSWORD: 'pw' });
});
afterEach(async () => {
  await relay.close();
  await ntfy.close();
});

describe('/notify', () => {
  it('needs a well-formed install key', async () => {
    expect((await post(`${relay.url}/notify`, body)).status).toBe(401);
    expect((await post(`${relay.url}/notify`, body, { authorization: 'Bearer short' })).status).toBe(401);
  });

  it('answers 404 while no phone is registered, as the connector expects', async () => {
    const r = await post(`${relay.url}/notify`, body, bearer);
    expect(r.status).toBe(404);
    expect(ntfy.published).toHaveLength(0);
  });

  it('forwards to every endpoint with the ntfy login and answers like Nous relay', async () => {
    await register(`${ntfy.url}/upPhoneA?up=1`);
    await register(`${ntfy.url}/upPhoneB`);
    const r = await post(`${relay.url}/notify`, body, bearer);
    expect(r).toEqual({ status: 200, json: { status: 'sent', sent: 2, failed: 0, pruned: 0, filtered: 0 } });
    expect(ntfy.published.map((p) => p.path).sort()).toEqual(['/upPhoneA?up=1', '/upPhoneB']);
    for (const p of ntfy.published) {
      expect(p.auth).toBe(`Basic ${Buffer.from('relay:pw').toString('base64')}`);
      expect(p.contentType).toBe('application/json');
      expect(JSON.parse(p.text)).toEqual({ ...body, relay: { v: 1, install_id: installId(KEY), fit: 'full' } });
    }
  });

  it('forgets an endpoint ntfy says is gone, and reports a send that reached nobody as failed', async () => {
    await register(`${ntfy.url}/upGone`);
    await register(`${ntfy.url}/upDown`);
    ntfy.answer.set('/upGone', 410);
    ntfy.answer.set('/upDown', 503);
    const r = await post(`${relay.url}/notify`, body, bearer);
    expect(r.json).toEqual({ status: 'failed', sent: 0, failed: 1, pruned: 1, filtered: 0 });
    expect(relay.store.endpoints(installId(KEY))).toEqual([`${ntfy.url}/upDown`]);
    ntfy.answer.set('/upDown', 404);
    await post(`${relay.url}/notify`, body, bearer);
    expect((await post(`${relay.url}/notify`, body, bearer)).status).toBe(404);
  });

  it('counts a partial delivery as sent', async () => {
    await register(`${ntfy.url}/upOk`);
    await register(`${ntfy.url}/upBad`);
    ntfy.answer.set('/upBad', 500);
    expect((await post(`${relay.url}/notify`, body, bearer)).json).toMatchObject({ status: 'sent', sent: 1, failed: 1 });
  });

  it('reports an unreachable ntfy as failed', async () => {
    await register(`${ntfy.url}/upA`);
    await ntfy.close();
    expect((await post(`${relay.url}/notify`, body, bearer)).json).toMatchObject({ status: 'failed', failed: 1 });
  });

  it('refuses a body that is not a JSON object or is too large', async () => {
    await register(`${ntfy.url}/upA`);
    expect((await post(`${relay.url}/notify`, 'nope', bearer)).status).toBe(400);
    expect((await post(`${relay.url}/notify`, '[1]', bearer)).status).toBe(400);
    expect((await post(`${relay.url}/notify`, { x: 'a'.repeat(70_000) }, bearer)).status).toBe(413);
  });

  it('logs no key, payload or endpoint', async () => {
    await register(`${ntfy.url}/upSecretTopic`);
    await post(`${relay.url}/notify`, { ...body, body: 'private words' }, { ...bearer, 'user-agent': 'hermes-mobile-app-connector/2.0.3' });
    const text = JSON.stringify(relay.logs);
    expect(text).not.toContain(KEY);
    expect(text).not.toContain('private words');
    expect(text).not.toContain('QUJD');
    expect(text).not.toContain('upSecretTopic');
    expect(relay.logs.find((l) => l.msg === 'notify')?.fields).toMatchObject({ kind: 'reply', fit: 'full', sent: 1 });
  });

  it('warns once about a connector version it was not checked against', async () => {
    await register(`${ntfy.url}/upA`);
    const ua = { ...bearer, 'user-agent': 'hermes-mobile-app-connector/2.1.0' };
    await post(`${relay.url}/notify`, body, ua);
    await post(`${relay.url}/notify`, body, ua);
    expect(relay.logs.filter((l) => l.msg.startsWith('untested connector'))).toHaveLength(1);
  });
});

describe('/register and /unregister', () => {
  it('stores an endpoint on our ntfy and refuses any other', async () => {
    expect(await register(`${ntfy.url}/upA?up=1`)).toEqual({ status: 200, json: { install_id: installId(KEY), endpoints: 1 } });
    expect((await register('https://elsewhere.example/upA')).status).toBe(400);
    expect((await register(`${ntfy.url}/hermes-out`)).status).toBe(400);
    expect((await post(`${relay.url}/register`, { install_key: 'short', endpoint: `${ntfy.url}/upA` })).status).toBe(400);
  });

  it('removes an endpoint', async () => {
    await register(`${ntfy.url}/upA`);
    const r = await post(`${relay.url}/unregister`, { install_key: KEY, endpoint: `${ntfy.url}/upA` });
    expect(r.json).toEqual({ install_id: installId(KEY), endpoints: 0 });
    expect((await post(`${relay.url}/notify`, body, bearer)).status).toBe(404);
  });

  it('needs the registration token when one is set', async () => {
    const guarded = await startRelay(ntfy.url, { REGISTER_TOKEN: 'reg-token-1' });
    try {
      const reg = (h: Record<string, string>) => post(`${guarded.url}/register`, { install_key: KEY, endpoint: `${ntfy.url}/upA` }, h);
      expect((await reg({})).status).toBe(401);
      expect((await reg({ authorization: 'Bearer wrong' })).status).toBe(401);
      expect((await reg({ authorization: 'Bearer reg-token-1' })).status).toBe(200);
    } finally {
      await guarded.close();
    }
  });

  it('keeps registrations across a restart', async () => {
    await register(`${ntfy.url}/upA`);
    const again = await startRelay(ntfy.url, {}, relay.dataDir);
    try {
      expect(again.store.endpoints(installId(KEY))).toEqual([`${ntfy.url}/upA`]);
    } finally {
      await again.close();
    }
  });
});

describe('other routes', () => {
  it('has a health check', async () => {
    const res = await fetch(`${relay.url}/healthz`);
    expect(res.status).toBe(200);
    expect(await res.json()).toEqual({ ok: true });
  });

  it('takes Live Activity snapshots and drops them', async () => {
    await register(`${ntfy.url}/upA`);
    const r = await post(`${relay.url}/activity`, { v: 1, agents: [] }, bearer);
    expect(r).toEqual({ status: 200, json: { status: 'skipped' } });
    expect(ntfy.published).toHaveLength(0);
  });

  it('answers 404 to a device wake and unknown paths, 405 to other methods', async () => {
    expect((await post(`${relay.url}/devices/abc/wake`, {}, bearer)).status).toBe(404);
    expect((await post(`${relay.url}/nope`, {})).status).toBe(404);
    expect((await fetch(`${relay.url}/notify`)).status).toBe(405);
  });
});
