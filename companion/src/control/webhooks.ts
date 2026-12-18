import { HttpProblem } from '../http/errors.ts';
import { DEFAULT_BOT_ID } from '../hermes/profiles.ts';
import { gateway, type ControlDeps } from './deps.ts';
import { arr, bool, isoOf, msOf, obj, str, type Obj } from './json.ts';

/**
 * Webhooks: outside services start a bot run by POSTing to Hermes's webhook
 * listener (port 8644 in the hermes container), signed with the route's
 * secret.
 *
 * The listener runs in the gateway and reads its routes from the gateway's
 * own home (the main bot's `webhook_subscriptions.json`); a route runs as the
 * main bot unless the CLI bound it to another profile. The dashboard writes a
 * route into the home of the profile it is called for, so a route made for
 * another bot would never be served: the companion manages the main bot's
 * routes only, and says so.
 */
const HOME = DEFAULT_BOT_ID;
const NAME = /^[a-z0-9][a-z0-9_-]{0,63}$/;

export type Deliver = 'log' | 'ntfy' | 'telegram' | 'discord' | 'slack' | 'email' | 'github_comment';
export const DELIVER: readonly Deliver[] = ['log', 'ntfy', 'telegram', 'discord', 'slack', 'email', 'github_comment'];

export interface WebhookCreate {
  name: string;
  prompt: string;
  description?: string;
  deliver?: Deliver;
  deliverChatId?: string;
  deliverOnly?: boolean;
  events?: string[];
  signature?: 'generic' | 'github' | 'gitlab' | 'linear';
}

/** Where outside services reach a route, when WEBHOOK_PUBLIC_URL says; else null. */
function publicUrl(d: ControlDeps, name: string): string | null {
  const base = d.webhookPublicUrl ?? null;
  return base === null ? null : `${base}/webhooks/${encodeURIComponent(name)}`;
}

function portOf(baseUrl: string | null): number {
  if (baseUrl === null) return 8644;
  try {
    const port = new URL(baseUrl).port;
    return port === '' ? 8644 : Number(port);
  } catch {
    return 8644;
  }
}

function subscriptionJson(d: ControlDeps, s: Obj, lastRuns: Map<string, string>): Record<string, unknown> {
  const name = str(s.name) ?? '';
  return {
    name,
    description: str(s.description) ?? '',
    prompt: str(s.prompt) ?? '',
    deliver: str(s.deliver) ?? 'log',
    deliverOnly: bool(s.deliver_only),
    events: arr(s.events).filter((e): e is string => typeof e === 'string'),
    signature: str(s.signature),
    createdAt: isoOf(s.created_at),
    enabled: s.enabled !== false,
    secretSet: bool(s.secret_set),
    path: `/webhooks/${name}`,
    url: publicUrl(d, name),
    botId: HOME,
    lastRunAt: lastRuns.get(name) ?? null,
  };
}

export interface WebhookRun {
  botId: string;
  route: string;
  sessionId: string;
  title: string | null;
  startedAt: string | null;
  endedAt: string | null;
  preview: string | null;
}

/** Recent webhook runs: Hermes keeps each delivery's run as a session with source `webhook` and user `webhook:<route>`. */
export async function webhookRuns(d: ControlDeps, limit = 20): Promise<WebhookRun[]> {
  const bots = d.profiles.profiles.map((p) => p.botId);
  const lists = await Promise.all(
    bots.map(async (botId) => {
      try {
        const res = obj(await gateway(d, botId, 'GET', `/api/sessions?source=webhook&limit=${String(limit)}`));
        return arr(res.data).map(obj).filter((s) => str(s.source) === 'webhook').map((s) => ({ botId, s }));
      } catch {
        return [];
      }
    }),
  );
  return lists
    .flat()
    .map(({ botId, s }): WebhookRun => {
      const user = str(s.user_id) ?? '';
      const route = user.startsWith('webhook:') ? user.slice('webhook:'.length) : (str(s.title) ?? '');
      return {
        botId,
        route,
        sessionId: str(s.id) ?? '',
        title: str(s.title),
        startedAt: isoOf(s.started_at) ?? isoOf(s.last_active),
        endedAt: isoOf(s.ended_at),
        preview: (str(s.preview) ?? '').slice(0, 300) || null,
      };
    })
    .filter((r) => r.sessionId !== '' && r.startedAt !== null)
    .sort((a, b) => (msOf(b.startedAt) ?? 0) - (msOf(a.startedAt) ?? 0))
    .slice(0, limit);
}

export async function getWebhooks(d: ControlDeps): Promise<Record<string, unknown>> {
  const [res, runs] = await Promise.all([d.dashboard.get('/api/webhooks', { profile: HOME }), webhookRuns(d)]);
  const r = obj(res);
  const lastRuns = new Map<string, string>();
  for (const run of runs) if (run.botId === HOME && !lastRuns.has(run.route) && run.startedAt !== null) lastRuns.set(run.route, run.startedAt);
  return {
    enabled: bool(r.enabled),
    botId: HOME,
    publicBaseUrl: d.webhookPublicUrl ?? null,
    listenerPort: portOf(str(r.base_url)),
    subscriptions: arr(r.subscriptions).map(obj).map((s) => subscriptionJson(d, s, lastRuns)),
    runs,
  };
}

export async function enableWebhooks(d: ControlDeps): Promise<Record<string, unknown>> {
  const res = obj(await d.dashboard.post('/api/webhooks/enable', { profile: HOME }));
  return { enabled: true, restartRequired: res.needs_restart === true };
}

function checkName(name: string): string {
  const n = name.trim().toLowerCase().replace(/\s+/g, '-');
  if (!NAME.test(n)) throw new HttpProblem(400, 'validation_failed', 'name: lowercase letters, digits, - and _ (up to 64)');
  return n;
}

export async function createWebhook(d: ControlDeps, input: WebhookCreate): Promise<Record<string, unknown>> {
  const name = checkName(input.name);
  if (input.prompt.trim() === '' && input.deliverOnly !== true) throw new HttpProblem(400, 'validation_failed', 'prompt must not be empty');
  const deliver = input.deliver ?? 'log';
  if (input.deliverOnly === true && deliver === 'log') throw new HttpProblem(400, 'validation_failed', 'sending the payload on as it is needs somewhere to send it');
  const current = obj(await d.dashboard.get('/api/webhooks', { profile: HOME }));
  if (!bool(current.enabled)) throw new HttpProblem(409, 'webhooks_off', 'Turn webhooks on first');
  if (arr(current.subscriptions).some((s) => str(obj(s).name) === name)) throw new HttpProblem(409, 'webhook_exists', 'A webhook with this name exists');
  const body: Obj = {
    name,
    prompt: input.prompt.trim(),
    deliver,
    deliver_only: input.deliverOnly === true,
    events: (input.events ?? []).map((e) => e.trim()).filter((e) => e !== ''),
  };
  if (input.description !== undefined && input.description.trim() !== '') body.description = input.description.trim();
  if (input.deliverChatId !== undefined && input.deliverChatId.trim() !== '') body.deliver_chat_id = input.deliverChatId.trim();
  if (input.signature !== undefined) body.signature = input.signature;
  const created = obj(await d.dashboard.post('/api/webhooks', { profile: HOME, body }));
  const secret = str(created.secret);
  if (secret === null) throw new HttpProblem(502, 'hermes_error', 'Hermes did not return the webhook\'s secret');
  return { webhook: subscriptionJson(d, created, new Map()), secret };
}

export async function setWebhookEnabled(d: ControlDeps, name: string, enabled: boolean): Promise<Record<string, unknown>> {
  const n = checkName(name);
  const res = obj(await d.dashboard.put(`/api/webhooks/${encodeURIComponent(n)}/enabled`, { profile: HOME, body: { enabled } }));
  return { name: str(res.name) ?? n, enabled: res.enabled === true };
}

export async function deleteWebhook(d: ControlDeps, name: string): Promise<void> {
  const n = checkName(name);
  await d.dashboard.delete(`/api/webhooks/${encodeURIComponent(n)}`, { profile: HOME });
}
