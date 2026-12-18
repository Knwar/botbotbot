import { HttpProblem } from '../http/errors.ts';
import { requireBot, type ControlDeps } from './deps.ts';
import { decodeBase64 } from './uploads.ts';
import { obj, str } from './json.ts';

/**
 * Voice for the app: speech to text for the composer, and Read aloud. Both
 * go through Hermes's dashboard (`/api/audio/*`, profile-scoped), so they use
 * the providers and keys the bot's profile has: the phone never sees a key.
 */

/** Recordings the app may send (Hermes itself takes up to 25 MB). */
export const AUDIO_MAX_BYTES = 10 * 1024 * 1024;

const SLOW_MS = 120_000;

export interface VoiceDirection {
  available: boolean;
  reason: 'off' | 'not_set_up' | 'unknown' | null;
}

const ready: VoiceDirection = { available: true, reason: null };

/**
 * One direction of Hermes's voice-config answer, without its keys. `direct`
 * means a cloud provider with a key; `relay` means the machine transcribes or
 * speaks itself, and its `reason` says why, which is all that tells "not set
 * up" apart: `stt disabled`, `no credentials`, or, for speech to text with no
 * provider at all, `command/plugin provider` (also what a real plugin gets),
 * which `auto` (what an unset provider resolves to) decides.
 */
async function direction(raw: unknown, auto: () => Promise<string | null>): Promise<VoiceDirection> {
  const o = obj(raw);
  if (str(o.mode) === 'direct') return ready;
  const reason = str(o.reason) ?? '';
  if (reason === 'stt disabled') return { available: false, reason: 'off' };
  if (reason === 'no credentials' || reason.startsWith('no deepinfra')) return { available: false, reason: 'not_set_up' };
  if (reason === 'command/plugin provider' || reason === 'voice.client_direct disabled') {
    const resolved = await auto();
    if (resolved === 'none') return { available: false, reason: 'not_set_up' };
    if (resolved === 'disabled') return { available: false, reason: 'off' };
  }
  if (reason === 'resolution error') return { available: true, reason: 'unknown' };
  return ready;
}

export async function getVoice(d: ControlDeps, botId: string): Promise<{ speechToText: VoiceDirection; readAloud: VoiceDirection }> {
  requireBot(d, botId);
  const cfg = obj(await d.dashboard.get('/api/audio/voice-config', { profile: botId }));
  // The STT toolset names what an unset stt.provider runs now: `none` when nothing can,
  // `disabled` when speech to text is off, null for an explicit pick.
  const sttAuto = async (): Promise<string | null> => {
    try {
      return str(obj(await d.dashboard.get('/api/tools/toolsets/stt/config', { profile: botId })).stt_auto_provider);
    } catch {
      return null;
    }
  };
  const [speechToText, readAloud] = await Promise.all([direction(cfg.stt, sttAuto), direction(cfg.tts, () => Promise.resolve(null))]);
  return { speechToText, readAloud };
}

export async function transcribe(d: ControlDeps, botId: string, input: { audio: string; mimeType: string }): Promise<{ text: string }> {
  requireBot(d, botId);
  const bytes = decodeBase64(input.audio, 'the recording');
  if (bytes.length === 0) throw new HttpProblem(400, 'audio_empty', 'the recording is empty');
  if (bytes.length > AUDIO_MAX_BYTES) {
    throw new HttpProblem(413, 'audio_too_large', `Recordings over ${String(AUDIO_MAX_BYTES / 1024 / 1024)} MB cannot be transcribed`);
  }
  const res = obj(
    await d.dashboard.post('/api/audio/transcribe', {
      profile: botId,
      body: { data_url: `data:${input.mimeType};base64,${bytes.toString('base64')}`, mime_type: input.mimeType },
      timeoutMs: SLOW_MS,
    }),
  );
  return { text: (str(res.transcript) ?? '').trim() };
}

const DATA_URL = /^data:([^;,]+)(?:;[^,]*)?;base64,(.*)$/s;

export async function speak(d: ControlDeps, botId: string, text: string): Promise<{ audio: string; mimeType: string }> {
  requireBot(d, botId);
  const res = obj(await d.dashboard.post('/api/audio/speak', { profile: botId, body: { text }, timeoutMs: SLOW_MS }));
  const m = DATA_URL.exec(str(res.data_url) ?? '');
  if (m === null) throw new HttpProblem(502, 'hermes_bad_response', 'Hermes sent no audio');
  return { audio: m[2] ?? '', mimeType: str(res.mime_type) ?? m[1] ?? 'audio/mpeg' };
}
