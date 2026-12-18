import type { Logger } from 'pino';
import type { AppearanceStore } from '../appearance/store.ts';
import type { Db } from '../db/db.ts';
import type { EventBus } from '../events/bus.ts';
import { HttpProblem } from '../http/errors.ts';
import { DEFAULT_BOT_ID, type ProfileStore } from '../hermes/profiles.ts';
import type { BotMessage, MessageStore } from '../messages/store.ts';
import type { PushService } from '../push/service.ts';
import { hermesDetail, type DashboardClient } from './dashboard.ts';
import type { DashboardSocket } from './socket.ts';
import type { HermesMode } from '../config.ts';
import type { Consents } from '../hermes/consents.ts';
import type { RemoteProfiles } from '../hermes/remote-profiles.ts';

/** What the management routes share. */
export interface ControlDeps {
  db: Db;
  dashboard: DashboardClient;
  socket: DashboardSocket;
  profiles: ProfileStore;
  hermesUrl: string;
  hermesDataDir: string;
  /** The model settings the hermes container gets from Compose; new profiles need them in their own .env. */
  hermesEnv: Record<string, string>;
  /** The companion's https URL as phones reach it (MCP sign-in callbacks); null or absent when unset. */
  publicUrl?: string | null;
  /** The machine's name as the app shows it (the tailnet host name). */
  machineName: string;
  /** HERMES_DATA_DIR's path inside the hermes container (for `MEDIA:` paths). */
  hermesContainerHome: string;
  /** WEBHOOK_PUBLIC_URL: where outside services reach Hermes's webhook listener; null or absent when unset. */
  webhookPublicUrl?: string | null;
  /** bundled: Hermes's folder is mounted; remote: an existing Hermes, through its API only. */
  mode: HermesMode;
  /** Remote mode: the profiles read over Hermes's API (keys, reveals). */
  remote?: RemoteProfiles | undefined;
  /** What the user allowed the companion to change on an existing Hermes. */
  consents: Consents;
  messages: MessageStore;
  /** Bots' pictures and backgrounds, and their photos. */
  appearance: AppearanceStore;
  onBotMessage: (m: BotMessage) => void;
  push: Pick<PushService, 'notifyTask' | 'notifyPairing'>;
  bus: Pick<EventBus, 'publish'>;
  now: () => number;
  log?: Pick<Logger, 'info' | 'warn'> | undefined;
  fetch?: typeof fetch;
}

/** A model name as config.yaml writes it, with `${VAR}` filled in from what Compose gives Hermes. */
export function expandEnv(d: Pick<ControlDeps, 'hermesEnv'>, value: string): string {
  return value.replace(/\$\{([A-Za-z_][A-Za-z0-9_]*)\}/g, (all, name: string) => d.hermesEnv[name] ?? all);
}

/** A known bot, or 404 bot_not_found. */
export function requireBot(d: Pick<ControlDeps, 'profiles'>, botId: string): void {
  if (d.profiles.profile(botId) === undefined) throw new HttpProblem(404, 'bot_not_found', 'no bot with this ID');
}

export const isDefault = (botId: string): boolean => botId === DEFAULT_BOT_ID;

/**
 * A JSON call to the bot's gateway API (`/p/<bot>` with its API_SERVER_KEY),
 * for what only the gateway does: run a job now, Bot Chat sessions, toolsets.
 */
export async function gateway<T = unknown>(d: Pick<ControlDeps, 'profiles' | 'hermesUrl' | 'fetch'>, botId: string, method: string, path: string, body?: unknown): Promise<T> {
  const p = d.profiles.profile(botId);
  if (p === undefined) throw new HttpProblem(404, 'bot_not_found', 'no bot with this ID');
  if (p.key === null) throw new HttpProblem(503, 'bot_key_missing', 'the companion cannot read this bot\'s key yet', { retryAfter: 5 });
  let res: Response;
  try {
    res = await (d.fetch ?? fetch)(`${d.hermesUrl}${p.prefix}${path}`, {
      method,
      headers: { authorization: `Bearer ${p.key}`, accept: 'application/json', ...(body === undefined ? {} : { 'content-type': 'application/json' }) },
      ...(body === undefined ? {} : { body: JSON.stringify(body) }),
      signal: AbortSignal.timeout(20_000),
    });
  } catch (err) {
    throw new HttpProblem(502, 'hermes_unavailable', 'Hermes cannot be reached', { cause: err, retryAfter: 10 });
  }
  const text = await res.text();
  let json: unknown;
  try {
    json = text === '' ? null : JSON.parse(text);
  } catch {
    json = text;
  }
  if (res.ok) return json as T;
  const detail = hermesDetail(json);
  if (res.status === 404) throw new HttpProblem(404, 'hermes_not_found', detail ?? 'Hermes has no such item');
  if (res.status === 409) throw new HttpProblem(409, 'hermes_conflict', detail ?? 'Hermes refused: the item is busy');
  if (res.status === 503) throw new HttpProblem(503, 'hermes_busy', detail ?? 'Hermes is busy; try again', { retryAfter: 5 });
  if (res.status >= 400 && res.status < 500) throw new HttpProblem(400, 'hermes_rejected', detail ?? 'Hermes refused the request');
  throw new HttpProblem(502, 'hermes_error', detail ?? `Hermes answered ${String(res.status)}`);
}
