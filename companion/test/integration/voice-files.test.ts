import { mkdirSync, mkdtempSync, rmSync, writeFileSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
import type { FastifyInstance } from 'fastify';
import { afterAll, beforeAll, beforeEach, describe, expect, it } from 'vitest';
import { buildApp, makeHermesDeps, type HermesDeps } from '../../src/app.ts';
import { loadConfig } from '../../src/config.ts';
import { openDb, type Db } from '../../src/db/db.ts';
import { pairedDevice } from '../support/devices.ts';
import { createStubHermes, type StubHermes } from '../support/stub-hermes.ts';

const DASH = 'http://dash.test';
const TOKEN = 'dashboard-token-for-tests-0123456789abcdef';

interface Call {
  method: string;
  path: string;
  profile: string | null;
  body: unknown;
  file?: { name: string; bytes: Buffer };
}

/** Hermes's dashboard: attachment staging and the audio routes, as far as these routes use them. */
interface DashState {
  voiceConfig: Record<string, unknown>;
  sttAuto: string | null;
  transcript: string;
  speak: { status: number; body: Record<string, unknown> };
}

function fakeDashboard(): { fetch: typeof fetch; calls: Call[]; state: DashState } {
  const calls: Call[] = [];
  const state: DashState = {
    voiceConfig: {},
    sttAuto: null,
    transcript: '',
    speak: { status: 200, body: {} },
  };
  const impl = async (input: string | URL | Request, init?: RequestInit): Promise<Response> => {
    const url = new URL(typeof input === 'string' ? input : input instanceof URL ? input.href : input.url);
    const method = init?.method ?? 'GET';
    const call: Call = { method, path: url.pathname, profile: url.searchParams.get('profile'), body: undefined };
    if (init?.body instanceof FormData) {
      const f = init.body.get('file');
      if (f instanceof File) call.file = { name: f.name, bytes: Buffer.from(await f.arrayBuffer()) };
    } else if (typeof init?.body === 'string') {
      call.body = JSON.parse(init.body);
    }
    calls.push(call);
    if (new Headers(init?.headers).get('authorization') !== `Bearer ${TOKEN}`) return Response.json({ detail: 'no' }, { status: 401 });
    switch (`${method} ${url.pathname}`) {
      case 'POST /api/chat/file-upload':
        return Response.json({ ok: true, path: `/opt/data/profiles/${call.profile ?? ''}/uploads/web-0a1b-${call.file?.name ?? ''}`, size: call.file?.bytes.length });
      case 'GET /api/audio/voice-config':
        return Response.json({ ok: true, ...state.voiceConfig });
      case 'GET /api/tools/toolsets/stt/config':
        return Response.json({ name: 'stt', providers: [], stt_auto_provider: state.sttAuto });
      case 'POST /api/audio/transcribe':
        return Response.json({ ok: true, transcript: state.transcript, provider: 'local' });
      case 'POST /api/audio/speak':
        return Response.json(state.speak.body, { status: state.speak.status });
      default:
        return Response.json({ detail: 'Not Found' }, { status: 404 });
    }
  };
  return { fetch: impl, calls, state };
}

describe('attachments and voice against a fake Hermes dashboard', () => {
  let dir: string;
  let db: Db;
  let app: FastifyInstance;
  let stub: StubHermes;
  let hermes: HermesDeps;
  let auth: { authorization: string; 'content-type': string };
  let dash: ReturnType<typeof fakeDashboard>;

  beforeAll(async () => {
    dir = mkdtempSync(join(tmpdir(), 'voice-files-'));
    mkdirSync(join(dir, 'profiles', 'research'), { recursive: true });
    writeFileSync(join(dir, '.env'), 'API_SERVER_KEY=key-default\n');
    writeFileSync(join(dir, 'profiles', 'research', '.env'), 'API_SERVER_KEY=key-research\n');
    stub = await createStubHermes({ version: '1.0.3', keys: { '': 'key-default', '/p/research': 'key-research' } });
    await stub.listen();
    const config = loadConfig({ HERMES_URL: stub.url, HERMES_DATA_DIR: dir, MIN_APP_VERSION: '0.1.0', HERMES_DASHBOARD_URL: DASH, HERMES_DASHBOARD_TOKEN: TOKEN });
    hermes = makeHermesDeps(config);
    db = openDb(':memory:');
    dash = fakeDashboard();
    app = await buildApp({ config, db, hermes, controlFetch: dash.fetch, collectorIntervalMs: 0 });
    await app.ready();
    auth = { ...pairedDevice(db), 'content-type': 'application/json' };
  });
  afterAll(async () => {
    hermes.gate.stop();
    await app.close();
    await stub.close();
    db.close();
    rmSync(dir, { recursive: true, force: true });
  });
  beforeEach(() => {
    dash.calls.length = 0;
    dash.state.voiceConfig = {};
    dash.state.sttAuto = null;
  });

  describe('POST /bots/{id}/files', () => {
    it('stages the file through the dashboard for that profile and answers with its path', async () => {
      const bytes = Buffer.from('%PDF-1.7 hello');
      const res = await app.inject({ method: 'POST', url: '/bots/research/files', headers: auth, payload: { name: 'report.pdf', data: bytes.toString('base64') } });
      expect(res.statusCode).toBe(201);
      expect(res.json()).toEqual({ path: '/opt/data/profiles/research/uploads/web-0a1b-report.pdf', name: 'report.pdf', size: bytes.length });
      const call = dash.calls.at(-1);
      expect(call).toMatchObject({ method: 'POST', path: '/api/chat/file-upload', profile: 'research' });
      expect(call?.file?.name).toBe('report.pdf');
      expect(call?.file?.bytes.equals(bytes)).toBe(true);
    });

    it('takes a file over the default body limit (up to 16 MiB)', async () => {
      const bytes = Buffer.alloc(3 * 1024 * 1024, 7);
      const res = await app.inject({ method: 'POST', url: '/bots/default/files', headers: auth, payload: { name: 'big.bin', data: bytes.toString('base64') } });
      expect(res.statusCode).toBe(201);
      expect(dash.calls.at(-1)?.file?.bytes.length).toBe(bytes.length);
    });

    it('refuses a file over 16 MiB (413 file_too_large), bad base64 and an unknown bot, without calling Hermes', async () => {
      const big = Buffer.alloc(16 * 1024 * 1024 + 3).toString('base64');
      const tooBig = await app.inject({ method: 'POST', url: '/bots/default/files', headers: auth, payload: { name: 'x', data: big } });
      expect(tooBig.statusCode).toBe(413);
      expect(tooBig.json()).toMatchObject({ code: 'file_too_large' });
      const bad = await app.inject({ method: 'POST', url: '/bots/default/files', headers: auth, payload: { name: 'x', data: 'not base64!' } });
      expect(bad.statusCode).toBe(400);
      expect(bad.json()).toMatchObject({ code: 'invalid_base64' });
      const nobot = await app.inject({ method: 'POST', url: '/bots/nobody/files', headers: auth, payload: { name: 'x', data: 'aGk=' } });
      expect(nobot.statusCode).toBe(404);
      expect(dash.calls).toHaveLength(0);
    });
  });

  describe('GET /bots/{id}/voice', () => {
    const voice = async (bot = 'default'): Promise<Record<string, unknown>> => {
      const res = await app.inject({ method: 'GET', url: `/bots/${bot}/voice`, headers: auth });
      expect(res.statusCode).toBe(200);
      return res.json();
    };

    it('says both directions work with a direct provider, and never passes its key on', async () => {
      dash.state.voiceConfig = {
        stt: { mode: 'direct', wire: 'openai-multipart', provider: 'groq', base_url: 'https://api.groq.com', api_key: 'gsk-secret-key-123456', model: 'whisper' },
        tts: { mode: 'relay', reason: "provider 'edge' has no client wire" },
      };
      const body = await voice('research');
      expect(body).toEqual({ speechToText: { available: true, reason: null }, readAloud: { available: true, reason: null } });
      expect(JSON.stringify(body)).not.toContain('gsk-');
      expect(dash.calls[0]).toMatchObject({ path: '/api/audio/voice-config', profile: 'research' });
    });

    it('speech to text off, or without a key', async () => {
      dash.state.voiceConfig = { stt: { mode: 'relay', reason: 'stt disabled' }, tts: { mode: 'relay', reason: 'no credentials' } };
      expect(await voice()).toEqual({ speechToText: { available: false, reason: 'off' }, readAloud: { available: false, reason: 'not_set_up' } });
      dash.state.voiceConfig = { stt: { mode: 'relay', reason: 'no credentials' }, tts: { mode: 'relay', reason: 'resolution error' } };
      expect(await voice()).toEqual({ speechToText: { available: false, reason: 'not_set_up' }, readAloud: { available: true, reason: 'unknown' } });
    });

    it('no provider at all (reported like a plugin provider): asks the STT toolset what an unset provider runs', async () => {
      dash.state.voiceConfig = { stt: { mode: 'relay', reason: 'command/plugin provider' }, tts: { mode: 'relay', reason: 'x' } };
      dash.state.sttAuto = 'none';
      expect((await voice()).speechToText).toEqual({ available: false, reason: 'not_set_up' });
      expect(dash.calls.map((c) => c.path)).toContain('/api/tools/toolsets/stt/config');
      // A real plugin provider (an explicit pick: no auto provider) works.
      dash.state.sttAuto = null;
      expect((await voice()).speechToText).toEqual({ available: true, reason: null });
      // A local provider relays: it works.
      dash.state.voiceConfig = { stt: { mode: 'relay', reason: 'local provider' }, tts: {} };
      expect((await voice()).speechToText).toEqual({ available: true, reason: null });
    });
  });

  describe('POST /bots/{id}/voice/transcribe and /speak', () => {
    it('sends the recording to Hermes as a data URL for the profile and answers with the text', async () => {
      dash.state.transcript = '  remind me at five  ';
      const audio = Buffer.from('fake m4a bytes');
      const res = await app.inject({ method: 'POST', url: '/bots/research/voice/transcribe', headers: auth, payload: { audio: audio.toString('base64'), mimeType: 'audio/mp4' } });
      expect(res.statusCode).toBe(200);
      expect(res.json()).toEqual({ text: 'remind me at five' });
      expect(dash.calls.at(-1)).toMatchObject({
        path: '/api/audio/transcribe',
        profile: 'research',
        body: { data_url: `data:audio/mp4;base64,${audio.toString('base64')}`, mime_type: 'audio/mp4' },
      });
    });

    it('refuses something that is not audio, and a recording over 10 MB', async () => {
      const notAudio = await app.inject({ method: 'POST', url: '/bots/default/voice/transcribe', headers: auth, payload: { audio: 'aGk=', mimeType: 'text/plain' } });
      expect(notAudio.statusCode).toBe(400);
      const big = await app.inject({ method: 'POST', url: '/bots/default/voice/transcribe', headers: auth, payload: { audio: Buffer.alloc(10 * 1024 * 1024 + 1).toString('base64'), mimeType: 'audio/wav' } });
      expect(big.statusCode).toBe(413);
      expect(big.json()).toMatchObject({ code: 'audio_too_large' });
      expect(dash.calls).toHaveLength(0);
    });

    it("reads text aloud: Hermes's data URL becomes base64 and its type", async () => {
      dash.state.speak = { status: 200, body: { ok: true, data_url: 'data:audio/mpeg;base64,SUQz', mime_type: 'audio/mpeg', provider: 'edge' } };
      const res = await app.inject({ method: 'POST', url: '/bots/default/voice/speak', headers: auth, payload: { text: 'Hello there' } });
      expect(res.statusCode).toBe(200);
      expect(res.json()).toEqual({ audio: 'SUQz', mimeType: 'audio/mpeg' });
      expect(dash.calls.at(-1)).toMatchObject({ path: '/api/audio/speak', profile: 'default', body: { text: 'Hello there' } });
    });

    it("passes Hermes's reason on when it cannot speak (no provider)", async () => {
      dash.state.speak = { status: 400, body: { detail: 'No TTS provider is configured' } };
      const res = await app.inject({ method: 'POST', url: '/bots/default/voice/speak', headers: auth, payload: { text: 'Hi' } });
      expect(res.statusCode).toBe(400);
      expect(res.json()).toMatchObject({ code: 'hermes_rejected', detail: 'No TTS provider is configured' });
    });
  });
});
