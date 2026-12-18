import { open, realpath } from 'node:fs/promises';
import { basename, extname, isAbsolute, join, relative, sep } from 'node:path';
import { HttpProblem } from '../http/errors.ts';
import { requireBot, type ControlDeps } from './deps.ts';

/**
 * Files a bot names in a reply (`MEDIA:/opt/data/...`): Hermes inlines small
 * images for API clients but leaves every other file as a path the phone
 * cannot open. The companion serves those that live in Hermes's data
 * directory, which it mounts (HERMES_DATA_DIR = the container's
 * HERMES_CONTAINER_HOME). Anything else, and anything that holds secrets, is
 * `media_not_found`: the app then shows the path only.
 */
export const MEDIA_MAX_BYTES = 25 * 1024 * 1024;

const TYPES: Record<string, string> = {
  '.png': 'image/png',
  '.jpg': 'image/jpeg',
  '.jpeg': 'image/jpeg',
  '.gif': 'image/gif',
  '.webp': 'image/webp',
  '.bmp': 'image/bmp',
  '.svg': 'image/svg+xml',
  '.pdf': 'application/pdf',
  '.txt': 'text/plain; charset=utf-8',
  '.md': 'text/markdown; charset=utf-8',
  '.csv': 'text/csv; charset=utf-8',
  '.json': 'application/json',
  '.html': 'text/plain; charset=utf-8',
  '.mp3': 'audio/mpeg',
  '.m4a': 'audio/mp4',
  '.ogg': 'audio/ogg',
  '.wav': 'audio/wav',
  '.mp4': 'video/mp4',
  '.webm': 'video/webm',
  '.zip': 'application/zip',
};

/** A file's content type, by its extension. */
export const mediaType = (path: string): string => TYPES[extname(path).toLowerCase()] ?? 'application/octet-stream';

/** Files that hold keys or private state: never served, wherever they are. */
export const SECRET_NAME = /^(\.env.*|auth.*\.json|.*\.(pem|key|p12|db|db-wal|db-shm|sqlite3?)|id_(rsa|ed25519|ecdsa).*|config\.ya?ml|.*\.token)$/i;

const notFound = (): HttpProblem => new HttpProblem(404, 'media_not_found', 'This file is not available from the machine');

/** The file on this side of the mount, or a 404. */
export async function resolveMedia(d: Pick<ControlDeps, 'hermesDataDir' | 'hermesContainerHome'>, path: string): Promise<string> {
  if (!isAbsolute(path) || path.includes('\0')) throw notFound();
  const home = d.hermesContainerHome.replace(/\/+$/, '');
  if (path !== home && !path.startsWith(`${home}/`)) throw notFound();
  const local = join(d.hermesDataDir, path.slice(home.length));
  let real: string;
  let root: string;
  try {
    [real, root] = await Promise.all([realpath(local), realpath(d.hermesDataDir)]);
  } catch {
    throw notFound();
  }
  const rel = relative(root, real);
  // Symlinks out of the data dir, and anything under a hidden directory (.ssh, .git, ...), stay on the machine.
  if (rel === '' || rel.startsWith('..') || isAbsolute(rel) || rel.split(sep).some((part) => part.startsWith('.') && part !== '.') || SECRET_NAME.test(basename(real))) {
    throw notFound();
  }
  return real;
}

/** Folders under a home that hold keys, whatever Hermes's own guard says. */
const PRIVATE_DIR = /^\.(ssh|gnupg|aws|azure|kube|docker|git|config\/gcloud|password-store)$/i;

/**
 * Remote mode: the file comes from Hermes's own file API (`/api/files/download`,
 * which applies Hermes's sensitive-path guard); the companion keeps its own
 * name, folder, type and size rules on top. An existing install's home is often
 * itself hidden (`~/.hermes`), so only the folders that hold keys are refused.
 */
async function remoteMedia(d: ControlDeps, botId: string, path: string): Promise<{ bytes: Buffer; type: string; name: string }> {
  if (!isAbsolute(path) || path.includes('\0') || path.split('/').some((p) => p === '..' || PRIVATE_DIR.test(p)) || SECRET_NAME.test(basename(path))) throw notFound();
  const res = await d.dashboard.fetchRaw('GET', '/api/files/download', { profile: botId, query: { path } });
  if (res.status === 401) {
    await res.body?.cancel();
    throw new HttpProblem(502, 'hermes_auth_failed', 'Hermes refused the companion\'s sign-in (Settings → Your Hermes)');
  }
  if (res.status === 413) {
    await res.body?.cancel();
    throw new HttpProblem(413, 'media_too_large', `Files over ${String(MEDIA_MAX_BYTES / 1024 / 1024)} MB stay on the machine`);
  }
  if (!res.ok) {
    // 403 (a file Hermes keeps private), 404, 400 (a folder): the app shows the path only.
    await res.body?.cancel();
    throw notFound();
  }
  const length = Number(res.headers.get('content-length') ?? '0');
  if (length > MEDIA_MAX_BYTES) {
    await res.body?.cancel();
    throw new HttpProblem(413, 'media_too_large', `Files over ${String(MEDIA_MAX_BYTES / 1024 / 1024)} MB stay on the machine`);
  }
  const bytes = Buffer.from(await res.arrayBuffer());
  if (bytes.length > MEDIA_MAX_BYTES) throw new HttpProblem(413, 'media_too_large', `Files over ${String(MEDIA_MAX_BYTES / 1024 / 1024)} MB stay on the machine`);
  return { bytes, type: TYPES[extname(path).toLowerCase()] ?? 'application/octet-stream', name: basename(path) };
}

export async function getMedia(d: ControlDeps, botId: string, path: string): Promise<{ bytes: Buffer; type: string; name: string }> {
  requireBot(d, botId);
  if (d.mode === 'remote') return remoteMedia(d, botId, path);
  const file = await resolveMedia(d, path);
  const handle = await open(file, 'r').catch(() => { throw notFound(); });
  try {
    const st = await handle.stat();
    if (!st.isFile()) throw notFound();
    if (st.size > MEDIA_MAX_BYTES) throw new HttpProblem(413, 'media_too_large', `Files over ${String(MEDIA_MAX_BYTES / 1024 / 1024)} MB stay on the machine`);
    const bytes = await handle.readFile();
    return { bytes, type: mediaType(file), name: basename(file) };
  } finally {
    await handle.close();
  }
}
