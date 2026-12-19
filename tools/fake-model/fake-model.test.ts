import type { AddressInfo } from 'node:net';
import { fileURLToPath } from 'node:url';
import assert from 'node:assert/strict';
import { after, before, beforeEach, describe, it } from 'node:test';
import { createFakeModel, lastToolResultOf, locate } from './fake-model.ts';

const scenariosDir = fileURLToPath(new URL('./scenarios/', import.meta.url));
const TOOLS = [{ type: 'function', function: { name: 'terminal', parameters: { type: 'object' } } }];

interface Completion {
  choices: {
    finish_reason: string;
    message: { content: string | null; tool_calls?: { id: string; function: { name: string; arguments: string } }[] };
  }[];
}

describe('locate', () => {
  it('echo mode without a tag', () => {
    assert.deepStrictEqual(locate([{ role: 'user', content: 'hi' }]), { scenario: null, step: 0, lastUser: 'hi' });
  });

  it('counts assistant messages since the tagged user message', () => {
    const r = locate([
      { role: 'system', content: 'sys' },
      { role: 'user', content: [{ type: 'text', text: 'go #scenario:Clarify' }] },
      { role: 'assistant', content: null },
      { role: 'tool', content: 'red' },
    ]);
    assert.deepStrictEqual(r, { scenario: 'clarify', step: 1, lastUser: 'go #scenario:Clarify' });
  });
});

describe('fake model server', () => {
  const { server, requests } = createFakeModel({ scenariosDir, maxDelayMs: 0 });
  let base = '';
  const post = (body: unknown) =>
    fetch(`${base}/v1/chat/completions`, {
      method: 'POST',
      headers: { 'content-type': 'application/json' },
      body: JSON.stringify(body),
    });

  before(async () => {
    await new Promise<void>((resolve) => server.listen(0, '127.0.0.1', () => { resolve(); }));
    base = `http://127.0.0.1:${String((server.address() as AddressInfo).port)}`;
  });
  after(async () => {
    await new Promise<void>((resolve, reject) => server.close((e) => { if (e) reject(e); else resolve(); }));
  });
  beforeEach(() => {
    requests.length = 0;
  });

  it('is healthy and lists one model', async () => {
    assert.deepStrictEqual(await (await fetch(`${base}/health`)).json(), { status: 'ok' });
    const models = (await (await fetch(`${base}/v1/models`)).json()) as { data: { id: string }[] };
    assert.deepStrictEqual(models.data.map((m) => m.id), ['fake-model']);
  });

  it('echoes the last user message and records the request', async () => {
    const res = await post({ model: 'x', messages: [{ role: 'user', content: 'ping' }] });
    const body = (await res.json()) as Completion;
    assert.strictEqual(body.choices[0]?.message.content, 'fake-model: ping');
    assert.strictEqual(body.choices[0]?.finish_reason, 'stop');
    const seen = (await (await fetch(`${base}/_fake/requests`)).json()) as { count: number };
    assert.strictEqual(seen.count, 1);
  });

  it('plays a scenario step by step from the transcript', async () => {
    const user = { role: 'user', content: 'clean up #scenario:approval-terminal' };
    const first = (await (await post({ messages: [user], tools: TOOLS })).json()) as Completion;
    const call = first.choices[0]?.message.tool_calls?.[0];
    assert.strictEqual(first.choices[0]?.finish_reason, 'tool_calls');
    assert.strictEqual(call?.id, 'call_0_0');
    assert.strictEqual(call?.function.name, 'terminal');
    assert.deepStrictEqual(JSON.parse(call?.function.arguments ?? '{}'), {
      command: 'rm -rf /tmp/s1-probe && echo s1-probe-$((40+2))',
    });

    const second = (await (
      await post({
        messages: [user, { role: 'assistant', content: null }, { role: 'tool', content: 'denied' }],
        tools: TOOLS,
      })
    ).json()) as Completion;
    assert.strictEqual(second.choices[0]?.message.content, 'Done: approval scenario finished.');
    assert.strictEqual(second.choices[0]?.message.tool_calls, undefined);
    assert.deepStrictEqual(requests.map((r) => [r.step, r.lastToolResult]), [
      [0, null],
      [1, 'denied'],
    ]);
    assert.strictEqual(requests[1]?.user, 'clean up #scenario:approval-terminal');
  });

  it('lastToolResultOf stops at the last user message', () => {
    assert.strictEqual(lastToolResultOf([{ role: 'tool', content: 'old' }, { role: 'user', content: 'new turn' }]), null);
    assert.strictEqual(
      lastToolResultOf([
        { role: 'user', content: 'u' },
        { role: 'tool', content: [{ type: 'text', text: 'a' }] },
        { role: 'assistant', content: null },
        { role: 'tool', content: 'b' },
      ]),
      'b',
    );
  });

  it('never sends tool calls to a request without tools (auxiliary calls)', async () => {
    const body = (await (
      await post({ messages: [{ role: 'user', content: '#scenario:clarify' }] })
    ).json()) as Completion;
    assert.strictEqual(body.choices[0]?.message.tool_calls, undefined);
    assert.strictEqual(body.choices[0]?.message.content, 'fake-model');
  });

  it('streams OpenAI chunks ending in [DONE]', async () => {
    const res = await post({
      stream: true,
      tools: TOOLS,
      messages: [{ role: 'user', content: '#scenario:approval-terminal' }],
    });
    assert.strictEqual(res.headers.get('content-type'), 'text/event-stream');
    const events = (await res.text())
      .split('\n\n')
      .filter((e) => e.startsWith('data: '))
      .map((e) => e.slice(6));
    assert.strictEqual(events.at(-1), '[DONE]');
    const chunks = events.slice(0, -1).map((e) => JSON.parse(e) as { choices: { delta: Record<string, unknown>; finish_reason: string | null }[] });
    assert.strictEqual(chunks.some((c) => c.choices[0]?.delta.tool_calls !== undefined), true);
    assert.strictEqual(chunks.at(-1)?.choices[0]?.finish_reason, 'tool_calls');
  });

  it('rejects an unknown scenario', async () => {
    const res = await post({ messages: [{ role: 'user', content: '#scenario:nope' }], tools: TOOLS });
    assert.strictEqual(res.status, 400);
  });
});
