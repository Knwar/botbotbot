import type { ControlDeps } from './deps.ts';
import { arr, isoOf, msOf, obj, str, type Obj } from './json.ts';
import { botOfJob, collectRuns, jobsOf, progressOf, runJson, type RunRow } from './tasks.ts';
import { webhookRuns } from './webhooks.ts';

/**
 * The run collector (docs/design/hermes-delivery.md): every task's results
 * reach the app whatever Hermes's delivery did. It polls the dashboard's job
 * list, reads the runs of jobs that moved, keeps them in `task_runs`, and tells
 * the app as each task's preferences say:
 * - `failed` → a failure push (unless notify is `never`);
 * - `silent` (the bot said nothing changed) → a push only with `always`;
 * - `done` → a push (`always`, `changes`); with reportTo `chat`, the result also
 *   lands in the bot's chat as a message.
 * Every finished run is a `task.run` event, so open screens refresh.
 */
export class RunCollector {
  private readonly seen = new Map<string, string>();
  private timer: NodeJS.Timeout | null = null;
  private busy = false;
  private readonly bootedAt: number;
  private readonly d: ControlDeps;
  private readonly intervalMs: number;

  constructor(d: ControlDeps, intervalMs = 30_000) {
    this.d = d;
    this.intervalMs = intervalMs;
    this.bootedAt = d.now();
  }

  start(): void {
    // An existing Hermes may be signed in to later: each pass checks.
    if (this.timer !== null || this.d.dashboard.baseUrl === null) return;
    this.timer = setInterval(() => { void this.tick(); }, this.intervalMs);
    this.timer.unref();
    void this.tick();
  }

  stop(): void {
    if (this.timer !== null) clearInterval(this.timer);
    this.timer = null;
  }

  /** One pass; safe to call by hand (tests, "refresh"). */
  async tick(): Promise<void> {
    if (this.busy || !this.d.dashboard.configured) return;
    this.busy = true;
    try {
      const known = new Set(this.d.profiles.profiles.map((p) => p.botId));
      const jobs = (await jobsOf(this.d)).filter((j) => known.has(botOfJob(j)));
      for (const job of jobs) await this.check(job);
    } catch (err) {
      this.d.log?.warn({ err: err instanceof Error ? err.message : String(err) }, 'run collector: pass failed');
    } finally {
      this.busy = false;
    }
  }

  private async check(job: Obj): Promise<void> {
    const botId = botOfJob(job);
    const jobId = str(job.id);
    if (jobId === null) return;
    const latest = obj(job.latest_execution);
    const live = obj(job.live_execution);
    const sig = `${str(latest.id) ?? ''}:${str(latest.status) ?? ''}:${str(live.id) ?? ''}`;
    const key = `${botId}/${jobId}`;
    const first = !this.seen.has(key);
    if (this.seen.get(key) === sig) return;
    this.seen.set(key, sig);
    if (sig === '::') return;
    if (str(live.id) !== null && !first) this.d.bus.publish('task.run', botId, null, { taskId: jobId, status: 'running' });
    let finished: RunRow[];
    try {
      finished = await collectRuns(this.d, botId, jobId, job, 5);
    } catch (err) {
      this.seen.delete(key);
      throw err;
    }
    for (const run of finished) {
      // Runs that ended before the companion started were seen by no one: record them without a push.
      const old = run.ended_at !== null && run.ended_at < this.bootedAt - 120_000;
      if (!old) await this.tell(job, run);
      this.d.db.prepare('UPDATE task_runs SET notified_at = ? WHERE bot_id = ? AND job_id = ? AND session_id = ?').run(this.d.now(), run.bot_id, run.job_id, run.session_id);
    }
  }

  private async tell(job: Obj, run: RunRow): Promise<void> {
    const prefs = this.d.db.prepare('SELECT report_to, notify FROM task_prefs WHERE bot_id = ? AND job_id = ?').get(run.bot_id, run.job_id) as
      | { report_to: 'thread' | 'chat'; notify: 'changes' | 'always' | 'never' }
      | undefined;
    const notify = prefs?.notify ?? 'changes';
    const reportTo = prefs?.report_to ?? 'thread';
    this.d.bus.publish('task.run', run.bot_id, null, { taskId: run.job_id, sessionId: run.session_id, status: run.status });
    try {
      if (run.status === 'failed') {
        if (notify !== 'never') await this.d.push.notifyTask(run.bot_id, run.job_id, true);
      } else if (run.status === 'done') {
        if (reportTo === 'chat' && run.summary !== null) {
          const name = str(job.name) ?? 'Task';
          // In the bot's chat as a message: pushed by onBotMessage like any message the bot sends.
          if (notify !== 'never') this.d.onBotMessage(this.d.messages.add(run.bot_id, `${name}\n\n${run.summary}`.slice(0, 16_000)));
          else this.d.messages.add(run.bot_id, `${name}\n\n${run.summary}`.slice(0, 16_000));
        } else if (notify !== 'never') {
          await this.d.push.notifyTask(run.bot_id, run.job_id, false);
        }
      } else if (run.status === 'silent' && notify === 'always') {
        // Hermes tells every cron run it may answer [SILENT]; "always" still means a ping per run.
        await this.d.push.notifyTask(run.bot_id, run.job_id, false);
      }
    } catch (err) {
      this.d.log?.warn({ botId: run.bot_id, taskId: run.job_id, err: err instanceof Error ? err.message : String(err) }, 'run collector: could not notify');
    }
  }
}

/** The Activity screen: what runs now, what runs next, what ran (tasks, and runs webhooks started). */
export async function activity(d: ControlDeps): Promise<Record<string, unknown>> {
  const known = new Set(d.profiles.profiles.map((p) => p.botId));
  const jobs = d.dashboard.configured ? (await jobsOf(d)).filter((j) => known.has(botOfJob(j))) : [];
  const names = new Map(jobs.map((j) => [`${botOfJob(j)}/${str(j.id) ?? ''}`, str(j.name) ?? 'Task']));

  const running = await Promise.all(
    jobs
      .filter((j) => str(obj(j.live_execution).id) !== null || str(obj(j.live_execution).started_at) !== null)
      .map(async (j) => {
        const botId = botOfJob(j);
        const jobId = str(j.id) ?? '';
        const live = obj(j.live_execution);
        let sessionId: string | null;
        try {
          const runs = arr(obj(await d.dashboard.get(`/api/cron/jobs/${jobId}/runs`, { profile: botId, query: { limit: 3 } })).runs).map(obj);
          sessionId = str(runs.find((r) => r.ended_at == null)?.id) ?? null;
        } catch {
          sessionId = null;
        }
        const progress = sessionId === null ? null : await progressOf(d, botId, sessionId);
        return {
          botId,
          taskId: jobId,
          name: str(j.name) ?? 'Task',
          startedAt: isoOf(live.started_at) ?? isoOf(live.claimed_at),
          sessionId,
          step: progress?.step ?? null,
          steps: progress?.steps ?? null,
        };
      }),
  );

  const upNext = jobs
    .filter((j) => j.enabled !== false && str(j.state) !== 'paused' && msOf(j.next_run_at) !== null)
    .sort((a, b) => (msOf(a.next_run_at) ?? 0) - (msOf(b.next_run_at) ?? 0))
    .slice(0, 10)
    .map((j) => ({ botId: botOfJob(j), taskId: str(j.id) ?? '', name: str(j.name) ?? 'Task', at: isoOf(j.next_run_at) }));

  const rows = d.db.prepare("SELECT * FROM task_runs WHERE status != 'running' ORDER BY COALESCE(ended_at, started_at) DESC LIMIT 20").all() as RunRow[];
  const recent = rows
    .filter((r) => known.has(r.bot_id))
    .map((r) => ({ ...runJson(r), name: names.get(`${r.bot_id}/${r.job_id}`) ?? 'Task' }));

  // Runs outside services started through a webhook: Hermes keeps each as a session (source `webhook`).
  const webhooks = await webhookRuns(d, 10);

  return { running, upNext, recent, webhookRuns: webhooks };
}
