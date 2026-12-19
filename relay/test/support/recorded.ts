import { createDecipheriv } from 'node:crypto';
import { readFileSync } from 'node:fs';

/** Bodies hermes-mobile-app-connector 2.0.3 really sent to a relay, and the pairing that sealed them. */
export const fixtures = new URL('../fixtures/connector-2.0.3/', import.meta.url);

export interface Recorded {
  path: string;
  body: Record<string, unknown> & { kind: string; hermes: Record<string, unknown> & { sealed?: { v: number; data: string } } };
}

export const pair = JSON.parse(readFileSync(new URL('pair.json', fixtures), 'utf8')) as { install_key: string; install_id: string; preview_key: string };
export const recorded = readFileSync(new URL('notifies.jsonl', fixtures), 'utf8').trim().split('\n').map((l) => JSON.parse(l) as Recorded);

/** The app's side: AES-256-GCM, nonce first, tag last, AAD "hermes-preview-v1:" + install id (push/privacy.py:151-154). */
export function openSealed(data: string, previewKey: string, id: string): Record<string, unknown> {
  const raw = Buffer.from(data, 'base64');
  const decipher = createDecipheriv('aes-256-gcm', Buffer.from(previewKey, 'base64'), raw.subarray(0, 12));
  decipher.setAAD(Buffer.from(`hermes-preview-v1:${id}`));
  decipher.setAuthTag(raw.subarray(raw.length - 16));
  const plain = Buffer.concat([decipher.update(raw.subarray(12, raw.length - 16)), decipher.final()]);
  return JSON.parse(plain.toString('utf8')) as Record<string, unknown>;
}
