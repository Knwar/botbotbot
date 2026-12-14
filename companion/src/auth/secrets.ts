import { createHash, randomBytes, timingSafeEqual } from 'node:crypto';

/**
 * Device tokens and pairing codes (§4). Both are high-entropy random values,
 * so the database keeps only SHA-256 of them: a slow hash adds nothing.
 */

export const TOKEN_PREFIX = 'bbb_';
/** `bbb_` + 43 chars of base64url (32 random bytes). */
export const TOKEN_PATTERN = /^bbb_[A-Za-z0-9_-]{43}$/;

export function sha256(value: string): Buffer {
  return createHash('sha256').update(value, 'utf8').digest();
}

export function newToken(): string {
  return TOKEN_PREFIX + randomBytes(32).toString('base64url');
}

/** Constant-time equality of two hashes (false when lengths differ). */
export function sameHash(a: Uint8Array, b: Uint8Array): boolean {
  return a.length === b.length && timingSafeEqual(a, b);
}

const BASE32 = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ234567';

/** RFC 4648 base32, upper case, no padding. */
export function base32(bytes: Uint8Array): string {
  let out = '';
  let bits = 0;
  let acc = 0;
  for (const b of bytes) {
    acc = (acc << 8) | b;
    bits += 8;
    while (bits >= 5) {
      out += BASE32.charAt((acc >>> (bits - 5)) & 31);
      bits -= 5;
    }
    acc &= (1 << bits) - 1;
  }
  if (bits > 0) out += BASE32.charAt((acc << (5 - bits)) & 31);
  return out;
}

/** A pairing code: 128 random bits, base32 (26 characters). */
export function newPairingCode(): string {
  return base32(randomBytes(16));
}

/** A pairing code as typed: case, spaces and dashes do not matter. */
export const PAIRING_CODE_PATTERN = /^[A-Z2-7]{26}$/;

export function normalizePairingCode(input: string): string {
  return input.replace(/[\s-]/g, '').toUpperCase();
}
