import { HttpProblem } from '../http/errors.ts';
import { hermesDetail } from './dashboard.ts';
import { requireBot, type ControlDeps } from './deps.ts';
import { arr, bool, obj, str, type Obj } from './json.ts';

/**
 * A bot's messaging platforms (Telegram, Discord, WhatsApp, ...): Hermes's
 * Channels page, per profile (`/api/messaging/*?profile=<bot>`). Each bot is a
 * profile, so each has its own connections (its own Telegram bot token).
 *
 * Secrets never reach the phone: a field says whether it is set, and only
 * allowlists (comma-separated IDs, which Hermes itself returns in clear) carry
 * their value. A field left out of an update keeps what it has.
 */

/** Platforms the companion and Hermes use themselves (the bots' API, webhooks, the relay): not listed, not editable. */
export const INTERNAL_PLATFORMS: ReadonlySet<string> = new Set(['api_server', 'webhook', 'msgraph_webhook', 'relay', 'local']);

const PLATFORM_ID = /^[a-z0-9][a-z0-9_]{0,63}$/;
const ENV_KEY = /^[A-Z][A-Z0-9_]{0,99}$/;
const CATALOG_NAME = /^[A-Za-z0-9][A-Za-z0-9._-]{0,99}$/;
const SETUP_ID = /^[A-Za-z0-9_-]{1,128}$/;
const MAX_VALUE = 4000;

/** Hermes's words, with anything that looks like a token cut. */
const redact = (s: string | null): string | null => (s === null ? null : (hermesDetail(s) ?? null));

function checkPlatform(id: string): void {
  if (!PLATFORM_ID.test(id) || INTERNAL_PLATFORMS.has(id)) throw new HttpProblem(404, 'platform_not_found', 'no messaging platform with this ID');
}

function fieldJson(f: Obj): Record<string, unknown> | null {
  const key = str(f.key);
  if (key === null) return null;
  const secret = bool(f.is_password);
  const list = !secret && bool(f.is_list);
  return {
    key,
    label: str(f.prompt) ?? key,
    description: str(f.description) ?? '',
    help: str(f.help) ?? '',
    url: str(f.url),
    required: bool(f.required),
    secret,
    list,
    advanced: bool(f.advanced),
    set: bool(f.is_set),
    // Allowlists only: Hermes returns them in clear for editing. Everything else stays on the machine.
    value: list ? (str(f.value) ?? '') : null,
  };
}

function platformJson(p: Obj): Record<string, unknown> | null {
  const id = str(p.id);
  if (id === null || INTERNAL_PLATFORMS.has(id)) return null;
  const docs = str(p.docs_url);
  const whatsapp = obj(p.whatsapp_setup);
  const mode = str(whatsapp.mode) ?? '';
  return {
    id,
    name: str(p.name) ?? id,
    description: str(p.description) ?? '',
    docsUrl: docs === null || docs === '' ? null : docs,
    enabled: bool(p.enabled),
    configured: bool(p.configured),
    state: str(p.state) ?? 'unknown',
    errorMessage: redact(str(p.error_message)),
    gatewayRunning: bool(p.gateway_running),
    fields: arr(p.env_vars).map((f) => fieldJson(obj(f))).filter((f) => f !== null),
    whatsappMode: id === 'whatsapp' && mode !== '' ? mode : null,
  };
}

function catalogJson(c: Obj): Record<string, unknown> | null {
  const name = str(c.name);
  if (name === null) return null;
  const blocked = str(c.blocked) ?? '';
  return {
    name,
    title: str(c.title) ?? name,
    summary: str(c.summary) ?? '',
    badge: str(c.badge),
    blockedReason: blocked === '' ? null : (str(c.blocked_reason) ?? blocked),
  };
}

async function platformsOf(d: ControlDeps, botId: string): Promise<Obj> {
  return obj(await d.dashboard.get('/api/messaging/platforms', { profile: botId, timeoutMs: 30_000 }));
}

/** `GET /bots/{id}/messaging`: every platform Hermes knows for the bot, and the catalog ones it could add. */
export async function getMessaging(d: ControlDeps, botId: string): Promise<Record<string, unknown>> {
  requireBot(d, botId);
  const res = await platformsOf(d, botId);
  const platforms = arr(res.platforms).map((p) => platformJson(obj(p))).filter((p) => p !== null);
  return {
    gatewayRunning: arr(res.platforms).some((p) => bool(obj(p).gateway_running)),
    platforms,
    available: arr(res.available).map((c) => catalogJson(obj(c))).filter((c) => c !== null),
  };
}

export interface PlatformUpdate {
  enabled?: boolean;
  values?: Record<string, string>;
  clear?: string[];
}

/**
 * What a save asks of the user afterwards. Hermes tries to apply a save to the
 * running gateway itself (`live.applied`); when it could not, only a gateway
 * restart does. A platform still missing credentials needs setup, not a restart.
 */
function savedJson(res: Obj): Record<string, unknown> {
  const live = obj(res.live);
  const applied = res.live === undefined ? bool(res.hot_served) : bool(live.applied);
  const state = str(live.state);
  return { restartNeeded: !applied && state !== 'not_configured', state, detail: redact(str(live.detail)) };
}

function checkKey(key: string): void {
  if (!ENV_KEY.test(key)) throw new HttpProblem(400, 'validation_failed', `not a setting name: ${key.slice(0, 40)}`);
}

/** `PUT /bots/{id}/messaging/{platform}`: turn it on or off, set fields, clear fields. */
export async function updatePlatform(d: ControlDeps, botId: string, platformId: string, input: PlatformUpdate): Promise<Record<string, unknown>> {
  requireBot(d, botId);
  checkPlatform(platformId);
  const env: Record<string, string> = {};
  for (const [key, value] of Object.entries(input.values ?? {})) {
    checkKey(key);
    if (value.length > MAX_VALUE) throw new HttpProblem(400, 'validation_failed', `${key} is too long`);
    // Empty means "keep what is there" (Hermes skips it too); clearing goes through `clear`.
    if (value.trim() !== '') env[key] = value.trim();
  }
  const clear = input.clear ?? [];
  clear.forEach(checkKey);
  const body: Obj = { env, clear_env: clear, profile: botId };
  if (input.enabled !== undefined) body.enabled = input.enabled;
  const res = obj(await d.dashboard.put(`/api/messaging/platforms/${platformId}`, { profile: botId, body, timeoutMs: 45_000 }));
  return savedJson(res);
}

/** `DELETE /bots/{id}/messaging/{platform}`: off, and every saved setting cleared. */
export async function removePlatform(d: ControlDeps, botId: string, platformId: string): Promise<Record<string, unknown>> {
  requireBot(d, botId);
  checkPlatform(platformId);
  const res = await platformsOf(d, botId);
  const p = arr(res.platforms).map(obj).find((x) => str(x.id) === platformId);
  if (p === undefined) throw new HttpProblem(404, 'platform_not_found', 'no messaging platform with this ID');
  const clear = arr(p.env_vars).map(obj).filter((f) => bool(f.is_set)).map((f) => str(f.key)).filter((k) => k !== null);
  const saved = obj(await d.dashboard.put(`/api/messaging/platforms/${platformId}`, { profile: botId, body: { enabled: false, env: {}, clear_env: clear, profile: botId }, timeoutMs: 45_000 }));
  return savedJson(saved);
}

/** `POST /bots/{id}/messaging/{platform}/test`: Hermes's own verdict on the connection and who can reach the bot. */
export async function testPlatform(d: ControlDeps, botId: string, platformId: string): Promise<Record<string, unknown>> {
  requireBot(d, botId);
  checkPlatform(platformId);
  const res = obj(await d.dashboard.post(`/api/messaging/platforms/${platformId}/test`, { profile: botId, timeoutMs: 30_000 }));
  return { ok: bool(res.ok), state: str(res.state), message: redact(str(res.message)) ?? '', posture: str(res.auth_posture) };
}

/** `POST /bots/{id}/messaging/catalog/{name}/install`: add a platform from Hermes's catalog to this bot. */
export async function installCatalog(d: ControlDeps, botId: string, name: string): Promise<Record<string, unknown>> {
  requireBot(d, botId);
  if (!CATALOG_NAME.test(name)) throw new HttpProblem(400, 'validation_failed', 'not a catalog name');
  const res = obj(await d.dashboard.post(`/api/messaging/catalog/${encodeURIComponent(name)}/install`, { profile: botId, body: { profile: botId }, timeoutMs: 180_000 }));
  return {
    ok: bool(res.ok),
    platforms: arr(res.platforms).map(str).filter((p): p is string => p !== null && !INTERNAL_PLATFORMS.has(p)),
    error: redact(str(res.error)),
  };
}

export type SetupKind = 'telegram' | 'whatsapp';

/**
 * Guided setups (Telegram's QR flow, WhatsApp's QR pairing). Hermes keys them
 * by its own pairing ID, across profiles; the companion remembers which bot
 * started each, so a phone can only follow or finish its bot's own.
 */
export class SetupOwners {
  private readonly owners = new Map<string, { botId: string; kind: SetupKind }>();

  add(setupId: string, botId: string, kind: SetupKind): void {
    this.owners.set(setupId, { botId, kind });
    while (this.owners.size > 64) {
      const first = this.owners.keys().next().value;
      if (first === undefined) break;
      this.owners.delete(first);
    }
  }

  check(setupId: string, botId: string, kind: SetupKind): void {
    const o = SETUP_ID.test(setupId) ? this.owners.get(setupId) : undefined;
    if (o?.botId !== botId || o.kind !== kind) throw new HttpProblem(404, 'setup_not_found', 'no such setup for this bot; start again');
  }

  drop(setupId: string): void {
    this.owners.delete(setupId);
  }
}

const gone = (err: unknown): boolean => err instanceof HttpProblem && err.status === 410;

export async function startTelegram(d: ControlDeps, owners: SetupOwners, botId: string, botName: string | undefined): Promise<Record<string, unknown>> {
  requireBot(d, botId);
  const name = (botName ?? '').trim().slice(0, 64);
  const res = obj(await d.dashboard.post('/api/messaging/telegram/onboarding/start', { profile: botId, body: name === '' ? {} : { bot_name: name }, timeoutMs: 30_000 }));
  const setupId = str(res.pairing_id);
  if (setupId === null || !SETUP_ID.test(setupId)) throw new HttpProblem(502, 'hermes_error', 'Hermes did not start the Telegram setup');
  owners.add(setupId, botId, 'telegram');
  const suggested = str(res.suggested_username) ?? '';
  return {
    setupId,
    deepLink: str(res.deep_link) ?? '',
    qrPayload: str(res.qr_payload) ?? str(res.deep_link) ?? '',
    suggestedUsername: suggested === '' ? null : suggested,
    expiresAt: str(res.expires_at),
  };
}

export async function telegramStatus(d: ControlDeps, owners: SetupOwners, botId: string, setupId: string): Promise<Record<string, unknown>> {
  owners.check(setupId, botId, 'telegram');
  let res: Obj;
  try {
    res = obj(await d.dashboard.get(`/api/messaging/telegram/onboarding/${setupId}`, { profile: botId, timeoutMs: 30_000 }));
  } catch (err) {
    if (!gone(err)) throw err;
    owners.drop(setupId);
    return { status: 'expired', botUsername: null, ownerUserId: null, expiresAt: null };
  }
  const status = str(res.status) === 'ready' ? 'ready' : 'waiting';
  return { status, botUsername: str(res.bot_username), ownerUserId: str(res.owner_user_id), expiresAt: str(res.expires_at) };
}

export async function applyTelegram(d: ControlDeps, owners: SetupOwners, botId: string, setupId: string, allowedUserIds: string[]): Promise<Record<string, unknown>> {
  owners.check(setupId, botId, 'telegram');
  const ids = [...new Set(allowedUserIds.map((x) => x.trim()).filter((x) => x !== ''))];
  if (ids.length === 0 || ids.some((x) => !/^\d{1,20}$/.test(x))) throw new HttpProblem(400, 'validation_failed', 'Telegram user IDs are numbers; add at least one');
  const res = obj(await d.dashboard.post(`/api/messaging/telegram/onboarding/${setupId}/apply`, { profile: botId, body: { allowed_user_ids: ids, profile: botId }, timeoutMs: 45_000 }));
  owners.drop(setupId);
  return { restartNeeded: bool(res.needs_restart), botUsername: str(res.bot_username) };
}

export async function cancelSetup(d: ControlDeps, owners: SetupOwners, botId: string, kind: SetupKind, setupId: string): Promise<void> {
  owners.check(setupId, botId, kind);
  await d.dashboard.delete(`/api/messaging/${kind}/onboarding/${setupId}`, { profile: botId });
  owners.drop(setupId);
}

function whatsappJson(res: Obj): Record<string, unknown> {
  return {
    setupId: str(res.pairing_id) ?? '',
    status: str(res.status) ?? 'starting',
    qrPayload: str(res.qr_payload),
    expiresAt: str(res.expires_at),
    mode: str(res.mode),
    accountName: str(res.account_name),
    accountPhone: str(res.account_phone),
    error: redact(str(res.error)),
  };
}

export interface WhatsAppStart {
  mode?: 'bot' | 'self-chat';
  allowedUsers?: string;
  reset?: boolean;
}

export async function startWhatsApp(d: ControlDeps, owners: SetupOwners, botId: string, input: WhatsAppStart): Promise<Record<string, unknown>> {
  requireBot(d, botId);
  const res = obj(
    await d.dashboard.post('/api/messaging/whatsapp/onboarding/start', {
      profile: botId,
      body: { mode: input.mode ?? 'bot', allowed_users: input.allowedUsers ?? '', profile: botId, reset_session: input.reset === true },
      timeoutMs: 45_000,
    }),
  );
  const out = whatsappJson(res);
  const setupId = String(out.setupId);
  if (!SETUP_ID.test(setupId)) throw new HttpProblem(502, 'hermes_error', 'Hermes did not start the WhatsApp setup');
  owners.add(setupId, botId, 'whatsapp');
  return out;
}

export async function whatsappStatus(d: ControlDeps, owners: SetupOwners, botId: string, setupId: string): Promise<Record<string, unknown>> {
  owners.check(setupId, botId, 'whatsapp');
  try {
    return whatsappJson(obj(await d.dashboard.get(`/api/messaging/whatsapp/onboarding/${setupId}`, { profile: botId })));
  } catch (err) {
    if (!gone(err)) throw err;
    owners.drop(setupId);
    return { setupId, status: 'expired', qrPayload: null, expiresAt: null, mode: null, accountName: null, accountPhone: null, error: null };
  }
}

export async function applyWhatsApp(d: ControlDeps, owners: SetupOwners, botId: string, setupId: string, input: { mode?: 'bot' | 'self-chat'; allowedUsers?: string }): Promise<Record<string, unknown>> {
  owners.check(setupId, botId, 'whatsapp');
  const body: Obj = { profile: botId };
  if (input.mode !== undefined) body.mode = input.mode;
  if (input.allowedUsers !== undefined) body.allowed_users = input.allowedUsers;
  const res = obj(await d.dashboard.post(`/api/messaging/whatsapp/onboarding/${setupId}/apply`, { profile: botId, body, timeoutMs: 45_000 }));
  owners.drop(setupId);
  return { restartNeeded: bool(res.needs_restart), botUsername: null };
}
