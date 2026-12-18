import { requireBot, type ControlDeps } from './deps.ts';
import { arr, num, obj, str, type Obj } from './json.ts';

/**
 * Usage and cost, from Hermes's own counts (`/api/analytics/usage` and
 * `/api/analytics/models`, per profile). Hermes calls them a local estimate:
 * the daily and total numbers count main-agent turns only (no auxiliary
 * calls such as compression or titles, no provider retries), and cost is
 * Hermes's price estimate, 0 for models it has no price for (local models
 * among them). The companion sums the bots and says which models have no
 * price, so the app never shows a missing price as free.
 */
interface Totals {
  inputTokens: number;
  outputTokens: number;
  cacheReadTokens: number;
  reasoningTokens: number;
  costUsd: number;
  actualCostUsd: number;
  chats: number;
  modelCalls: number;
}

interface Day {
  day: string;
  inputTokens: number;
  outputTokens: number;
  costUsd: number;
  chats: number;
  modelCalls: number;
}

interface ModelRow {
  model: string;
  provider: string;
  botIds: string[];
  inputTokens: number;
  outputTokens: number;
  costUsd: number;
  actualCostUsd: number;
  chats: number;
  modelCalls: number;
  priced: boolean;
}

const n = (x: unknown): number => num(x) ?? 0;

const zero = (): Totals => ({ inputTokens: 0, outputTokens: 0, cacheReadTokens: 0, reasoningTokens: 0, costUsd: 0, actualCostUsd: 0, chats: 0, modelCalls: 0 });

function totalsOf(t: Obj): Totals {
  return {
    inputTokens: n(t.total_input),
    outputTokens: n(t.total_output),
    cacheReadTokens: n(t.total_cache_read),
    reasoningTokens: n(t.total_reasoning),
    costUsd: n(t.total_estimated_cost),
    actualCostUsd: n(t.total_actual_cost),
    chats: n(t.total_sessions),
    modelCalls: n(t.total_api_calls),
  };
}

function add(a: Totals, b: Totals): Totals {
  return {
    inputTokens: a.inputTokens + b.inputTokens,
    outputTokens: a.outputTokens + b.outputTokens,
    cacheReadTokens: a.cacheReadTokens + b.cacheReadTokens,
    reasoningTokens: a.reasoningTokens + b.reasoningTokens,
    costUsd: a.costUsd + b.costUsd,
    actualCostUsd: a.actualCostUsd + b.actualCostUsd,
    chats: a.chats + b.chats,
    modelCalls: a.modelCalls + b.modelCalls,
  };
}

/** Rounds a dollar amount to a hundredth of a cent (floating sums drift). */
const usd = (x: number): number => Math.round(x * 10_000) / 10_000;

export async function getUsage(d: ControlDeps, q: { days: number; bot?: string | undefined }): Promise<Record<string, unknown>> {
  if (q.bot !== undefined) requireBot(d, q.bot);
  const days = Math.min(365, Math.max(1, Math.trunc(q.days)));
  const bots = q.bot !== undefined ? [q.bot] : d.profiles.profiles.map((p) => p.botId);
  const per = await Promise.all(
    bots.map(async (botId) => {
      try {
        const [usage, models] = await Promise.all([
          d.dashboard.get('/api/analytics/usage', { profile: botId, query: { days } }),
          d.dashboard.get('/api/analytics/models', { profile: botId, query: { days } }),
        ]);
        return { botId, usage: obj(usage), models: obj(models) };
      } catch (err) {
        d.log?.warn({ botId, err: err instanceof Error ? err.message : String(err) }, 'usage: Hermes analytics failed');
        return { botId, usage: null, models: null };
      }
    }),
  );

  let totals = zero();
  const daily = new Map<string, Day>();
  const models = new Map<string, ModelRow>();
  const botRows: Record<string, unknown>[] = [];
  for (const { botId, usage, models: m } of per) {
    if (usage === null) {
      botRows.push({ botId, available: false, totals: zero() });
      continue;
    }
    const t = totalsOf(obj(usage.totals));
    const modelList = obj(m);
    totals = add(totals, t);
    botRows.push({ botId, available: true, totals: { ...t, costUsd: usd(t.costUsd), actualCostUsd: usd(t.actualCostUsd) } });
    for (const row of arr(usage.daily).map(obj)) {
      const day = str(row.day);
      if (day === null) continue;
      const held = daily.get(day) ?? { day, inputTokens: 0, outputTokens: 0, costUsd: 0, chats: 0, modelCalls: 0 };
      held.inputTokens += n(row.input_tokens);
      held.outputTokens += n(row.output_tokens);
      held.costUsd += n(row.estimated_cost);
      held.chats += n(row.sessions);
      held.modelCalls += n(row.api_calls);
      daily.set(day, held);
    }
    for (const row of arr(modelList.models).map(obj)) {
      const model = str(row.model) ?? '';
      if (model === '') continue;
      const provider = str(row.provider) ?? '';
      const key = `${provider}\u0000${model}`;
      const held = models.get(key) ?? { model, provider, botIds: [], inputTokens: 0, outputTokens: 0, costUsd: 0, actualCostUsd: 0, chats: 0, modelCalls: 0, priced: false };
      if (!held.botIds.includes(botId)) held.botIds.push(botId);
      held.inputTokens += n(row.input_tokens);
      held.outputTokens += n(row.output_tokens);
      held.costUsd += n(row.estimated_cost);
      held.actualCostUsd += n(row.actual_cost);
      held.chats += n(row.sessions);
      held.modelCalls += n(row.api_calls);
      models.set(key, held);
    }
  }
  const modelRows = [...models.values()]
    .map((r) => ({ ...r, costUsd: usd(r.costUsd), actualCostUsd: usd(r.actualCostUsd), priced: r.costUsd > 0 || r.actualCostUsd > 0 }))
    .sort((a, b) => b.inputTokens + b.outputTokens - (a.inputTokens + a.outputTokens));
  const unpriced = modelRows.filter((r) => !r.priced && r.inputTokens + r.outputTokens > 0);
  return {
    days,
    totals: { ...totals, costUsd: usd(totals.costUsd), actualCostUsd: usd(totals.actualCostUsd) },
    daily: [...daily.values()].sort((a, b) => a.day.localeCompare(b.day)).map((r) => ({ ...r, costUsd: usd(r.costUsd) })),
    bots: botRows,
    models: modelRows,
    unpricedTokens: unpriced.reduce((s, r) => s + r.inputTokens + r.outputTokens, 0),
  };
}
