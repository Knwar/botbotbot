// events/mapping.ts must list every event name in the committed Hermes SSE
// fixtures (companion/test/fixtures/hermes/<tag>/<spike>/*.sse, recorded by
// spikes S1 and S8 in CI and copied in by deploy/test/collect-spike-results.sh).
// Files named chat-stream-* are chat/stream turns; the rest are v1/runs events.
import { readdirSync, readFileSync, statSync } from 'node:fs';
import { join } from 'node:path';
import { fileURLToPath } from 'node:url';
import { describe, expect, it } from 'vitest';
import { CHAT_STREAM_EVENTS, mappingFor, RUN_EVENTS } from '../../src/events/mapping.ts';
import { parseSseChunk } from '../../spikes/lib/sse.ts';

const fixturesRoot = fileURLToPath(new URL('../fixtures/hermes/', import.meta.url));

function sseFiles(dir: string): string[] {
  return readdirSync(dir).flatMap((name) => {
    const p = join(dir, name);
    if (statSync(p).isDirectory()) return sseFiles(p);
    return name.endsWith('.sse') ? [p] : [];
  });
}

describe('events/mapping.ts', () => {
  it('lists each name once per transport', () => {
    for (const list of [RUN_EVENTS, CHAT_STREAM_EVENTS]) {
      const names = list.map((e) => e.name);
      expect(new Set(names).size).toBe(names.length);
    }
    expect(mappingFor('runs', 'approval.request')?.kind).toBe('approval.requested');
    // A chat turn's failure reaches the normaliser once: as the companion's run.failed (proxy/chat.ts).
    expect(mappingFor('chatStream', 'run.failed')?.kind).toBe('run.failed');
    expect(mappingFor('chatStream', 'error')?.kind).toBe('ignore');
    expect(mappingFor('runs', 'no.such.event')).toBeUndefined();
  });

  const files = sseFiles(fixturesRoot);
  it.each(files.length > 0 ? files : ['(no fixtures committed yet)'])('knows every event in %s', (file) => {
    if (!file.endsWith('.sse')) return;
    const transport = file.split('/').at(-1)?.startsWith('chat-stream-') ? 'chatStream' : 'runs';
    const { events } = parseSseChunk(`${readFileSync(file, 'utf8')}\n\n`, 0, 0);
    const unknown = [...new Set(events.map((e) => e.name))].filter((n) => !mappingFor(transport, n));
    expect(unknown, `add these ${transport} events to src/events/mapping.ts`).toEqual([]);
  });
});
