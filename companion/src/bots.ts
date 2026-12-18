import { createHash } from 'node:crypto';
import { AppearanceStore, type BotAppearance } from './appearance/store.ts';
import type { Db } from './db/db.ts';
import { DEFAULT_BOT_ID, type Profile } from './hermes/profiles.ts';

/** A bot as the app sees it (`Bot` in companion.v1.yaml). */
export interface Bot {
  id: string;
  displayName: string;
  color: string;
  avatar: string | null;
  profile: string;
  /** The short line under the name ("Research analyst"); null when unset. */
  role: string | null;
  hidden: boolean;
  /** Its picture and backgrounds (appearance/store.ts). */
  appearance: BotAppearance;
}

/** Default bot colours (the app's bot swatches); `default` takes the first. */
export const BOT_COLORS = ['#E6D04A', '#7FB2F0', '#F0A04B', '#B79CF2', '#6FCF8E'] as const;

export function defaultDisplayName(botId: string): string {
  if (botId === DEFAULT_BOT_ID) return 'Hermes';
  const words = botId.split(/[-_]+/).filter(Boolean);
  return words.map((w) => w.charAt(0).toUpperCase() + w.slice(1)).join(' ') || botId;
}

/** A stable colour per bot id, so a bot keeps its colour across restarts and devices. */
export function defaultColor(botId: string): string {
  if (botId === DEFAULT_BOT_ID) return BOT_COLORS[0];
  const n = createHash('sha256').update(botId).digest().readUInt32BE(0);
  return BOT_COLORS[1 + (n % (BOT_COLORS.length - 1))] ?? BOT_COLORS[0];
}

interface BotRow {
  id: string;
  display_name: string | null;
  color: string | null;
  avatar: string | null;
  hidden: number;
  role: string | null;
}

/**
 * Bots = `default` + the profile directories (spec §5), merged with the
 * `bots` table for display metadata (§3). Rows for profiles that no longer
 * exist are ignored; hidden bots are left out. `default` first, then by id.
 */
export function listBots(profiles: readonly Profile[], db: Db, opts: { includeHidden?: boolean } = {}): Bot[] {
  const rows = new Map((db.prepare('SELECT id, display_name, color, avatar, hidden, role FROM bots').all() as BotRow[]).map((r) => [r.id, r]));
  const looks = AppearanceStore.readAll(db);
  return profiles
    .map((p): [Profile, BotRow | undefined] => [p, rows.get(p.botId)])
    .filter(([, row]) => opts.includeHidden === true || row?.hidden !== 1)
    .sort(([a], [b]) => (a.botId === DEFAULT_BOT_ID ? -1 : b.botId === DEFAULT_BOT_ID ? 1 : a.botId.localeCompare(b.botId)))
    .map(([p, row]) => ({
      id: p.botId,
      displayName: row?.display_name ?? defaultDisplayName(p.botId),
      color: row?.color != null && /^#[0-9A-Fa-f]{6}$/.test(row.color) ? row.color : defaultColor(p.botId),
      avatar: row?.avatar ?? null,
      profile: p.botId,
      role: row?.role ?? null,
      hidden: row?.hidden === 1,
      appearance: looks.get(p.botId) ?? AppearanceStore.fallback(p.botId),
    }));
}
