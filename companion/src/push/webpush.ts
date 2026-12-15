import { createCipheriv, createECDH, hkdfSync, randomBytes } from 'node:crypto';

/**
 * Message encryption for Web Push, RFC 8291 (`aes128gcm` content coding,
 * RFC 8188), for a UnifiedPush endpoint whose app registered `webpushKeys`.
 */

export interface WebPushKeys {
  /** The app's P-256 public key, uncompressed (65 bytes), base64url. */
  p256dh: string;
  /** The app's 16-byte auth secret, base64url. */
  auth: string;
}

const RECORD_SIZE = 4096;
/** Room left in the single record: size − 16 tag − 1 delimiter. */
export const MAX_PLAINTEXT = RECORD_SIZE - 17;

export class WebPushKeyError extends Error {
  override name = 'WebPushKeyError';
}

export function parseKeys(keys: WebPushKeys): { ua: Buffer; auth: Buffer } {
  const ua = Buffer.from(keys.p256dh, 'base64url');
  const auth = Buffer.from(keys.auth, 'base64url');
  if (ua.length !== 65 || ua[0] !== 4) throw new WebPushKeyError('p256dh must be an uncompressed P-256 point (65 bytes)');
  if (auth.length !== 16) throw new WebPushKeyError('auth must be 16 bytes');
  return { ua, auth };
}

/** Test seams: the sender's key pair and the salt are random in production. */
export interface EncryptOptions {
  senderPrivate?: Buffer;
  salt?: Buffer;
}

/** The encrypted body to POST, with `Content-Encoding: aes128gcm`. */
export function encryptWebPush(plaintext: Uint8Array, keys: WebPushKeys, opts: EncryptOptions = {}): Buffer {
  if (plaintext.length > MAX_PLAINTEXT) throw new RangeError('message too large for one record');
  const { ua, auth } = parseKeys(keys);
  const ecdh = createECDH('prime256v1');
  if (opts.senderPrivate === undefined) ecdh.generateKeys();
  else ecdh.setPrivateKey(opts.senderPrivate);
  const asPublic = ecdh.getPublicKey();
  let secret: Buffer;
  try {
    secret = ecdh.computeSecret(ua);
  } catch (err) {
    throw new WebPushKeyError(`p256dh is not a valid P-256 point: ${err instanceof Error ? err.message : String(err)}`);
  }
  const salt = opts.salt ?? randomBytes(16);

  const ikm = Buffer.from(
    hkdfSync('sha256', secret, auth, Buffer.concat([Buffer.from('WebPush: info\0'), ua, asPublic]), 32),
  );
  const cek = Buffer.from(hkdfSync('sha256', ikm, salt, Buffer.from('Content-Encoding: aes128gcm\0'), 16));
  const nonce = Buffer.from(hkdfSync('sha256', ikm, salt, Buffer.from('Content-Encoding: nonce\0'), 12));

  const cipher = createCipheriv('aes-128-gcm', cek, nonce);
  // 0x02 closes the only record.
  const body = Buffer.concat([cipher.update(Buffer.concat([plaintext, Buffer.from([2])])), cipher.final(), cipher.getAuthTag()]);

  const header = Buffer.alloc(21);
  salt.copy(header, 0);
  header.writeUInt32BE(RECORD_SIZE, 16);
  header.writeUInt8(asPublic.length, 20);
  return Buffer.concat([header, asPublic, body]);
}
