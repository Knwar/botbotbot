import { HttpProblem } from '../http/errors.ts';
import { requireBot, type ControlDeps } from './deps.ts';
import { num, obj, str } from './json.ts';

/**
 * Files the user attaches in a chat. Hermes's session chat refuses file
 * parts (only text and images), so a file goes to the machine first through
 * the dashboard's attachment staging (`POST /api/chat/file-upload`, what the
 * official app uses): Hermes keeps it under the profile's `uploads/` for
 * seven days and answers with its path. The message then names that path.
 */

/** Hermes's own cap (WEBAPP_ATTACHMENT_MAX_BYTES). */
export const UPLOAD_MAX_BYTES = 16 * 1024 * 1024;

const BASE64 = /^[A-Za-z0-9+/]*={0,2}$/;

/** Decodes strict base64, or 400 `invalid_base64`. */
export function decodeBase64(data: string, what: string): Buffer {
  const clean = data.replace(/\s+/g, '');
  if (clean.length % 4 !== 0 || !BASE64.test(clean)) throw new HttpProblem(400, 'invalid_base64', `${what} is not valid base64`);
  return Buffer.from(clean, 'base64');
}

export interface UploadedFile {
  path: string;
  name: string;
  size: number;
}

export async function uploadFile(d: ControlDeps, botId: string, input: { name: string; data: string }): Promise<UploadedFile> {
  requireBot(d, botId);
  const bytes = decodeBase64(input.data, 'the file');
  if (bytes.length === 0) throw new HttpProblem(400, 'file_empty', 'the file is empty');
  if (bytes.length > UPLOAD_MAX_BYTES) {
    throw new HttpProblem(413, 'file_too_large', `Files over ${String(UPLOAD_MAX_BYTES / 1024 / 1024)} MB cannot be sent to the bot`);
  }
  const name = input.name.replace(/[/\\\0]/g, '_').trim() || 'attachment';
  const form = new FormData();
  form.append('file', new Blob([new Uint8Array(bytes)]), name);
  const res = obj(await d.dashboard.post('/api/chat/file-upload', { profile: botId, form, timeoutMs: 120_000 }));
  const path = str(res.path);
  if (path === null || path === '') throw new HttpProblem(502, 'hermes_bad_response', 'Hermes did not say where it put the file');
  return { path, name, size: num(res.size) ?? bytes.length };
}
