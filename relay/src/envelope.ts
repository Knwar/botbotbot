/**
 * What the phone gets: the connector's /notify body as it came, plus a small
 * `relay` field. ntfy keeps at most 4096 bytes of a UnifiedPush message and
 * cuts the rest off without saying so (checked against ntfy 2.38.4), so a body
 * that does not fit is made smaller, in two steps:
 *
 *   full     the body as sent, plus `relay`
 *   sealed   only `kind`, `thread_id` and `hermes` (which holds the sealed
 *            preview); the clear-text title, subtitle and body are dropped
 *   minimal  `kind` and the session and event ids: the app shows "open the app"
 *
 * The relay never decrypts anything; the sealed data passes through untouched.
 */
export type Fit = 'full' | 'sealed' | 'minimal';

export interface Envelope {
  fit: Fit;
  bytes: number;
  text: string;
}

type Json = Record<string, unknown>;

function isObject(value: unknown): value is Json {
  return typeof value === 'object' && value !== null && !Array.isArray(value);
}

function short(value: unknown, max: number): string | undefined {
  return typeof value === 'string' && value !== '' ? value.slice(0, max) : undefined;
}

function encode(message: Json): { text: string; bytes: number } {
  const text = JSON.stringify(message);
  return { text, bytes: Buffer.byteLength(text, 'utf8') };
}

export function envelope(body: Json, installId: string, maxBytes: number): Envelope {
  const relay = (fit: Fit) => ({ v: 1, install_id: installId, fit });
  const hermes = isObject(body.hermes) ? body.hermes : {};
  const kind = short(body.kind, 32) ?? 'delivery';

  const full = encode({ ...body, relay: relay('full') });
  if (full.bytes <= maxBytes) return { fit: 'full', ...full };

  const sealed: Json = { kind, hermes };
  if (typeof body.thread_id === 'string') sealed.thread_id = body.thread_id;
  const small = encode({ ...sealed, relay: relay('sealed') });
  if (small.bytes <= maxBytes) return { fit: 'sealed', ...small };

  const ids: Json = {};
  const sessionId = short(hermes.session_id, 256);
  const eventId = short(hermes.event_id, 128);
  if (sessionId !== undefined) ids.session_id = sessionId;
  if (eventId !== undefined) ids.event_id = eventId;
  return { fit: 'minimal', ...encode({ kind, hermes: ids, relay: relay('minimal') }) };
}
