// Logic of the contract test (test/contract/lib.ts) without Docker: the checks
// that must fail the CI job (unmapped events, OpenAPI drift), the answer route
// per chatApprovals mode, and fixture naming.
import { readFileSync } from 'node:fs';
import { fileURLToPath } from 'node:url';
import { describe, expect, it } from 'vitest';
import { parse } from 'yaml';
import { upstreamName, chatAnswerRoute, fixtureName, fixtureTag, hasInbox, imageTag, matchTemplate, openApiProblems, unmappedEvents } from '../contract/lib.ts';

const doc = parse(readFileSync(fileURLToPath(new URL('../../openapi/companion.v1.yaml', import.meta.url)), 'utf8')) as Parameters<typeof hasInbox>[0];

describe('unmappedEvents', () => {
  it('passes names the mapping lists, per transport', () => {
    expect(
      unmappedEvents([
        { stream: 'a', transport: 'runs', names: ['approval.request', 'run.completed'] },
        { stream: 'b', transport: 'chatStream', names: ['assistant.delta', 'done'] },
      ]),
    ).toEqual([]);
  });

  it('fails on an upstream name that events/mapping.ts does not know', () => {
    const out = unmappedEvents([
      { stream: 'a', transport: 'runs', names: ['run.completed', 'approval.escalated'] },
      // listed for chat streams only, so unknown on the run transport
      { stream: 'b', transport: 'runs', names: ['assistant.delta'] },
    ]);
    expect(out.map((u) => u.name)).toEqual(['approval.escalated', 'assistant.delta']);
  });
});

describe('image tags and fixture folders', () => {
  it('reads the tag of a pinned reference', () => {
    expect(imageTag('nousresearch/hermes-agent:v1.0.3@sha256:abc')).toBe('v1.0.3');
    expect(imageTag('localhost:5000/hermes:v2')).toBe('v2');
    expect(imageTag('nousresearch/hermes-agent:latest')).toBe('latest');
    expect(imageTag('nousresearch/hermes-agent@sha256:abc')).toBe('untagged');
  });

  it('keys a moving tag by the Hermes version the companion saw', () => {
    expect(fixtureTag('nousresearch/hermes-agent:v1.0.3@sha256:abc', '1.0.3')).toBe('v1.0.3');
    expect(fixtureTag('nousresearch/hermes-agent:latest', '1.1.0')).toBe('latest-1.1.0');
    expect(fixtureTag('nousresearch/hermes-agent:latest', null)).toBe('latest');
  });

  it('names chat-stream fixtures so events-mapping.test.ts reads them as chat streams', () => {
    expect(fixtureName('chatStream', 'approval')).toBe('chat-stream-contract-approval.sse');
    expect(fixtureName('runs', 'clarify')).toBe('run-contract-clarify.sse');
  });
});

describe('chatAnswerRoute (tested.json chatApprovals)', () => {
  const v = { sid: 's1', rid: 'r9' };
  it('run: the run route', () => {
    expect(chatAnswerRoute({ chatApprovals: 'run' }, 'approval', v)).toBe('v1/runs/r9/approval');
    expect(chatAnswerRoute({ chatApprovals: 'run' }, 'clarify', v)).toBe('v1/runs/r9/clarify');
  });
  it('session: the path templates, filled', () => {
    const t = { chatApprovals: 'session', chatApprovalPath: 'api/sessions/{sid}/approval', chatClarifyPath: '/api/sessions/{session_id}/clarify/{rid}' } as const;
    expect(chatAnswerRoute(t, 'approval', v)).toBe('api/sessions/s1/approval');
    expect(chatAnswerRoute(t, 'clarify', v)).toBe('api/sessions/s1/clarify/r9');
  });
  it('none: no route (the test asserts the fallback)', () => {
    expect(chatAnswerRoute({ chatApprovals: 'none' }, 'approval', v)).toBeNull();
  });
});

describe('OpenAPI subset', () => {
  it('matches concrete proxied paths to their templates', () => {
    expect(matchTemplate(doc, '/bots/default/hermes/v1/runs/r1/events')).toBe('/bots/{id}/hermes/v1/runs/{rid}/events');
    expect(matchTemplate(doc, '/bots/default/hermes/v1/nope')).toBeNull();
  });

  it('accepts what the companion documents', () => {
    expect(
      openApiProblems(doc, [
        { method: 'POST', path: '/bots/default/hermes/v1/runs', status: 202, contentType: 'application/json' },
        { method: 'GET', path: '/bots/default/hermes/v1/runs/r1/events', status: 200, contentType: 'text/event-stream; charset=utf-8' },
        { method: 'POST', path: '/pair', status: 201, contentType: 'application/json' },
      ]),
    ).toEqual([]);
  });

  it('reports a path, method, status or content type the document lacks', () => {
    const problems = openApiProblems(doc, [
      { method: 'POST', path: '/bots/default/hermes/v1/unlisted', status: 200, contentType: null },
      { method: 'DELETE', path: '/bots/default/hermes/v1/runs', status: 200, contentType: null },
      { method: 'GET', path: '/bots/default/hermes/v1/runs/r1/events', status: 200, contentType: 'application/json' },
    ]);
    expect(problems).toHaveLength(3);
    expect(problems[0]).toMatch(/path not in/);
    expect(problems[1]).toMatch(/method not in/);
    expect(problems[2]).toMatch(/documented text\/event-stream/);
  });

  it('knows whether the inbox exists yet', () => {
    expect(hasInbox({ paths: { '/inbox': {} } })).toBe(true);
    expect(hasInbox({ paths: { '/inbox/{id}/resolve': {} } })).toBe(true);
    expect(hasInbox({ paths: { '/health': {} } })).toBe(false);
  });
});

describe('upstreamName', () => {
  it('reads the name from the JSON when the companion relays it as the default `message` event', () => {
    expect(upstreamName({ name: 'message', data: { event: 'approval.request', run_id: 'r' } })).toBe('approval.request');
    expect(upstreamName({ name: 'assistant.delta', data: { delta: 'x' } })).toBe('assistant.delta');
    expect(upstreamName({ name: 'message', data: null })).toBe('message');
  });
  it('does not count the companion’s own frames as unmapped upstream names', () => {
    expect(unmappedEvents([{ stream: 'a', transport: 'runs', names: ['snapshot', 'reset', 'run.completed'] }])).toEqual([]);
  });
});
