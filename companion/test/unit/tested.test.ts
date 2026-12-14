import { describe, expect, it } from 'vitest';
import { chatTransport, inTestedRange, loadTested, numericParts, parseTested, TestedError } from '../../src/hermes/tested.ts';

describe('tested.json', () => {
  it('ships documented defaults marked provisional until phase 0 measures them', () => {
    const t = loadTested();
    expect(t.provisional).toBe(true);
    expect(t.source).toMatch(/P0-8/);
    expect(t).toMatchObject({ min: '1.0.3', max: '1.0.3', chatApprovals: 'run', runsHonourSessionId: false });
    expect(chatTransport(t)).toBe('chat_stream');
  });

  const base = { provisional: false, min: '1.0.0', max: '1.2.0', chatApprovals: 'run', runsHonourSessionId: true };

  it('accepts session mode with relative path templates', () => {
    const t = parseTested({ ...base, chatApprovals: 'session', chatApprovalPath: 'api/sessions/{sid}/approval', chatClarifyPath: 'api/sessions/{sid}/clarify' });
    expect(t.chatApprovalPath).toBe('api/sessions/{sid}/approval');
  });

  it.each([
    [null, /object/],
    [{ ...base, provisional: undefined }, /provisional/],
    [{ ...base, min: '' }, /min/],
    [{ ...base, chatApprovals: 'maybe' }, /chatApprovals/],
    [{ ...base, runsHonourSessionId: 'yes' }, /runsHonourSessionId/],
    [{ ...base, chatApprovals: 'session' }, /chatApprovalPath/],
    [{ ...base, chatApprovals: 'session', chatApprovalPath: '/abs', chatClarifyPath: 'x' }, /relative/],
    [{ ...base, chatApprovals: 'session', chatApprovalPath: '../x', chatClarifyPath: 'x' }, /relative/],
    [{ ...base, chatApprovalPath: 'api/x' }, /only for chatApprovals "session"/],
  ])('rejects %o', (value, message) => {
    expect(() => parseTested(value)).toThrow(TestedError);
    expect(() => parseTested(value)).toThrow(message);
  });

  it.each([
    ['run', false, 'chat_stream'],
    ['session', false, 'chat_stream'],
    ['none', true, 'runs'],
    ['none', false, 'chat_stream_degraded'],
  ] as const)('chatApprovals %s, runsHonourSessionId %s → %s', (chatApprovals, runsHonourSessionId, transport) => {
    expect(chatTransport({ chatApprovals, runsHonourSessionId })).toBe(transport);
  });
});

describe('version comparison', () => {
  it.each([
    ['1.0.3', [1, 0, 3]],
    ['v1.0.3', [1, 0, 3]],
    ['v2026.3.1', [2026, 3, 1]],
    ['1.0.3-rc1', [1, 0, 3]],
    ['1.0.3+build.5', [1, 0, 3]],
    ['f6cd479', null],
    ['main-f6cd479', null],
    ['', null],
  ])('numericParts(%s)', (v, parts) => {
    expect(numericParts(v)).toEqual(parts);
  });

  it.each([
    ['1.0.3', '1.0.0', '1.2.0', true],
    ['1.0', '1.0.0', '1.2.0', true],
    ['v1.2.0', '1.0.0', '1.2.0', true],
    ['1.2.1', '1.0.0', '1.2.0', false],
    ['0.9.9', '1.0.0', '1.2.0', false],
    ['1.10.0', '1.2.0', '1.9.0', false],
    ['v2026.3.10', 'v2026.3.1', 'v2026.3.9', false],
    ['v2026.3.5', 'v2026.3.1', 'v2026.3.9', true],
    // Commit builds match only by exact equality with min or max.
    ['f6cd479', 'f6cd479', 'f6cd479', true],
    ['f6cd479', '1.0.0', 'f6cd479', true],
    ['abc1234', '1.0.0', 'f6cd479', false],
    ['1.0.5', '1.0.0', 'f6cd479', false],
  ])('%s in [%s, %s] is %s', (v, min, max, expected) => {
    expect(inTestedRange(v, { min, max })).toBe(expected);
  });
});
