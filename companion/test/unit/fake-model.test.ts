import type { AddressInfo } from 'node:net';
import { fileURLToPath } from 'node:url';
import { afterAll, beforeAll, beforeEach, describe, expect, it } from 'vitest';
import { createFakeModel, lastToolResultOf, locate } from '../contract/fake-model/fake-model.ts';

const scenariosDir = fileURLToPath(new URL('../contract/fake-model/scenarios/', import.meta.url));
const TOOLS = [{ type: 'function', function: { name: 'terminal', parameters: { type: 'object' } } }];

interface Completion {
  choices: {
    finish_reason: string;
    message: { content: string | null; tool_calls?: { id: string; function: { name: string; arguments: string } }[] };
  }[];
}

describe('locate', () => {
  it('echo mode without a tag', () => {
    expect(locate([{ role: 'user', content: 'hi' }])).toEqual({ scenario: null, step: 0, lastUser: 'hi' });
  });

  it('counts assistant messages since the tagged user message', () => {
    const r = locate([
      { role: 'system', content: 'sys' },
      { role: 'user', content: [{ type: 'text', text: 'go #scenario:Clarify' }] },
      { role: 'assistant', content: null },
      { role: 'tool', content: 'red' },
    ]);
    expect(r).toEqual({ scenario: 'clarify', step: 1, lastUser: 'go #scenario:Clarify' });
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

  beforeAll(async () => {
    await new Promise<void>((resolve) => server.listen(0, '127.0.0.1', () => { resolve(); }));
    base = `http://127.0.0.1:${String((server.address() as AddressInfo).port)}`;
  });
  afterAll(async () => {
    await new Promise<void>((resolve, reject) => server.close((e) => { if (e) reject(e); else resolve(); }));
  });
  beforeEach(() => {
    requests.length = 0;
  });

  it('is healthy and lists one model', async () => {
    expect(await (await fetch(`${base}/health`)).json()).toEqual({ status: 'ok' });
    const models = (await (await fetch(`${base}/v1/models`)).json()) as { data: { id: string }[] };
    expect(models.data.map((m) => m.id)).toEqual(['fake-model']);
  });

  it('echoes the last user message and records the request', async () => {
    const res = await post({ model: 'x', messages: [{ role: 'user', content: 'ping' }] });
    const body = (await res.json()) as Completion;
    expect(body.choices[0]?.message.content).toBe('fake-model: ping');
    expect(body.choices[0]?.finish_reason).toBe('stop');
    const seen = (await (await fetch(`${base}/_fake/requests`)).json()) as { count: number };
    expect(seen.count).toBe(1);
  });

  it('plays a scenario step by step from the transcript', async () => {
    const user = { role: 'user', content: 'clean up #scenario:approval-terminal' };
    const first = (await (await post({ messages: [user], tools: TOOLS })).json()) as Completion;
    const call = first.choices[0]?.message.tool_calls?.[0];
    expect(first.choices[0]?.finish_reason).toBe('tool_calls');
    expect(call?.id).toBe('call_0_0');
    expect(call?.function.name).toBe('terminal');
    expect(JSON.parse(call?.function.arguments ?? '{}')).toEqual({
      command: 'rm -rf /tmp/s1-probe && echo s1-probe-$((40+2))',
    });

    const second = (await (
      await post({
        messages: [user, { role: 'assistant', content: null }, { role: 'tool', content: 'denied' }],
        tools: TOOLS,
      })
    ).json()) as Completion;
    expect(second.choices[0]?.message.content).toBe('Done: approval scenario finished.');
    expect(second.choices[0]?.message.tool_calls).toBeUndefined();
    expect(requests.map((r) => [r.step, r.lastToolResult])).toEqual([
      [0, null],
      [1, 'denied'],
    ]);
    expect(requests[1]?.user).toBe('clean up #scenario:approval-terminal');
  });

  it('lastToolResultOf stops at the last user message', () => {
    expect(lastToolResultOf([{ role: 'tool', content: 'old' }, { role: 'user', content: 'new turn' }])).toBeNull();
    expect(
      lastToolResultOf([
        { role: 'user', content: 'u' },
        { role: 'tool', content: [{ type: 'text', text: 'a' }] },
        { role: 'assistant', content: null },
        { role: 'tool', content: 'b' },
      ]),
    ).toBe('b');
  });

  it('never sends tool calls to a request without tools (auxiliary calls)', async () => {
    const body = (await (
      await post({ messages: [{ role: 'user', content: '#scenario:clarify' }] })
    ).json()) as Completion;
    expect(body.choices[0]?.message.tool_calls).toBeUndefined();
    expect(body.choices[0]?.message.content).toBe('fake-model');
  });

  it('streams OpenAI chunks ending in [DONE]', async () => {
    const res = await post({
      stream: true,
      tools: TOOLS,
      messages: [{ role: 'user', content: '#scenario:approval-terminal' }],
    });
    expect(res.headers.get('content-type')).toBe('text/event-stream');
    const events = (await res.text())
      .split('\n\n')
      .filter((e) => e.startsWith('data: '))
      .map((e) => e.slice(6));
    expect(events.at(-1)).toBe('[DONE]');
    const chunks = events.slice(0, -1).map((e) => JSON.parse(e) as { choices: { delta: Record<string, unknown>; finish_reason: string | null }[] });
    expect(chunks.some((c) => c.choices[0]?.delta.tool_calls !== undefined)).toBe(true);
    expect(chunks.at(-1)?.choices[0]?.finish_reason).toBe('tool_calls');
  });

  it('rejects an unknown scenario', async () => {
    const res = await post({ messages: [{ role: 'user', content: '#scenario:nope' }], tools: TOOLS });
    expect(res.status).toBe(400);
  });
});
