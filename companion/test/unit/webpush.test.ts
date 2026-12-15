import { createDecipheriv, createECDH, hkdfSync } from 'node:crypto';
import { describe, expect, it } from 'vitest';
import { encryptWebPush, MAX_PLAINTEXT, WebPushKeyError, type WebPushKeys } from '../../src/push/webpush.ts';

describe('RFC 8291 message encryption', () => {
  // RFC 8291 appendix A.
  const keys: WebPushKeys = {
    p256dh: 'BCVxsr7N_eNgVRqvHtD0zTZsEc6-VV-JvLexhqUzORcxaOzi6-AYWXvTBHm4bjyPjs7Vd8pZGH6SRpkNtoIAiw4',
    auth: 'BTBZMqHH6r4Tts7J_aSIgg',
  };
  it('matches the RFC test vector', () => {
    const out = encryptWebPush(Buffer.from('When I grow up, I want to be a watermelon'), keys, {
      senderPrivate: Buffer.from('yfWPiYE-n46HLnH0KqZOF1fJJU3MYrct3AELtAQ-oRw', 'base64url'),
      salt: Buffer.from('DGv6ra1nlYgDCS1FRnbzlw', 'base64url'),
    });
    expect(out.toString('base64url')).toBe(
      'DGv6ra1nlYgDCS1FRnbzlwAAEABBBP4z9KsN6nGRTbVYI_c7VJSPQTBtkgcy27mlmlMoZIIgDll6e3vCYLocInmYWAmS6TlzAC8wEqKK6PBru3jl7A_yl95bQpu6cVPTpK4Mqgkf1CXztLVBSt2Ks3oZwbuwXPXLWyouBWLVWGNWQexSgSxsj_Qulcy4a-fN',
    );
  });

  it('a random key pair decrypts with the receiver key (round trip)', () => {
    const ua = createECDH('prime256v1');
    ua.generateKeys();
    const auth = Buffer.alloc(16, 7);
    const k = { p256dh: ua.getPublicKey().toString('base64url'), auth: auth.toString('base64url') };
    const msg = Buffer.from(JSON.stringify({ v: 1, preview: 'Needs your approval' }));
    const body = encryptWebPush(msg, k);

    const salt = body.subarray(0, 16);
    const idlen = body.readUInt8(20);
    const asPublic = body.subarray(21, 21 + idlen);
    const rest = body.subarray(21 + idlen);
    const ikm = Buffer.from(
      hkdfSync('sha256', ua.computeSecret(asPublic), auth, Buffer.concat([Buffer.from('WebPush: info\0'), ua.getPublicKey(), asPublic]), 32),
    );
    const cek = Buffer.from(hkdfSync('sha256', ikm, salt, Buffer.from('Content-Encoding: aes128gcm\0'), 16));
    const nonce = Buffer.from(hkdfSync('sha256', ikm, salt, Buffer.from('Content-Encoding: nonce\0'), 12));
    const d = createDecipheriv('aes-128-gcm', cek, nonce);
    d.setAuthTag(rest.subarray(rest.length - 16));
    const plain = Buffer.concat([d.update(rest.subarray(0, rest.length - 16)), d.final()]);
    expect(plain.subarray(0, plain.length - 1).equals(msg)).toBe(true);
    expect(plain.at(-1)).toBe(2);
  });

  it('refuses bad keys and oversize messages', () => {
    expect(() => encryptWebPush(Buffer.from('x'), { p256dh: 'AAAA', auth: keys.auth })).toThrow(WebPushKeyError);
    expect(() => encryptWebPush(Buffer.from('x'), { p256dh: keys.p256dh, auth: 'AAAA' })).toThrow(WebPushKeyError);
    expect(() => encryptWebPush(Buffer.alloc(MAX_PLAINTEXT + 1), keys)).toThrow(RangeError);
  });
});
