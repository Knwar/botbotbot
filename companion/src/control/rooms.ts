import { randomUUID } from 'node:crypto';
import { listBots } from '../bots.ts';
import { HttpProblem } from '../http/errors.ts';
import { DEFAULT_BOT_ID } from '../hermes/profiles.ts';
import { requireBot, type ControlDeps } from './deps.ts';
import { arr, isoOf, num, obj, str, type Obj } from './json.ts';

/**
 * Rooms: Hermes's hosted group chats (2 to 6 bots and the user), over the
 * dashboard socket's `groups.*` methods. Hermes pushes only "something
 * changed"; the app re-reads the log from its last `seq`.
 */
const ROOM_ID = /^[A-Za-z0-9][A-Za-z0-9._:-]{0,127}$/;

/** Hermes handles allow letters, digits, `.`, `_`... but not a leading `_`; the default bot answers to @hermes. */
export function handleOf(botId: string): string {
  return botId === DEFAULT_BOT_ID ? 'hermes' : botId.replace(/_/g, '-').toLowerCase();
}

function checkRoom(id: string): void {
  if (!ROOM_ID.test(id)) throw new HttpProblem(404, 'room_not_found', 'no room with this ID');
}

function membersOf(room: Obj): string[] {
  return arr(room.members)
    .map(obj)
    .map((m) => str(m.profile) ?? '')
    .filter((p) => p !== '');
}

type Message = { seq: number; author: string | null; text: string; at: string | null };

/** Chat messages and who is mid-turn, from log events. */
function readLog(events: Obj[]): { messages: Message[]; thinking: string[]; latestSeq: number } {
  const messages: Message[] = [];
  const turns = new Map<string, boolean>();
  let latestSeq = 0;
  for (const e of events) {
    const seq = num(e.seq) ?? 0;
    latestSeq = Math.max(latestSeq, seq);
    const kind = str(e.kind) ?? '';
    const actor = obj(e.actor);
    const payload = obj(e.payload);
    if (kind === 'message.user' || kind === 'message.member') {
      const text = str(payload.text) ?? '';
      if (kind === 'message.member' && text.trim() === '(pass)') continue;
      messages.push({ seq, author: kind === 'message.user' ? null : (str(actor.profile) ?? str(payload.member_id)), text, at: isoOf(e.created_at) });
      if (kind === 'message.member') turns.set(str(actor.profile) ?? '', false);
    } else if (kind === 'turn.started') {
      const who = str(payload.profile) ?? str(payload.member_id);
      if (who !== null) turns.set(who, true);
    } else if (kind === 'turn.settled' || kind === 'turn.failed' || kind === 'turn.cancelled') {
      const who = str(payload.profile) ?? str(payload.member_id);
      if (who !== null) turns.set(who, false);
    }
  }
  return { messages, thinking: [...turns].filter(([, on]) => on).map(([who]) => who), latestSeq };
}

function roomJson(room: Obj, last: Message | null): Record<string, unknown> {
  return {
    id: str(room.room_id) ?? '',
    name: str(room.name) ?? 'Room',
    bots: membersOf(room),
    createdAt: isoOf(room.created_at),
    updatedAt: isoOf(room.updated_at),
    latestSeq: num(room.latest_seq) ?? 0,
    lastText: last?.text ?? null,
    lastAuthor: last?.author ?? null,
    lastAt: last?.at ?? null,
  };
}

export async function listRooms(d: ControlDeps): Promise<Record<string, unknown>[]> {
  const res = obj(await d.socket.call('groups.list', { limit: 100 }));
  const rooms = arr(res.rooms).map(obj).filter((r) => r.disbanded_at == null);
  return Promise.all(
    rooms.map(async (r) => {
      const latest = num(r.latest_seq) ?? 0;
      let last: Message | null;
      try {
        const log = obj(await d.socket.call('groups.log', { room_id: str(r.room_id), since_seq: Math.max(0, latest - 12), limit: 50 }));
        last = readLog(arr(log.events).map(obj)).messages.at(-1) ?? null;
      } catch {
        last = null;
      }
      return roomJson(r, last);
    }),
  );
}

export async function createRoom(d: ControlDeps, input: { name: string; bots: string[] }): Promise<Record<string, unknown>> {
  const name = input.name.trim();
  if (name === '' || name.length > 200) throw new HttpProblem(400, 'validation_failed', 'name must be 1 to 200 characters');
  const bots = [...new Set(input.bots)];
  if (bots.length < 2 || bots.length > 6) throw new HttpProblem(400, 'validation_failed', 'a room has 2 to 6 bots');
  for (const b of bots) requireBot(d, b);
  const names = new Map(listBots(d.profiles.profiles, d.db, { includeHidden: true }).map((b) => [b.id, b.displayName]));
  const res = obj(
    await d.socket.call('groups.create', {
      room_id: `room-${randomUUID()}`,
      name,
      members: bots.map((b) => ({ member_id: handleOf(b), profile: b, handle: handleOf(b), display_name: names.get(b) ?? b })),
    }),
  );
  return roomJson(obj(res.room), null);
}

export async function roomMessages(d: ControlDeps, roomId: string, sinceSeq: number): Promise<Record<string, unknown>> {
  checkRoom(roomId);
  const events: Obj[] = [];
  let since = Math.max(0, sinceSeq);
  for (let page = 0; page < 10; page++) {
    const res = obj(await d.socket.call('groups.log', { room_id: roomId, since_seq: since, limit: 500 }));
    const batch = arr(res.events).map(obj);
    events.push(...batch);
    const cursor = num(res.cursor) ?? num(res.latest_seq) ?? since;
    if (res.has_more !== true || batch.length === 0 || cursor <= since) break;
    since = cursor;
  }
  const log = readLog(events);
  return { messages: log.messages, thinking: log.thinking, latestSeq: Math.max(log.latestSeq, sinceSeq) };
}

export async function sendRoomMessage(d: ControlDeps, roomId: string, text: string): Promise<Record<string, unknown>> {
  checkRoom(roomId);
  if (text.trim() === '' || text.length > 16_000) throw new HttpProblem(400, 'validation_failed', 'text must be 1 to 16000 characters');
  const eventId = randomUUID();
  const res = obj(await d.socket.call('groups.send', { room_id: roomId, event_id: eventId, payload: { text, thread_id: eventId } }));
  const e = obj(res.event);
  return { seq: num(e.seq) ?? 0, author: null, text, at: isoOf(e.created_at) };
}

export async function deleteRoom(d: ControlDeps, roomId: string): Promise<void> {
  checkRoom(roomId);
  await d.socket.call('groups.disband', { room_id: roomId, cancel_id: randomUUID() });
}

/** Turns Hermes's `groups.changed` into the app's `room.changed` events. */
export function watchRooms(d: ControlDeps): () => void {
  return d.socket.onEvent((type, payload) => {
    if (type !== 'groups.changed') return;
    const ids = arr(payload.room_ids).filter((x): x is string => typeof x === 'string');
    if (ids.length === 0) d.bus.publish('room.changed', '', null, { roomId: null });
    for (const roomId of ids) d.bus.publish('room.changed', '', null, { roomId });
  });
}
