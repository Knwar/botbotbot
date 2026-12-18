import { HttpProblem } from '../http/errors.ts';
import { DEFAULT_BOT_ID } from '../hermes/profiles.ts';
import { requireBot, type ControlDeps } from './deps.ts';
import { restartGateway } from './machine.ts';
import { arr, obj, str } from './json.ts';
import { maskConfig, restoreSecrets } from './secrets.ts';

/**
 * config.yaml, per bot, as text. The app sees it with secrets masked; a save
 * puts them back, replaces the file (Hermes does not validate it), then asks
 * Hermes for its warnings. The file as it was is kept as a revision first,
 * masked, since Hermes keeps no history of saves.
 */
const MAX_REVISIONS = 30;
const MAX_BYTES = 256 * 1024;

function issuesOf(res: unknown): { severity: string; message: string; hint: string | null }[] {
  return arr(obj(res).issues).map((i) => {
    const o = obj(i);
    return { severity: str(o.severity) ?? 'warning', message: str(o.message) ?? '', hint: str(o.hint) };
  });
}

async function rawOf(d: ControlDeps, bot: string): Promise<string> {
  return str(obj(await d.dashboard.get('/api/config/raw', { profile: bot })).yaml) ?? '';
}

export async function getConfigFile(d: ControlDeps, bot: string = DEFAULT_BOT_ID): Promise<Record<string, unknown>> {
  requireBot(d, bot);
  const [raw, issues] = await Promise.all([rawOf(d, bot), d.dashboard.get('/api/config/issues', { profile: bot })]);
  const masked = maskConfig(raw);
  return { bot, yaml: masked.yaml, maskedSecrets: masked.masked, issues: issuesOf(issues) };
}

export async function putConfigFile(
  d: ControlDeps,
  input: { bot?: string; yaml: string; restartGateway?: boolean },
  deviceId: string | null,
): Promise<Record<string, unknown>> {
  const bot = input.bot ?? DEFAULT_BOT_ID;
  requireBot(d, bot);
  if (Buffer.byteLength(input.yaml) > MAX_BYTES) throw new HttpProblem(413, 'payload_too_large', 'config.yaml is too large');
  const current = await rawOf(d, bot);
  const text = restoreSecrets(input.yaml, current);
  if (text !== current) {
    d.db.transaction(() => {
      d.db.prepare('INSERT INTO config_revisions (profile, yaml, saved_at, device_id) VALUES (?, ?, ?, ?)').run(bot, maskConfig(current).yaml, d.now(), deviceId);
      d.db
        .prepare('DELETE FROM config_revisions WHERE profile = ? AND id NOT IN (SELECT id FROM config_revisions WHERE profile = ? ORDER BY id DESC LIMIT ?)')
        .run(bot, bot, MAX_REVISIONS);
    })();
    await d.dashboard.put('/api/config/raw', { profile: bot, body: { yaml_text: text, profile: bot } });
  }
  const issues = issuesOf(await d.dashboard.get('/api/config/issues', { profile: bot }));
  let restarted = false;
  if (input.restartGateway === true) {
    await restartGateway(d);
    restarted = true;
  }
  return { ...(await getConfigFile(d, bot)), issues, restarted };
}

export function listRevisions(d: ControlDeps, bot: string = DEFAULT_BOT_ID): Record<string, unknown>[] {
  requireBot(d, bot);
  const rows = d.db.prepare('SELECT id, saved_at, length(yaml) AS size FROM config_revisions WHERE profile = ? ORDER BY id DESC').all(bot) as { id: number; saved_at: number; size: number }[];
  return rows.map((r) => ({ id: r.id, savedAt: new Date(r.saved_at).toISOString(), size: r.size }));
}

export function getRevision(d: ControlDeps, id: number): Record<string, unknown> {
  const r = d.db.prepare('SELECT id, profile, yaml, saved_at FROM config_revisions WHERE id = ?').get(id) as { id: number; profile: string; yaml: string; saved_at: number } | undefined;
  if (r === undefined) throw new HttpProblem(404, 'revision_not_found', 'no such revision');
  return { id: r.id, bot: r.profile, yaml: r.yaml, savedAt: new Date(r.saved_at).toISOString() };
}
