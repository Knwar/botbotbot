import { existsSync, mkdirSync, mkdtempSync, readdirSync, rmSync, writeFileSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
import type { FastifyInstance } from 'fastify';
import { afterAll, beforeAll, describe, expect, it } from 'vitest';
import { IMAGE_MAX_BYTES, IMAGE_MAX_WAITING, IMAGE_ORPHAN_MS } from '../../src/appearance/store.ts';
import { buildApp, makeHermesDeps, type HermesDeps } from '../../src/app.ts';
import { loadConfig } from '../../src/config.ts';
import { openDb, type Db } from '../../src/db/db.ts';
import { pairedDevice } from '../support/devices.ts';
import { createStubHermes, type StubHermes } from '../support/stub-hermes.ts';

const PNG = Buffer.concat([Buffer.from([0x89, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a]), Buffer.alloc(64, 1)]);
const JPEG = Buffer.concat([Buffer.from([0xff, 0xd8, 0xff, 0xe0]), Buffer.alloc(64, 2)]);
const WEBP = Buffer.concat([Buffer.from('RIFF'), Buffer.alloc(4), Buffer.from('WEBP'), Buffer.alloc(32, 3)]);

describe('bot appearance routes', () => {
  let hermesDir: string;
  let dataDir: string;
  let db: Db;
  let app: FastifyInstance;
  let stub: StubHermes;
  let hermes: HermesDeps;
  let auth: { authorization: string };
  let clock = 1_800_000_000_000;

  const upload = (bytes: Buffer, bot = 'research') =>
    app.inject({ method: 'POST', url: `/bots/${bot}/images`, headers: { ...auth, 'content-type': 'application/octet-stream' }, payload: bytes });
  const put = (payload: Record<string, unknown>, bot = 'research') => app.inject({ method: 'PUT', url: `/bots/${bot}/appearance`, headers: auth, payload });
  const files = (): string[] => (existsSync(join(dataDir, 'appearance')) ? readdirSync(join(dataDir, 'appearance')).sort() : []);
  const events = () =>
    (db.prepare("SELECT bot_id, payload FROM events WHERE kind = 'appearance.changed' ORDER BY seq").all() as { bot_id: string; payload: string }[]).map((e) => ({
      botId: e.bot_id,
      ...(JSON.parse(e.payload) as Record<string, unknown>),
    }));

  beforeAll(async () => {
    hermesDir = mkdtempSync(join(tmpdir(), 'appearance-hermes-'));
    dataDir = mkdtempSync(join(tmpdir(), 'appearance-data-'));
    mkdirSync(join(hermesDir, 'profiles', 'research'), { recursive: true });
    writeFileSync(join(hermesDir, '.env'), 'API_SERVER_KEY=key-default\n');
    writeFileSync(join(hermesDir, 'profiles', 'research', '.env'), 'API_SERVER_KEY=key-research\n');
    stub = await createStubHermes({ version: '1.0.3', keys: { '': 'key-default', '/p/research': 'key-research' } });
    await stub.listen();
    const config = loadConfig({ HERMES_URL: stub.url, HERMES_DATA_DIR: hermesDir, DATA_DIR: dataDir, NTFY_PUBLIC_URL: 'https://bbb.tail.ts.net:8443', MIN_APP_VERSION: '0.1.0' });
    hermes = makeHermesDeps(config);
    db = openDb(':memory:');
    app = await buildApp({ config, db, hermes, collectorIntervalMs: 0, now: () => clock });
    await app.ready();
    auth = pairedDevice(db);
  });
  afterAll(async () => {
    hermes.gate.stop();
    await app.close();
    await stub.close();
    db.close();
    rmSync(hermesDir, { recursive: true, force: true });
    rmSync(dataDir, { recursive: true, force: true });
  });

  it('gives a bot that never had one a picture seeded with its ID, on GET /bots too', async () => {
    const res = await app.inject({ method: 'GET', url: '/bots/research/appearance', headers: auth });
    expect(res.statusCode).toBe(200);
    expect(res.json()).toEqual({ avatar: { kind: 'generated', seed: 'research' }, background: { kind: 'none' }, chats: [] });
    const list = await app.inject({ method: 'GET', url: '/bots', headers: auth });
    expect(list.json<{ id: string; appearance: unknown }[]>().find((b) => b.id === 'research')?.appearance).toEqual({ avatar: { kind: 'generated', seed: 'research' }, background: { kind: 'none' }, chats: [] });
  });

  it('shuffles the seed and sends appearance.changed', async () => {
    const res = await put({ avatar: { kind: 'generated', seed: 'a1b2c3' } });
    expect(res.statusCode).toBe(200);
    expect(res.json()).toMatchObject({ avatar: { kind: 'generated', seed: 'a1b2c3' }, background: { kind: 'none' } });
    expect(events().at(-1)).toEqual({ botId: 'research', sessionId: null });
  });

  it('takes JPEG, PNG and WebP by their bytes, and refuses anything else', async () => {
    for (const [bytes, type] of [[PNG, 'image/png'], [JPEG, 'image/jpeg'], [WEBP, 'image/webp']] as const) {
      const res = await upload(bytes);
      expect(res.statusCode).toBe(201);
      expect(res.json()).toMatchObject({ type, size: bytes.length });
      expect(res.json<{ id: string }>().id).toMatch(/^[0-9a-f]{32}$/);
    }
    const bad = await upload(Buffer.from('<svg xmlns="http://www.w3.org/2000/svg"/>'));
    expect(bad.statusCode).toBe(415);
    expect(bad.json()).toMatchObject({ code: 'image_type' });
  });

  it('refuses images over the limit', async () => {
    const res = await upload(Buffer.concat([PNG, Buffer.alloc(IMAGE_MAX_BYTES)]));
    expect(res.statusCode).toBe(413);
  });

  it('serves a photo for good, and only under its own bot', async () => {
    const { id } = (await upload(PNG)).json<{ id: string }>();
    const res = await app.inject({ method: 'GET', url: `/bots/research/images/${id}`, headers: auth });
    expect(res.statusCode).toBe(200);
    expect(res.headers['content-type']).toBe('image/png');
    expect(res.headers['cache-control']).toContain('immutable');
    expect(res.rawPayload.equals(PNG)).toBe(true);
    const other = await app.inject({ method: 'GET', url: `/bots/default/images/${id}`, headers: auth });
    expect(other.statusCode).toBe(404);
    expect(other.json()).toMatchObject({ code: 'image_not_found' });
  });

  it('sets a photo picture, keeps the seed, and deletes the photo it replaces', async () => {
    clock += 1000;
    const first = (await upload(JPEG)).json<{ id: string }>().id;
    const set = await put({ avatar: { kind: 'photo', seed: 'a1b2c3', imageId: first } });
    expect(set.statusCode).toBe(200);
    expect(set.json()).toMatchObject({ avatar: { kind: 'photo', seed: 'a1b2c3', imageId: first } });
    expect(files()).toContain(first);

    const second = (await upload(PNG)).json<{ id: string }>().id;
    await put({ avatar: { kind: 'photo', seed: 'a1b2c3', imageId: second } });
    expect(files()).not.toContain(first);
    expect(files()).toContain(second);

    // Remove photo: back to the generated picture, and the photo goes.
    const back = await put({ avatar: { kind: 'generated', seed: 'a1b2c3', imageId: second } });
    expect(back.json()).toMatchObject({ avatar: { kind: 'generated', seed: 'a1b2c3' } });
    expect(back.json<{ avatar: Record<string, unknown> }>().avatar).not.toHaveProperty('imageId');
    expect(files()).not.toContain(second);
  });

  it('refuses a photo that was not uploaded for this bot', async () => {
    const { id } = (await upload(PNG, 'default')).json<{ id: string }>();
    const res = await put({ avatar: { kind: 'photo', seed: 'x', imageId: id } });
    expect(res.statusCode).toBe(400);
    expect(res.json()).toMatchObject({ code: 'image_not_found' });
    const missing = await put({ background: { kind: 'photo', imageId: '0'.repeat(32) } });
    expect(missing.statusCode).toBe(400);
  });

  it('sets a preset or a dimmed photo background, keeping only the fields of its kind', async () => {
    const preset = await put({ background: { kind: 'preset', preset: 'dusk', dim: 0.5 } });
    expect(preset.json()).toMatchObject({ background: { kind: 'preset', preset: 'dusk' } });
    expect(preset.json<{ background: Record<string, unknown> }>().background).not.toHaveProperty('dim');

    const { id } = (await upload(JPEG)).json<{ id: string }>();
    const photo = await put({ background: { kind: 'photo', imageId: id, dim: 0.6, blur: 0.25 } });
    expect(photo.json()).toMatchObject({ avatar: { kind: 'generated', seed: 'a1b2c3' }, background: { kind: 'photo', imageId: id, dim: 0.6, blur: 0.25 } });

    const tooDark = await put({ background: { kind: 'photo', imageId: id, dim: 1 } });
    expect(tooDark.statusCode).toBe(400);
    const noName = await put({ background: { kind: 'preset' } });
    expect(noName.statusCode).toBe(400);

    await put({ background: { kind: 'none' } });
    expect(files()).not.toContain(id);
  });

  it('gives a side chat its own background, and takes it back', async () => {
    const set = await app.inject({ method: 'PUT', url: '/bots/research/appearance/chats/sess-42', headers: auth, payload: { kind: 'preset', preset: 'grid' } });
    expect(set.statusCode).toBe(200);
    expect(set.json()).toMatchObject({ chats: [{ sessionId: 'sess-42', background: { kind: 'preset', preset: 'grid' } }] });
    expect(events().at(-1)).toEqual({ botId: 'research', sessionId: 'sess-42' });
    const list = await app.inject({ method: 'GET', url: '/bots', headers: auth });
    expect(list.json<{ id: string; appearance: { chats: unknown[] } }[]>().find((b) => b.id === 'research')?.appearance.chats).toHaveLength(1);

    const del = await app.inject({ method: 'DELETE', url: '/bots/research/appearance/chats/sess-42', headers: auth });
    expect(del.statusCode).toBe(200);
    expect(del.json()).toMatchObject({ chats: [] });
  });

  it('deletes photos nothing names after an hour, and caps those waiting', async () => {
    const before = files().length;
    const ids: string[] = [];
    for (let i = 0; i < IMAGE_MAX_WAITING; i++) ids.push((await upload(PNG)).json<{ id: string }>().id);
    const full = await upload(PNG);
    expect(full.statusCode).toBe(409);
    expect(full.json()).toMatchObject({ code: 'too_many_images' });
    clock += IMAGE_ORPHAN_MS + 1;
    expect((await upload(PNG)).statusCode).toBe(201);
    for (const id of ids) expect(files()).not.toContain(id);
    expect(files().length).toBeLessThanOrEqual(before + 1);
  });

  it('answers 404 for an unknown bot', async () => {
    const res = await app.inject({ method: 'GET', url: '/bots/nobody/appearance', headers: auth });
    expect(res.statusCode).toBe(404);
    expect((await upload(PNG, 'nobody')).statusCode).toBe(404);
  });
});
