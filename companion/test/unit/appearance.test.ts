import { existsSync, mkdtempSync, rmSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
import { afterEach, describe, expect, it } from 'vitest';
import { AppearanceStore, randomSeed, sniffImage } from '../../src/appearance/store.ts';
import { openDb } from '../../src/db/db.ts';

const PNG = Buffer.from([0x89, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a, 0, 0]);

describe('the appearance store', () => {
  const dirs: string[] = [];
  afterEach(() => {
    for (const d of dirs.splice(0)) rmSync(d, { recursive: true, force: true });
  });
  const store = () => {
    const dir = mkdtempSync(join(tmpdir(), 'appearance-'));
    dirs.push(dir);
    return { s: new AppearanceStore(openDb(':memory:'), join(dir, 'appearance'), () => 1000), dir: join(dir, 'appearance') };
  };

  it('knows images by their first bytes', () => {
    expect(sniffImage(PNG)).toBe('image/png');
    expect(sniffImage(Buffer.from([0xff, 0xd8, 0xff, 0xdb]))).toBe('image/jpeg');
    expect(sniffImage(Buffer.from('RIFF\0\0\0\0WEBPVP8 '))).toBe('image/webp');
    expect(sniffImage(Buffer.from('GIF89a'))).toBeNull();
    expect(sniffImage(Buffer.alloc(0))).toBeNull();
  });

  it('makes random seeds', () => {
    expect(randomSeed()).toMatch(/^[0-9a-f]{12}$/);
    expect(randomSeed()).not.toBe(randomSeed());
  });

  it('gives a new bot the seed it was made with, then forgets everything of a deleted one', async () => {
    const { s, dir } = store();
    s.init('scout', 'feed42');
    expect(s.get('scout').avatar).toEqual({ kind: 'generated', seed: 'feed42' });
    const img = await s.saveImage('scout', PNG);
    await s.put('scout', { avatar: { kind: 'photo', seed: 'feed42', imageId: img.id } });
    await s.putChat('scout', 'sess', { kind: 'preset', preset: 'dots' });
    expect(existsSync(join(dir, img.id))).toBe(true);

    await s.forget('scout');
    expect(existsSync(join(dir, img.id))).toBe(false);
    expect(s.get('scout')).toEqual(AppearanceStore.fallback('scout'));
  });
});
