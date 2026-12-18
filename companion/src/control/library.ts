import { readdir, realpath, stat } from 'node:fs/promises';
import { basename, extname, isAbsolute, join, relative, sep } from 'node:path';
import { HttpProblem } from '../http/errors.ts';
import { gateway, isDefault, requireBot, type ControlDeps } from './deps.ts';
import { arr, msOf, num, obj, str, type Obj } from './json.ts';
import { MEDIA_MAX_BYTES, mediaType, resolveMedia } from './media.ts';

/**
 * The Library: files and images each bot made or received, in one place.
 *
 * Hermes keeps no index of them. Its desktop app builds one from the chats'
 * transcripts (the `MEDIA:` files of replies and the paths tools report);
 * the companion does the same for each bot's latest chats, and adds the files
 * in the bot's own media folders (pictures and documents people sent, images
 * the bot generated, screenshots, voice). Only files inside the bot's Hermes
 * home are listed (the main bot's home without the other bots' profiles),
 * and only those the media route would serve (no keys, no hidden folders).
 */
export type LibraryKind = 'image' | 'document' | 'audio' | 'video' | 'archive' | 'other';
export const LIBRARY_KINDS: readonly LibraryKind[] = ['image', 'document', 'audio', 'video', 'archive', 'other'];

/** Hermes's media folders under a home (gateway/platforms/base.py, the legacy names too). */
const MEDIA_DIRS = [
  'cache/images', 'cache/documents', 'cache/audio', 'cache/videos', 'cache/screenshots',
  'image_cache', 'document_cache', 'audio_cache', 'video_cache', 'browser_screenshots',
  'images', 'screenshots', 'downloads',
];
const MAX_FILES_PER_DIR = 500;
const SESSIONS_PER_BOT = 30;
const MESSAGES_PER_SESSION = 200;

const KINDS: Record<LibraryKind, readonly string[]> = {
  image: ['.png', '.jpg', '.jpeg', '.gif', '.webp', '.bmp', '.svg', '.heic', '.heif'],
  audio: ['.mp3', '.m4a', '.ogg', '.oga', '.opus', '.wav', '.flac', '.aac'],
  video: ['.mp4', '.webm', '.mov', '.mkv', '.m4v'],
  document: ['.pdf', '.txt', '.md', '.markdown', '.csv', '.tsv', '.json', '.html', '.htm', '.xml', '.yaml', '.yml', '.log', '.rtf', '.doc', '.docx', '.odt', '.xls', '.xlsx', '.ods', '.ppt', '.pptx', '.odp', '.epub'],
  archive: ['.zip', '.tar', '.gz', '.tgz', '.bz2', '.xz', '.7z', '.rar'],
  other: [],
};

export function kindOf(path: string): LibraryKind {
  const ext = extname(path).toLowerCase();
  for (const kind of LIBRARY_KINDS) if (KINDS[kind].includes(ext)) return kind;
  return 'other';
}

/** A tool whose result names files it made (the desktop app's list, plus screenshots). */
const PRODUCER_TOOL = /(?:^|_)(?:creat(?:e|ion)|download|export|generat(?:e|ion)|render|save|speech|tts|write|screenshot|vision)(?:_|$)/i;
const MEDIA_TAG = /MEDIA:\s*[`"']?([^\s`"'<>]+)/g;

interface Ref {
  path: string;
  sessionId: string;
  sessionTitle: string | null;
  at: number;
}

interface Item {
  botId: string;
  path: string;
  name: string;
  kind: LibraryKind;
  mimeType: string;
  size: number;
  modifiedAt: string;
  at: string;
  sessionId: string | null;
  sessionTitle: string | null;
  origin: 'reply' | 'folder';
  tooLarge: boolean;
}

export interface LibraryQuery {
  bot?: string | undefined;
  kind?: string | undefined;
  since?: string | undefined;
  limit: number;
}

const escapeRe = (s: string): string => s.replace(/[.*+?^${}()|[\]\\]/g, '\\$&');

function textOf(content: unknown): string {
  if (typeof content === 'string') return content;
  if (content === null || content === undefined) return '';
  try {
    return JSON.stringify(content);
  } catch {
    return '';
  }
}

/** Paths a message names: `MEDIA:` tags anywhere; markdown links to the home in replies; any home path a producing tool reports. */
export function pathsIn(message: Obj, home: string): string[] {
  const role = str(message.role);
  const text = textOf(message.content);
  if (text === '') return [];
  const out = new Set<string>();
  for (const m of text.matchAll(MEDIA_TAG)) out.add((m[1] ?? '').replace(/[.,;:)\]]+$/, ''));
  const homePath = new RegExp(`(${escapeRe(home)}/[^\\s"'\`<>)\\]\\\\]+\\.[A-Za-z0-9]{1,8})(?![A-Za-z0-9])`, 'g');
  if (role === 'assistant') {
    const link = new RegExp(`\\]\\((${escapeRe(home)}/[^\\s)]+)\\)`, 'g');
    for (const m of text.matchAll(link)) out.add(m[1] ?? '');
  } else if (role === 'tool' && PRODUCER_TOOL.test(str(message.tool_name) ?? str(message.name) ?? '')) {
    for (const m of text.matchAll(homePath)) out.add(m[1] ?? '');
  }
  return [...out].filter((p) => p.startsWith('/'));
}

/** The bot's Hermes home as Hermes writes it: `/opt/data` for the main bot, `/opt/data/profiles/<id>` for the others. */
export function botHome(d: Pick<ControlDeps, 'hermesContainerHome'>, botId: string): string {
  const home = d.hermesContainerHome.replace(/\/+$/, '');
  return isDefault(botId) ? home : `${home}/profiles/${botId}`;
}

/** Whether a container path is inside the bot's home (the main bot's home leaves out the other bots). */
export function inBotHome(d: Pick<ControlDeps, 'hermesContainerHome'>, botId: string, path: string): boolean {
  const own = botHome(d, botId);
  if (!path.startsWith(`${own}/`)) return false;
  return !isDefault(botId) || !path.startsWith(`${own}/profiles/`);
}

/** The bot's home on this side of the mount, resolved. */
async function localHome(d: Pick<ControlDeps, 'hermesDataDir' | 'hermesContainerHome'>, botId: string): Promise<string | null> {
  const local = isDefault(botId) ? d.hermesDataDir : join(d.hermesDataDir, 'profiles', botId);
  try {
    return await realpath(local);
  } catch {
    return null;
  }
}

/** A library file of the bot: its real local path and size, or 404 `media_not_found`. */
export async function libraryFile(d: ControlDeps, botId: string, path: string): Promise<{ local: string; size: number; mtimeMs: number }> {
  const notFound = new HttpProblem(404, 'media_not_found', 'This file is not in the bot\'s files');
  if (!inBotHome(d, botId, path)) throw notFound;
  const [real, home] = await Promise.all([resolveMedia(d, path).catch(() => null), localHome(d, botId)]);
  if (real === null || home === null) throw notFound;
  const rel = relative(home, real);
  if (rel === '' || rel.startsWith('..') || isAbsolute(rel)) throw notFound;
  if (isDefault(botId) && rel.split(sep)[0] === 'profiles') throw notFound;
  const st = await stat(real).catch(() => null);
  if (st === null || !st.isFile()) throw notFound;
  return { local: real, size: st.size, mtimeMs: st.mtimeMs };
}

async function filesIn(dir: string, depth: number, out: string[]): Promise<void> {
  if (out.length >= MAX_FILES_PER_DIR) return;
  let entries;
  try {
    entries = await readdir(dir, { withFileTypes: true });
  } catch {
    return;
  }
  for (const e of entries) {
    if (out.length >= MAX_FILES_PER_DIR) return;
    if (e.name.startsWith('.')) continue;
    if (e.isFile()) out.push(join(dir, e.name));
    else if (e.isDirectory() && depth > 0) await filesIn(join(dir, e.name), depth - 1, out);
  }
}

/** Runs [fn] over [items], [n] at a time. */
async function pool<T, R>(items: readonly T[], n: number, fn: (item: T) => Promise<R>): Promise<R[]> {
  const out: R[] = [];
  let next = 0;
  await Promise.all(
    Array.from({ length: Math.min(n, items.length) }, async () => {
      while (next < items.length) {
        const i = next++;
        out[i] = await fn(items[i] as T);
      }
    }),
  );
  return out;
}

/**
 * The index: per bot and chat, the files the chat names, with the chat's
 * change marker when it was read (a chat is read again only when it changed).
 */
export class LibraryIndex {
  private readonly chats = new Map<string, Map<string, { marker: string; refs: Ref[] }>>();
  private readonly d: ControlDeps;

  constructor(d: ControlDeps) {
    this.d = d;
  }

  /** The files the bot's latest chats name. */
  private async refs(botId: string): Promise<Ref[]> {
    const d = this.d;
    const home = d.hermesContainerHome.replace(/\/+$/, '');
    let sessions: Obj[];
    try {
      sessions = arr(obj(await gateway(d, botId, 'GET', `/api/sessions?limit=${String(SESSIONS_PER_BOT)}`)).data).map(obj);
    } catch (err) {
      d.log?.warn({ botId, err: err instanceof Error ? err.message : String(err) }, 'library: could not list chats');
      sessions = [];
    }
    const held = this.chats.get(botId) ?? new Map<string, { marker: string; refs: Ref[] }>();
    const kept = new Map<string, { marker: string; refs: Ref[] }>();
    await pool(sessions, 4, async (s) => {
      const sid = str(s.id);
      if (sid === null || (num(s.message_count) ?? 1) === 0) return;
      const marker = `${String(num(s.last_active) ?? str(s.last_active) ?? '')}:${String(num(s.message_count) ?? '')}`;
      const old = held.get(sid);
      if (old !== undefined && old.marker === marker) {
        kept.set(sid, old);
        return;
      }
      try {
        const res = obj(await gateway(d, botId, 'GET', `/api/sessions/${encodeURIComponent(sid)}/messages?order=latest&limit=${String(MESSAGES_PER_SESSION)}&tool_preview_chars=4000`));
        const title = str(s.title);
        const fallback = msOf(s.last_active) ?? msOf(s.started_at) ?? 0;
        const refs: Ref[] = [];
        for (const m of arr(res.data).map(obj)) {
          for (const path of pathsIn(m, home)) refs.push({ path, sessionId: sid, sessionTitle: title, at: msOf(m.timestamp) ?? fallback });
        }
        kept.set(sid, { marker, refs });
      } catch {
        if (old !== undefined) kept.set(sid, old);
      }
    });
    this.chats.set(botId, kept);
    return [...kept.values()].flatMap((c) => c.refs);
  }

  /** The bot's files, newest first. */
  async botItems(botId: string): Promise<Item[]> {
    const d = this.d;
    const home = await localHome(d, botId);
    if (home === null) return [];
    const containerHome = botHome(d, botId);
    const found = new Map<string, Ref | null>();
    for (const ref of (await this.refs(botId)).sort((a, b) => b.at - a.at)) {
      if (inBotHome(d, botId, ref.path) && !found.has(ref.path)) found.set(ref.path, ref);
    }
    for (const dir of MEDIA_DIRS) {
      const files: string[] = [];
      await filesIn(join(home, dir), 2, files);
      for (const f of files) {
        const path = `${containerHome}/${relative(home, f).split(sep).join('/')}`;
        if (!found.has(path)) found.set(path, null);
      }
    }
    const items = await pool([...found.entries()], 8, async ([path, ref]): Promise<Item | null> => {
      let file;
      try {
        file = await libraryFile(d, botId, path);
      } catch {
        return null;
      }
      const at = ref?.at ?? file.mtimeMs;
      return {
        botId,
        path,
        name: basename(path),
        kind: kindOf(path),
        mimeType: mediaType(path),
        size: file.size,
        modifiedAt: new Date(file.mtimeMs).toISOString(),
        at: new Date(at).toISOString(),
        sessionId: ref?.sessionId ?? null,
        sessionTitle: ref?.sessionTitle ?? null,
        origin: ref === null ? 'folder' : 'reply',
        tooLarge: file.size > MEDIA_MAX_BYTES,
      };
    });
    return items.filter((i): i is Item => i !== null);
  }
}

export async function listLibrary(d: ControlDeps, index: LibraryIndex, q: LibraryQuery): Promise<Item[]> {
  if (q.bot !== undefined) requireBot(d, q.bot);
  if (q.kind !== undefined && !(LIBRARY_KINDS as readonly string[]).includes(q.kind)) throw new HttpProblem(400, 'validation_failed', 'unknown kind');
  const since = q.since === undefined ? null : Date.parse(q.since);
  if (since !== null && Number.isNaN(since)) throw new HttpProblem(400, 'validation_failed', 'since must be a date-time');
  const bots = q.bot !== undefined ? [q.bot] : d.profiles.profiles.map((p) => p.botId);
  const all = (await Promise.all(bots.map((b) => index.botItems(b)))).flat();
  return all
    .filter((i) => (q.kind === undefined || i.kind === q.kind) && (since === null || Date.parse(i.at) >= since))
    .sort((a, b) => Date.parse(b.at) - Date.parse(a.at) || a.path.localeCompare(b.path))
    .slice(0, q.limit);
}

/** Deletes a library file through Hermes (the companion's view of the data is read-only). */
export async function deleteLibraryFile(d: ControlDeps, botId: string, path: string): Promise<void> {
  requireBot(d, botId);
  await libraryFile(d, botId, path);
  await d.dashboard.delete('/api/files', { profile: botId, body: { path, recursive: false } });
}
