import { createCipheriv, createDecipheriv, randomBytes } from 'node:crypto';
import { chmodSync, mkdirSync, openSync, readFileSync, writeSync, closeSync } from 'node:fs';
import { dirname } from 'node:path';

/**
 * Secrets the companion has to keep usable (sign-in tokens for an existing
 * Hermes), sealed with AES-256-GCM before they reach the database. The key is
 * 32 random bytes in `<DATA_DIR>/secret.key`, made 0600 on first use; the
 * database alone (a backup, a copied file) opens nothing.
 */
export const SECRET_KEY_FILE = 'secret.key';
const VERSION = 'v1';

export class SecretBox {
  private readonly key: Buffer;

  constructor(key: Buffer) {
    if (key.length !== 32) throw new Error('the secret key must be 32 bytes');
    this.key = key;
  }

  /** The key in `path`, created when missing. */
  static fromFile(path: string): SecretBox {
    let raw: Buffer;
    try {
      raw = readFileSync(path);
    } catch (err) {
      if ((err as { code?: unknown }).code !== 'ENOENT') throw err;
      mkdirSync(dirname(path), { recursive: true });
      const key = randomBytes(32);
      try {
        // `wx`: another process that made it first wins; read theirs.
        const fd = openSync(path, 'wx', 0o600);
        writeSync(fd, key.toString('base64'));
        closeSync(fd);
        chmodSync(path, 0o600);
        return new SecretBox(key);
      } catch (e) {
        if ((e as { code?: unknown }).code !== 'EEXIST') throw e;
        raw = readFileSync(path);
      }
    }
    return new SecretBox(Buffer.from(raw.toString('utf8').trim(), 'base64'));
  }

  seal(plaintext: string): string {
    const iv = randomBytes(12);
    const cipher = createCipheriv('aes-256-gcm', this.key, iv);
    const body = Buffer.concat([cipher.update(plaintext, 'utf8'), cipher.final()]);
    return [VERSION, iv.toString('base64url'), cipher.getAuthTag().toString('base64url'), body.toString('base64url')].join('.');
  }

  /** The plaintext, or null when the value was sealed with another key or changed. */
  open(sealed: string): string | null {
    const [version, iv, tag, body] = sealed.split('.');
    if (version !== VERSION || iv === undefined || tag === undefined || body === undefined) return null;
    try {
      const decipher = createDecipheriv('aes-256-gcm', this.key, Buffer.from(iv, 'base64url'));
      decipher.setAuthTag(Buffer.from(tag, 'base64url'));
      return Buffer.concat([decipher.update(Buffer.from(body, 'base64url')), decipher.final()]).toString('utf8');
    } catch {
      return null;
    }
  }
}
