/**
 * Pure logic of the contract test (run.ts), kept apart so the unit tests
 * (test/unit/contract-lib.test.ts) can check it without Docker or a Hermes.
 */
import { mappingFor, type Transport } from '../../src/events/mapping.ts';
import type { TestedHermes } from '../../src/hermes/tested.ts';

export type ChatApprovals = TestedHermes['chatApprovals'];

/** Frames the companion adds itself on its run stream; they are not Hermes event names. */
export const COMPANION_FRAMES: ReadonlySet<string> = new Set(['snapshot', 'reset']);

/**
 * The Hermes event name of a parsed SSE event. Hermes's run stream carries it
 * only in the JSON (`data: {"event": ...}`); the companion relays that as the
 * default SSE event `message`, so the JSON's `event` is the name then.
 */
export function upstreamName(e: { name: string; data: Record<string, unknown> | null }): string {
  if (e.name === 'message' && typeof e.data?.event === 'string') return e.data.event;
  return e.name;
}

/** Event names seen on one stream, and which transport's table must know them. */
export interface SeenEvents {
  stream: string;
  transport: Transport;
  names: string[];
}

export interface Unmapped {
  stream: string;
  transport: Transport;
  name: string;
}

/** Upstream event names that `events/mapping.ts` has no entry for (the test fails on any). */
export function unmappedEvents(seen: SeenEvents[]): Unmapped[] {
  const out: Unmapped[] = [];
  const done = new Set<string>();
  for (const s of seen) {
    for (const name of s.names) {
      if (COMPANION_FRAMES.has(name)) continue;
      const key = `${s.transport}:${name}:${s.stream}`;
      if (done.has(key)) continue;
      done.add(key);
      if (!mappingFor(s.transport, name)) out.push({ stream: s.stream, transport: s.transport, name });
    }
  }
  return out;
}

/** Tag of an image reference: `repo:v1.0.3@sha256:...` → `v1.0.3`; none → `untagged`. */
export function imageTag(ref: string): string {
  const m = /^[^@]*?:([^:@/]+)(?:@|$)/.exec(ref);
  return m?.[1] ?? 'untagged';
}

/**
 * Folder under fixtures/hermes/ for this run: the image tag, or, for a moving
 * tag (`latest`), the Hermes version the companion saw, so nightly runs do not
 * overwrite each other's fixtures.
 */
export function fixtureTag(imageRef: string, hermesVersion: string | null): string {
  const tag = imageTag(imageRef);
  const safe = (s: string): string => s.replace(/[^A-Za-z0-9._-]/g, '_');
  if (tag === 'latest' || tag === 'untagged') return safe(hermesVersion ? `latest-${hermesVersion}` : tag);
  return safe(tag);
}

export type Kind = 'approval' | 'clarify';

/**
 * The route that answers a request raised in a chat-stream turn, from the
 * `chatApprovals` mode of tested.json (§5); null for `none`.
 */
export function chatAnswerRoute(
  tested: Pick<TestedHermes, 'chatApprovals' | 'chatApprovalPath' | 'chatClarifyPath'>,
  kind: Kind,
  v: { sid: string; rid: string },
): string | null {
  if (tested.chatApprovals === 'run') return `v1/runs/${v.rid}/${kind}`;
  if (tested.chatApprovals === 'session') {
    const t = kind === 'approval' ? tested.chatApprovalPath : tested.chatClarifyPath;
    if (!t) return null;
    return t.replace(/^\/+/, '').replace(/\{(session_id|sid|id)\}/g, v.sid).replace(/\{(run_id|rid)\}/g, v.rid);
  }
  return null;
}

// ---------- OpenAPI subset ----------

interface OpenApiDoc {
  paths?: Record<string, Record<string, { responses?: Record<string, unknown>; ['x-scope']?: string }>>;
}

/** The OpenAPI path template that matches a concrete path, e.g. `/bots/default/hermes/v1/runs/r1` → `/bots/{id}/hermes/v1/runs/{rid}`. */
export function matchTemplate(doc: OpenApiDoc, path: string): string | null {
  const segs = path.split('/').filter(Boolean);
  for (const tmpl of Object.keys(doc.paths ?? {})) {
    const t = tmpl.split('/').filter(Boolean);
    if (t.length !== segs.length) continue;
    if (t.every((p, i) => (p.startsWith('{') && p.endsWith('}') && (segs[i] ?? '') !== '') || p === segs[i])) return tmpl;
  }
  return null;
}

/** A real response the companion gave for a proxied route. */
export interface Observed {
  method: string;
  path: string;
  status: number;
  contentType: string | null;
}

/**
 * Problems of the observed responses against the committed OpenAPI: a route
 * the document does not list, a method it does not have, a status it does not
 * document (a `default` response admits any), or a stream whose content type
 * is not text/event-stream when the document says it is.
 */
export function openApiProblems(doc: OpenApiDoc, observed: Observed[]): string[] {
  const problems: string[] = [];
  for (const o of observed) {
    const tmpl = matchTemplate(doc, o.path);
    if (!tmpl) {
      problems.push(`${o.method} ${o.path}: path not in companion.v1.yaml`);
      continue;
    }
    const op = doc.paths?.[tmpl]?.[o.method.toLowerCase()];
    if (!op) {
      problems.push(`${o.method} ${tmpl}: method not in companion.v1.yaml`);
      continue;
    }
    const responses = op.responses ?? {};
    if (!(String(o.status) in responses) && !('default' in responses)) {
      problems.push(`${o.method} ${tmpl}: status ${String(o.status)} is not documented (${Object.keys(responses).join(', ')})`);
      continue;
    }
    const documented = responses[String(o.status)] as { content?: Record<string, unknown> } | undefined;
    const types = Object.keys(documented?.content ?? {});
    if (o.contentType && types.length > 0 && !types.some((t) => o.contentType?.toLowerCase().startsWith(t.toLowerCase()))) {
      problems.push(`${o.method} ${tmpl}: ${String(o.status)} came as ${o.contentType}, documented ${types.join(', ')}`);
    }
  }
  return problems;
}

/** Whether the companion's OpenAPI has the inbox and its resolver (card "Normaliser, /events, inbox and resolver"). */
export function hasInbox(doc: OpenApiDoc): boolean {
  return Object.keys(doc.paths ?? {}).some((p) => p === '/inbox' || p.startsWith('/inbox/'));
}

/** Fixture file name for a recorded stream: chat streams use the `chat-stream-` prefix events-mapping.test.ts relies on. */
export function fixtureName(transport: Transport, scenario: string): string {
  return transport === 'chatStream' ? `chat-stream-contract-${scenario}.sse` : `run-contract-${scenario}.sse`;
}
