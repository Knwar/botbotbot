import type { Db } from '../db/db.ts';

/**
 * Messages Hermes sends on its own: a scheduled job's result, a reminder.
 * Hermes delivers them to the delivery port (messages/ingress.ts); the app
 * reads them with GET /messages and shows them in the bot's chat.
 */

export interface BotMessage {
  id: number;
  botId: string;
  body: string;
  createdAt: number;
}

/** Kept this long; the app has its own copy by then. */
export const MESSAGE_RETENTION_MS = 30 * 24 * 60 * 60 * 1000;
/** Most messages one GET /messages returns. */
export const MESSAGE_PAGE = 100;
/** A message older than this is no longer handed to Hermes with the next chat turn. */
export const ATTACH_WINDOW_MS = 24 * 60 * 60 * 1000;
/** At most this many messages go along with one chat turn (the newest). */
export const ATTACH_MAX = 3;
/** Largest message body kept, in characters (Hermes's ntfy sender stops at 4096). */
export const MAX_BODY_CHARS = 16_384;

interface Row {
  id: number;
  bot_id: string;
  body: string;
  created_at: number;
}

const toMessage = (r: Row): BotMessage => ({ id: r.id, botId: r.bot_id, body: r.body, createdAt: r.created_at });

/** The contract's `BotMessage`. */
export function messageJson(m: BotMessage): Record<string, unknown> {
  return { id: m.id, botId: m.botId, text: m.body, createdAt: new Date(m.createdAt).toISOString() };
}

export class MessageStore {
  private readonly db: Db;
  private readonly now: () => number;

  constructor(db: Db, now: () => number = Date.now) {
    this.db = db;
    this.now = now;
  }

  add(botId: string, body: string): BotMessage {
    const at = this.now();
    const info = this.db.prepare(`INSERT INTO bot_messages (bot_id, body, created_at) VALUES (?, ?, ?)`).run(botId, body, at);
    return { id: Number(info.lastInsertRowid), botId, body, createdAt: at };
  }

  /** The messages after `after` (an id), oldest first, at most MESSAGE_PAGE. */
  listAfter(after: number): BotMessage[] {
    const rows = this.db
      .prepare(`SELECT id, bot_id, body, created_at FROM bot_messages WHERE id > ? ORDER BY id LIMIT ?`)
      .all(after, MESSAGE_PAGE) as Row[];
    return rows.map(toMessage);
  }

  /**
   * The messages of `botId` that Hermes has not been given yet and are recent
   * enough to matter: the newest ATTACH_MAX within ATTACH_WINDOW_MS, oldest
   * first. Nothing is marked; call `markAttached` once Hermes took the turn.
   */
  unattached(botId: string): BotMessage[] {
    const rows = this.db
      .prepare(
        `SELECT id, bot_id, body, created_at FROM bot_messages
          WHERE bot_id = ? AND attached_at IS NULL AND created_at >= ?
          ORDER BY id DESC LIMIT ?`,
      )
      .all(botId, this.now() - ATTACH_WINDOW_MS, ATTACH_MAX) as Row[];
    return rows.map(toMessage).reverse();
  }

  /**
   * Hermes took a chat turn of `botId` that carried messages up to `upToId`:
   * those, and any older ones left out of it, are not handed over again.
   */
  markAttached(botId: string, upToId: number): void {
    this.db
      .prepare(`UPDATE bot_messages SET attached_at = ? WHERE bot_id = ? AND id <= ? AND attached_at IS NULL`)
      .run(this.now(), botId, upToId);
  }

  prune(): number {
    return this.db.prepare(`DELETE FROM bot_messages WHERE created_at < ?`).run(this.now() - MESSAGE_RETENTION_MS).changes;
  }
}

/**
 * The text Hermes receives for a chat turn that follows messages it sent on
 * its own. Hermes's own delivery mirror records such text as a user turn too;
 * this puts it in the same turn as the user's words.
 */
export function withContext(messages: readonly BotMessage[], userText: string): string {
  if (messages.length === 0) return userText;
  const parts = messages.map(
    (m) => `[You sent me this message on your own at ${new Date(m.createdAt).toISOString()}:]\n${m.body}`,
  );
  return `${parts.join('\n\n')}\n\n[My reply:]\n${userText}`;
}
