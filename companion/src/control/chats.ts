import type { Db } from '../db/db.ts';
import { DEFAULT_BOT_ID } from '../hermes/profiles.ts';
import { HttpProblem } from '../http/errors.ts';
import { gateway, requireBot, type ControlDeps } from './deps.ts';
import { arr, isoOf, num, obj, str, type Obj } from './json.ts';
import { profileModels } from './models.ts';

/**
 * A bot's chats beyond the app's own: its conversations on other surfaces
 * (Telegram, Slack, the CLI, scheduled runs, ...), and the model and
 * reasoning effort the user picked for one chat.
 */

// ── Conversations from other places ─────────────────────────────────────────

/** Sessions the app makes (and lists as its own chats) come from the API server. */
const APP_SOURCES = ['api_server'];

export interface OtherSession {
  id: string;
  source: string;
  title: string | null;
  preview: string | null;
  lastActive: string | null;
  messageCount: number;
}

/**
 * The bot's conversations that did not start in the app, most recently
 * active first: Hermes's dashboard session list for the bot's profile,
 * without the API server's sessions, empty ones and archived ones.
 */
export async function listOtherSessions(
  d: ControlDeps,
  botId: string,
  page: { limit: number; offset: number },
): Promise<{ sessions: OtherSession[]; hasMore: boolean }> {
  requireBot(d, botId);
  const res = obj(
    await d.dashboard.get('/api/profiles/sessions', {
      profile: botId,
      query: {
        archived: 'exclude',
        exclude_sources: APP_SOURCES.join(','),
        min_messages: 1,
        order: 'recent',
        limit: page.limit,
        offset: page.offset,
      },
    }),
  );
  const sessions: OtherSession[] = [];
  for (const raw of arr(res.sessions)) {
    const s = obj(raw);
    const id = str(s.id) ?? str(s.session_id);
    const source = str(s.source) ?? 'unknown';
    // Pinned sessions are back-filled past the window, whatever their source.
    if (id === null || APP_SOURCES.includes(source)) continue;
    sessions.push({
      id,
      source,
      title: nonEmpty(str(s.title)),
      preview: nonEmpty(str(s.preview)),
      lastActive: isoOf(s.last_active ?? s.started_at),
      messageCount: num(s.message_count) ?? 0,
    });
  }
  const total = num(res.total);
  return { sessions, hasMore: total !== null && page.offset + page.limit < total };
}

const nonEmpty = (s: string | null): string | null => (s === null || s.trim() === '' ? null : s.trim());

// ── Per-chat model and reasoning effort ─────────────────────────────────────

/** Reasoning efforts Hermes accepts (`_REASONING_EFFORTS`). */
export const REASONING_EFFORTS = ['none', 'minimal', 'low', 'medium', 'high', 'xhigh', 'max', 'ultra'] as const;
/** What a model that declares no levels of its own is offered. */
const DEFAULT_EFFORTS = ['low', 'medium', 'high', 'xhigh'];

export interface ChatSettingsRow {
  provider: string | null;
  model: string | null;
  reasoningEffort: string | null;
  locked: boolean;
}

/** The stored choice for one chat; all null when the user picked nothing. */
export function chatSettingsOf(db: Db, botId: string, sessionId: string): ChatSettingsRow {
  const row = db
    .prepare(`SELECT provider, model, reasoning_effort, locked FROM chat_settings WHERE bot_id = ? AND session_id = ?`)
    .get(botId, sessionId) as { provider: string | null; model: string | null; reasoning_effort: string | null; locked: number } | undefined;
  return {
    provider: row?.provider ?? null,
    model: row?.model ?? null,
    reasoningEffort: row?.reasoning_effort ?? null,
    locked: row?.locked === 1,
  };
}

export interface ChatSettingsUpdate {
  /** `''` puts the chat back on the bot's model. */
  model?: string;
  provider?: string;
  /** `''` puts the chat back on the bot's effort. */
  reasoningEffort?: string;
}

async function botModel(d: ControlDeps, botId: string): Promise<{ provider: string; model: string }> {
  const models = await profileModels(d);
  const own = models.get(botId);
  if (own !== undefined && own.model !== '') return own;
  return models.get(DEFAULT_BOT_ID) ?? { provider: '', model: '' };
}

/** What Hermes says the model takes: whether it reasons, and which efforts. */
export function effortsFor(options: unknown, provider: string, model: string): { reasoning: boolean; efforts: string[] } {
  const rows = arr(obj(options).providers).map(obj);
  const row = rows.find((r) => str(r.slug) === provider && obj(r.capabilities)[model] !== undefined) ?? rows.find((r) => obj(r.capabilities)[model] !== undefined);
  const caps: Obj = row === undefined ? {} : obj(obj(row.capabilities)[model]);
  // Hermes: reasoning defaults to true when the catalog is silent.
  const reasoning = caps.reasoning !== false;
  if (!reasoning) return { reasoning: false, efforts: [] };
  const declared = arr(caps.reasoning_efforts).filter((e): e is string => typeof e === 'string' && (REASONING_EFFORTS as readonly string[]).includes(e) && e !== 'none');
  const levels = declared.length > 0 ? declared : DEFAULT_EFFORTS;
  return { reasoning: true, efforts: [...(caps.can_disable_reasoning === false ? [] : ['none']), ...levels] };
}

export async function getChatSettings(d: ControlDeps, botId: string, sessionId: string): Promise<Record<string, unknown>> {
  requireBot(d, botId);
  const row = chatSettingsOf(d.db, botId, sessionId);
  const bot = await botModel(d, botId);
  let caps: { reasoning: boolean; efforts: string[] } = { reasoning: true, efforts: ['none', ...DEFAULT_EFFORTS] };
  try {
    const options = await d.dashboard.get('/api/model/options', { profile: botId });
    caps = row.model === null ? effortsFor(options, bot.provider, bot.model) : effortsFor(options, row.provider ?? '', row.model);
  } catch (err) {
    // Without the catalog the usual levels are offered; Hermes ignores what a model cannot use.
    if (!(err instanceof HttpProblem)) throw err;
  }
  return {
    model: row.model,
    provider: row.model === null ? null : row.provider,
    reasoningEffort: row.reasoningEffort,
    bot,
    reasoning: caps.reasoning,
    efforts: caps.efforts,
  };
}

/**
 * Saves the chat's model and effort. A chosen model is locked on the Hermes
 * session (`POST /api/sessions/{sid}/model`): once a session has run a turn,
 * Hermes keeps its first model ahead of anything a request asks for, and only
 * a lock moves it. Hermes cannot lift a lock, so a locked chat put back on
 * the bot's model is locked to the bot's model of now.
 */
export async function putChatSettings(d: ControlDeps, botId: string, sessionId: string, input: ChatSettingsUpdate): Promise<Record<string, unknown>> {
  requireBot(d, botId);
  const current = chatSettingsOf(d.db, botId, sessionId);
  const next = { ...current };
  if (input.model !== undefined) {
    const model = input.model.trim();
    if (model === '') {
      next.model = null;
      next.provider = null;
    } else {
      next.model = model;
      next.provider = (input.provider ?? '').trim() || null;
    }
  }
  if (input.reasoningEffort !== undefined) {
    const effort = input.reasoningEffort.trim().toLowerCase();
    if (effort !== '' && !(REASONING_EFFORTS as readonly string[]).includes(effort)) {
      throw new HttpProblem(400, 'validation_failed', `reasoningEffort must be one of ${REASONING_EFFORTS.join(', ')}`);
    }
    next.reasoningEffort = effort === '' ? null : effort;
  }

  if (next.model !== null || current.locked) {
    const target = next.model !== null ? { provider: next.provider ?? '', model: next.model } : await botModel(d, botId);
    if (target.model === '') throw new HttpProblem(409, 'no_default_model', 'the bot has no model to go back to');
    await gateway(d, botId, 'POST', `/api/sessions/${encodeURIComponent(sessionId)}/model`, {
      model: target.model,
      ...(target.provider === '' ? {} : { provider: target.provider }),
      model_options: next.reasoningEffort === null ? {} : { reasoning_effort: next.reasoningEffort },
    });
    next.locked = true;
  }

  d.db
    .prepare(
      `INSERT INTO chat_settings (bot_id, session_id, provider, model, reasoning_effort, locked, updated_at)
       VALUES (?, ?, ?, ?, ?, ?, ?)
       ON CONFLICT (bot_id, session_id) DO UPDATE SET
         provider = excluded.provider, model = excluded.model, reasoning_effort = excluded.reasoning_effort,
         locked = excluded.locked, updated_at = excluded.updated_at`,
    )
    .run(botId, sessionId, next.provider, next.model, next.reasoningEffort, next.locked ? 1 : 0, d.now());
  return getChatSettings(d, botId, sessionId);
}

/**
 * Adds a chat's choice to a turn's request body (fields the body already has
 * win): the reasoning effort always; under POST v1/runs, which takes a
 * request's model as it is, the model too. A chat/stream turn's model is the
 * session's lock.
 */
export function applyChatSettings(db: Db, botId: string, sessionId: string, body: unknown, opts: { model: boolean }): void {
  if (typeof body !== 'object' || body === null || Array.isArray(body)) return;
  const b = body as Obj;
  const row = chatSettingsOf(db, botId, sessionId);
  if (row.reasoningEffort !== null && b.model_options === undefined) {
    b.model_options = { reasoning_effort: row.reasoningEffort };
  }
  if (opts.model && row.model !== null && b.model === undefined) {
    b.model = row.model;
    if (row.provider !== null && b.provider === undefined) b.provider = row.provider;
  }
}
