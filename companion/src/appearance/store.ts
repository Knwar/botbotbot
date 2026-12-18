import { randomBytes } from 'node:crypto';
import { mkdir, readFile, rm, writeFile } from 'node:fs/promises';
import { join } from 'node:path';
import type { Db } from '../db/db.ts';
import { HttpProblem } from '../http/errors.ts';

/**
 * How each bot looks in the app (`BotAppearance` in companion.v1.yaml): its
 * picture, its conversation background and side chats' own backgrounds, and
 * the photos they use. Hermes keeps nothing of this, so the companion does,
 * and every paired phone sees the same.
 */

export interface BotAvatar {
  kind: 'generated' | 'photo';
  seed: string;
  imageId?: string | null;
}

export interface ChatBackground {
  kind: 'none' | 'preset' | 'photo';
  preset?: string | null;
  imageId?: string | null;
  dim?: number;
  blur?: number;
}

export interface BotAppearance {
  avatar: BotAvatar;
  background: ChatBackground;
  chats: { sessionId: string; background: ChatBackground }[];
}

export interface AppearanceUpdate {
  avatar?: BotAvatar;
  background?: ChatBackground;
}

export interface StoredImage {
  id: string;
  type: ImageType;
  size: number;
}

export const IMAGE_TYPES = ['image/jpeg', 'image/png', 'image/webp'] as const;
export type ImageType = (typeof IMAGE_TYPES)[number];

/** Largest photo accepted; the app sends 512 px pictures and ~1600 px backgrounds. */
export const IMAGE_MAX_BYTES = 4 * 1024 * 1024;
/** Photos uploaded but not used yet, per bot. */
export const IMAGE_MAX_WAITING = 16;
/** An uploaded photo nothing names after this long is deleted. */
export const IMAGE_ORPHAN_MS = 60 * 60 * 1000;

const NONE: ChatBackground = { kind: 'none' };

/** The image type its first bytes show; null when it is none of [IMAGE_TYPES]. */
export function sniffImage(bytes: Buffer): ImageType | null {
  if (bytes.length >= 3 && bytes[0] === 0xff && bytes[1] === 0xd8 && bytes[2] === 0xff) return 'image/jpeg';
  if (bytes.length >= 8 && bytes.subarray(0, 8).equals(Buffer.from([0x89, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a]))) return 'image/png';
  if (bytes.length >= 12 && bytes.toString('latin1', 0, 4) === 'RIFF' && bytes.toString('latin1', 8, 12) === 'WEBP') return 'image/webp';
  return null;
}

/** A random seed for a new bot's generated picture. */
export const randomSeed = (): string => randomBytes(6).toString('hex');

interface AppearanceRow {
  bot_id: string;
  avatar_seed: string;
  avatar_image: string | null;
  background: string | null;
}

interface ChatRow {
  bot_id: string;
  session_id: string;
  background: string;
}

/** Only the fields of its kind, so stale ones never come back. */
function cleanBackground(b: ChatBackground): ChatBackground {
  switch (b.kind) {
    case 'preset':
      if (b.preset == null) throw new HttpProblem(400, 'validation_failed', 'a preset background needs `preset`');
      return { kind: 'preset', preset: b.preset };
    case 'photo':
      if (b.imageId == null) throw new HttpProblem(400, 'validation_failed', 'a photo background needs `imageId`');
      return { kind: 'photo', imageId: b.imageId, dim: b.dim ?? 0.3, blur: b.blur ?? 0 };
    default:
      return NONE;
  }
}

function cleanAvatar(a: BotAvatar): BotAvatar {
  if (a.kind === 'photo') {
    if (a.imageId == null) throw new HttpProblem(400, 'validation_failed', 'a photo picture needs `imageId`');
    return { kind: 'photo', seed: a.seed, imageId: a.imageId };
  }
  return { kind: 'generated', seed: a.seed };
}

function fromRow(botId: string, row: AppearanceRow | undefined): BotAppearance {
  if (row === undefined) return AppearanceStore.fallback(botId);
  return {
    avatar: row.avatar_image === null ? { kind: 'generated', seed: row.avatar_seed } : { kind: 'photo', seed: row.avatar_seed, imageId: row.avatar_image },
    background: parseBackground(row.background),
    chats: [],
  };
}

const parseBackground = (json: string | null): ChatBackground => (json === null ? NONE : (JSON.parse(json) as ChatBackground));

export class AppearanceStore {
  private readonly db: Db;
  /** Where photos are kept (`<DATA_DIR>/appearance`); made on the first upload. */
  private readonly dir: string;
  private readonly now: () => number;

  constructor(db: Db, dir: string, now: () => number = Date.now) {
    this.db = db;
    this.dir = dir;
    this.now = now;
  }

  /** Every bot's appearance that differs from the default, by bot ID (`GET /bots`). */
  static readAll(db: Db): Map<string, BotAppearance> {
    const out = new Map<string, BotAppearance>();
    for (const r of db.prepare('SELECT bot_id, avatar_seed, avatar_image, background FROM bot_appearance').all() as AppearanceRow[]) {
      out.set(r.bot_id, fromRow(r.bot_id, r));
    }
    for (const c of db.prepare('SELECT bot_id, session_id, background FROM chat_backgrounds ORDER BY bot_id, session_id').all() as ChatRow[]) {
      let a = out.get(c.bot_id);
      if (a === undefined) {
        a = fromRow(c.bot_id, undefined);
        out.set(c.bot_id, a);
      }
      a.chats.push({ sessionId: c.session_id, background: parseBackground(c.background) });
    }
    return out;
  }

  /** A bot's appearance; a bot with none gets a picture seeded with its ID and no background. */
  get(botId: string): BotAppearance {
    const row = this.db.prepare('SELECT bot_id, avatar_seed, avatar_image, background FROM bot_appearance WHERE bot_id = ?').get(botId) as AppearanceRow | undefined;
    const a = fromRow(botId, row);
    for (const c of this.db.prepare('SELECT bot_id, session_id, background FROM chat_backgrounds WHERE bot_id = ? ORDER BY session_id').all(botId) as ChatRow[]) {
      a.chats.push({ sessionId: c.session_id, background: parseBackground(c.background) });
    }
    return a;
  }

  /** The default look of a bot that never had one: its ID as the seed. */
  static fallback(botId: string): BotAppearance {
    return { avatar: { kind: 'generated', seed: botId }, background: NONE, chats: [] };
  }

  /** A new bot's first look: a generated picture from [seed]. */
  init(botId: string, seed: string): void {
    this.db
      .prepare('INSERT INTO bot_appearance (bot_id, avatar_seed, avatar_image, background, updated_at) VALUES (?, ?, NULL, NULL, ?) ON CONFLICT(bot_id) DO UPDATE SET avatar_seed = excluded.avatar_seed, avatar_image = NULL, updated_at = excluded.updated_at')
      .run(botId, seed, this.now());
  }

  /** Changes the picture and/or background; photos it no longer uses are deleted. */
  async put(botId: string, update: AppearanceUpdate): Promise<BotAppearance> {
    const before = this.get(botId);
    const avatar = update.avatar === undefined ? before.avatar : cleanAvatar(update.avatar);
    const background = update.background === undefined ? before.background : cleanBackground(update.background);
    this.requireImages(botId, [avatar.imageId, background.imageId]);
    this.db
      .prepare('INSERT INTO bot_appearance (bot_id, avatar_seed, avatar_image, background, updated_at) VALUES (?, ?, ?, ?, ?) ON CONFLICT(bot_id) DO UPDATE SET avatar_seed = excluded.avatar_seed, avatar_image = excluded.avatar_image, background = excluded.background, updated_at = excluded.updated_at')
      .run(botId, avatar.seed, avatar.imageId ?? null, background.kind === 'none' ? null : JSON.stringify(background), this.now());
    await this.collect(botId, before);
    return this.get(botId);
  }

  /** A side chat's own background. */
  async putChat(botId: string, sessionId: string, background: ChatBackground): Promise<BotAppearance> {
    const before = this.get(botId);
    const clean = cleanBackground(background);
    this.requireImages(botId, [clean.imageId]);
    this.db
      .prepare('INSERT INTO chat_backgrounds (bot_id, session_id, background, updated_at) VALUES (?, ?, ?, ?) ON CONFLICT(bot_id, session_id) DO UPDATE SET background = excluded.background, updated_at = excluded.updated_at')
      .run(botId, sessionId, JSON.stringify(clean), this.now());
    await this.collect(botId, before);
    return this.get(botId);
  }

  /** The side chat goes back to the bot's background. */
  async deleteChat(botId: string, sessionId: string): Promise<BotAppearance> {
    const before = this.get(botId);
    this.db.prepare('DELETE FROM chat_backgrounds WHERE bot_id = ? AND session_id = ?').run(botId, sessionId);
    await this.collect(botId, before);
    return this.get(botId);
  }

  /** Stores a photo for [botId]; it must be named by `put` within [IMAGE_ORPHAN_MS]. */
  async saveImage(botId: string, bytes: Buffer): Promise<StoredImage> {
    if (bytes.length > IMAGE_MAX_BYTES) throw new HttpProblem(413, 'image_too_large', `Images over ${String(IMAGE_MAX_BYTES / 1024 / 1024)} MB are not accepted`);
    const type = sniffImage(bytes);
    if (type === null) throw new HttpProblem(415, 'image_type', 'Send a JPEG, PNG or WebP image');
    await this.collect(botId);
    const used = this.referenced(botId);
    const waiting = (this.db.prepare('SELECT id FROM appearance_images WHERE bot_id = ?').all(botId) as { id: string }[]).filter((r) => !used.has(r.id)).length;
    if (waiting >= IMAGE_MAX_WAITING) throw new HttpProblem(409, 'too_many_images', 'Too many photos are waiting to be used; try again later');
    const id = randomBytes(16).toString('hex');
    await mkdir(this.dir, { recursive: true, mode: 0o700 });
    await writeFile(join(this.dir, id), bytes, { mode: 0o600 });
    this.db.prepare('INSERT INTO appearance_images (id, bot_id, type, size, created_at) VALUES (?, ?, ?, ?, ?)').run(id, botId, type, bytes.length, this.now());
    return { id, type, size: bytes.length };
  }

  /** A stored photo of [botId], or 404 `image_not_found`. */
  async readImage(botId: string, id: string): Promise<{ bytes: Buffer; type: ImageType }> {
    const row = this.db.prepare('SELECT type FROM appearance_images WHERE id = ? AND bot_id = ?').get(id, botId) as { type: ImageType } | undefined;
    if (row === undefined) throw imageNotFound(404);
    try {
      return { bytes: await readFile(join(this.dir, id)), type: row.type };
    } catch {
      throw imageNotFound(404);
    }
  }

  /** Everything of a deleted bot: its rows and its photos. */
  async forget(botId: string): Promise<void> {
    const ids = (this.db.prepare('SELECT id FROM appearance_images WHERE bot_id = ?').all(botId) as { id: string }[]).map((r) => r.id);
    this.db.transaction(() => {
      this.db.prepare('DELETE FROM bot_appearance WHERE bot_id = ?').run(botId);
      this.db.prepare('DELETE FROM chat_backgrounds WHERE bot_id = ?').run(botId);
      this.db.prepare('DELETE FROM appearance_images WHERE bot_id = ?').run(botId);
    })();
    await this.removeFiles(ids);
  }

  private requireImages(botId: string, ids: (string | null | undefined)[]): void {
    const has = this.db.prepare('SELECT 1 FROM appearance_images WHERE id = ? AND bot_id = ?');
    for (const id of ids) {
      if (id != null && has.get(id, botId) === undefined) throw imageNotFound(400);
    }
  }

  /** The photos [botId]'s appearance names. */
  private referenced(botId: string, a: BotAppearance = this.get(botId)): Set<string> {
    const ids = [a.avatar.imageId, a.background.imageId, ...a.chats.map((c) => c.background.imageId)];
    return new Set(ids.filter((id): id is string => id != null));
  }

  /**
   * Deletes [botId]'s photos nothing names any more: at once those [before]
   * named (replaced or removed), the others once they are older than
   * [IMAGE_ORPHAN_MS] (an upload whose PUT never came).
   */
  private async collect(botId: string, before?: BotAppearance): Promise<void> {
    const used = this.referenced(botId);
    const released = before === undefined ? new Set<string>() : this.referenced(botId, before);
    const cutoff = this.now() - IMAGE_ORPHAN_MS;
    const rows = this.db.prepare('SELECT id, created_at FROM appearance_images WHERE bot_id = ?').all(botId) as { id: string; created_at: number }[];
    const gone = rows.filter((r) => !used.has(r.id) && (released.has(r.id) || r.created_at < cutoff)).map((r) => r.id);
    if (gone.length === 0) return;
    const del = this.db.prepare('DELETE FROM appearance_images WHERE id = ?');
    this.db.transaction(() => {
      for (const id of gone) del.run(id);
    })();
    await this.removeFiles(gone);
  }

  private async removeFiles(ids: string[]): Promise<void> {
    await Promise.all(ids.map((id) => rm(join(this.dir, id), { force: true })));
  }
}

function imageNotFound(status: 400 | 404): HttpProblem {
  return new HttpProblem(status, 'image_not_found', 'no such image for this bot');
}
