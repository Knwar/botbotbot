import { HttpProblem } from '../http/errors.ts';
import { DEFAULT_BOT_ID } from '../hermes/profiles.ts';
import { gateway, requireBot, type ControlDeps } from './deps.ts';
import { arr, bool, isoOf, msOf, num, obj, str, type Obj } from './json.ts';

/**
 * Tasks are Hermes cron jobs, made and changed through the dashboard (the
 * gateway's job routes cannot set a model), run now through the gateway (the
 * dashboard's trigger runs without delivery), plus what the app adds in
 * `task_prefs`: where results go and when to notify.
 */
export type ReportTo = 'thread' | 'chat';
export type Notify = 'changes' | 'always' | 'never';

export interface TaskCreate {
  name: string;
  prompt: string;
  /** Hermes's grammar: `0 8 * * *`, `every 2h`, `weekdays at 9am`, an ISO time or `in 30m` (once). */
  schedule: string;
  timezone?: string | null;
  reportTo?: ReportTo;
  notify?: Notify;
  /** null or absent: follows the bot's model. */
  model?: string | null;
  modelProvider?: string | null;
  runNow?: boolean;
}

export interface TaskUpdate {
  name?: string;
  prompt?: string;
  schedule?: string;
  timezone?: string | null;
  reportTo?: ReportTo;
  notify?: Notify;
  /** null: back to following the bot's model. */
  model?: string | null;
  modelProvider?: string | null;
  enabled?: boolean;
  chatSessionId?: string | null;
}

interface PrefsRow {
  bot_id: string;
  job_id: string;
  report_to: ReportTo;
  notify: Notify;
  prompt: string | null;
  chat_session_id: string | null;
}

/** Runs start fresh, so "only on changes" needs the bot to say when nothing changed; Hermes holds back a `[SILENT]` result. */
export const SILENT_SUFFIX =
  '\n\n(If nothing has changed since the previous run, reply with exactly [SILENT] and nothing else.)';

export function promptFor(prompt: string, notify: Notify): string {
  return notify === 'changes' ? `${prompt}${SILENT_SUFFIX}` : prompt;
}

const JOB_ID = /^[a-f0-9]{12}$/;

function checkJobId(jobId: string): void {
  if (!JOB_ID.test(jobId)) throw new HttpProblem(404, 'task_not_found', 'no task with this ID');
}

function prefsOf(d: ControlDeps, botId: string, jobId: string): PrefsRow | undefined {
  return d.db.prepare('SELECT * FROM task_prefs WHERE bot_id = ? AND job_id = ?').get(botId, jobId) as PrefsRow | undefined;
}

function savePrefs(d: ControlDeps, botId: string, jobId: string, p: Partial<{ reportTo: ReportTo; notify: Notify; prompt: string | null; chatSessionId: string | null }>): void {
  const cur = prefsOf(d, botId, jobId);
  d.db
    .prepare(
      `INSERT INTO task_prefs (bot_id, job_id, report_to, notify, prompt, chat_session_id, created_at) VALUES (?, ?, ?, ?, ?, ?, ?)
       ON CONFLICT(bot_id, job_id) DO UPDATE SET report_to = excluded.report_to, notify = excluded.notify, prompt = excluded.prompt, chat_session_id = excluded.chat_session_id`,
    )
    .run(
      botId,
      jobId,
      p.reportTo ?? cur?.report_to ?? 'thread',
      p.notify ?? cur?.notify ?? 'changes',
      p.prompt === undefined ? (cur?.prompt ?? null) : p.prompt,
      p.chatSessionId === undefined ? (cur?.chat_session_id ?? null) : p.chatSessionId,
      d.now(),
    );
}

/** The job's owner: the dashboard names the root profile "default". */
export function botOfJob(job: Obj): string {
  return job.is_default_profile === true ? DEFAULT_BOT_ID : (str(job.profile) ?? str(job.profile_name) ?? DEFAULT_BOT_ID);
}

function stripSuffix(prompt: string): string {
  return prompt.endsWith(SILENT_SUFFIX) ? prompt.slice(0, -SILENT_SUFFIX.length) : prompt;
}

/** The contract's `Task`. */
export function taskJson(d: ControlDeps, job: Obj, botId: string = botOfJob(job)): Record<string, unknown> {
  const id = str(job.id) ?? '';
  const prefs = prefsOf(d, botId, id);
  const schedule = obj(job.schedule);
  const kind = str(schedule.kind);
  const live = obj(job.live_execution);
  const latest = obj(job.latest_execution);
  const lastStatus = str(latest.status) ?? str(job.last_status);
  const model = str(job.model);
  const running = str(live.id) !== null || str(live.started_at) !== null;
  return {
    id,
    botId,
    name: str(job.name) ?? 'Task',
    prompt: prefs?.prompt ?? stripSuffix(str(job.prompt) ?? ''),
    schedule: {
      kind: kind === 'once' || kind === 'interval' || kind === 'cron' ? kind : 'cron',
      display: str(job.schedule_display) ?? str(schedule.display) ?? '',
      expr: str(schedule.expr),
      minutes: num(schedule.minutes),
      runAt: isoOf(schedule.run_at),
    },
    timezone: str(job.timezone),
    enabled: job.enabled !== false && str(job.state) !== 'paused',
    state: str(job.state) ?? 'scheduled',
    nextRunAt: isoOf(job.next_run_at),
    lastRunAt: isoOf(job.last_run_at),
    lastStatus: lastStatus === null ? null : /^(ok|success|succeeded|completed|done)$/.test(lastStatus) ? 'ok' : lastStatus === 'running' ? null : 'failed',
    lastError: lastStatus !== null && /fail|error|blocked/.test(lastStatus) ? (str(latest.error) ?? str(job.last_error))?.slice(0, 500) ?? null : null,
    model: model === null || model === '' ? null : model,
    modelProvider: model === null || model === '' ? null : (str(job.provider) ?? null),
    reportTo: prefs?.report_to ?? 'thread',
    notify: prefs?.notify ?? 'changes',
    chatSessionId: prefs?.chat_session_id ?? null,
    // repeat.completed only counts for jobs with a repeat limit.
    runCount: Math.max(num(obj(job.repeat).completed) ?? 0, finishedRuns(d, botId, id)),
    runningSince: running ? (isoOf(live.started_at) ?? isoOf(live.claimed_at) ?? new Date(d.now()).toISOString()) : null,
  };
}

function finishedRuns(d: ControlDeps, botId: string, jobId: string): number {
  const row = d.db.prepare("SELECT COUNT(*) AS n FROM task_runs WHERE bot_id = ? AND job_id = ? AND status != 'running'").get(botId, jobId) as { n: number };
  return row.n;
}

/** Every job on the machine (one dashboard call), optionally for one bot. */
export async function jobsOf(d: ControlDeps, botId?: string): Promise<Obj[]> {
  const jobs = arr(await d.dashboard.get('/api/cron/jobs', { query: { profile: botId ?? 'all' } })).map(obj);
  return botId === undefined ? jobs : jobs.filter((j) => botOfJob(j) === botId);
}

export async function getJob(d: ControlDeps, botId: string, jobId: string): Promise<Obj> {
  requireBot(d, botId);
  checkJobId(jobId);
  const job = (await jobsOf(d, botId)).find((j) => str(j.id) === jobId);
  if (job === undefined) throw new HttpProblem(404, 'task_not_found', 'no task with this ID');
  return job;
}

export async function listTasks(d: ControlDeps, botId?: string): Promise<Record<string, unknown>[]> {
  if (botId !== undefined) requireBot(d, botId);
  const known = new Set(d.profiles.profiles.map((p) => p.botId));
  return (await jobsOf(d, botId)).filter((j) => known.has(botOfJob(j))).map((j) => taskJson(d, j));
}

function checkInput(input: { name?: string | undefined; prompt?: string | undefined; schedule?: string | undefined }): void {
  if (input.name !== undefined && (input.name.trim() === '' || input.name.length > 120)) throw new HttpProblem(400, 'validation_failed', 'name must be 1 to 120 characters');
  if (input.prompt !== undefined && (input.prompt.trim() === '' || input.prompt.length > 4800)) throw new HttpProblem(400, 'validation_failed', 'prompt must be 1 to 4800 characters');
  if (input.schedule !== undefined && input.schedule.trim() === '') throw new HttpProblem(400, 'validation_failed', 'schedule must not be empty');
}

export async function createTask(d: ControlDeps, botId: string, input: TaskCreate): Promise<Record<string, unknown>> {
  requireBot(d, botId);
  checkInput(input);
  const notify = input.notify ?? 'changes';
  const body: Record<string, unknown> = {
    name: input.name.trim(),
    prompt: promptFor(input.prompt.trim(), notify),
    schedule: input.schedule.trim(),
    // Results are collected by the companion (run collector), not pushed by Hermes.
    deliver: 'local',
  };
  if (input.timezone != null) body.timezone = input.timezone;
  if (input.model != null && input.model !== '') {
    body.model = input.model;
    if (input.modelProvider != null && input.modelProvider !== '') body.provider = input.modelProvider;
  }
  const job = obj(await d.dashboard.post('/api/cron/jobs', { profile: botId, body }));
  const id = str(job.id);
  if (id === null) throw new HttpProblem(502, 'hermes_error', 'Hermes did not return the new task');
  savePrefs(d, botId, id, { reportTo: input.reportTo ?? 'thread', notify, prompt: input.prompt.trim() });
  if (input.runNow === true) await runTask(d, botId, id);
  return taskJson(d, await getJob(d, botId, id), botId);
}

export async function updateTask(d: ControlDeps, botId: string, jobId: string, input: TaskUpdate): Promise<Record<string, unknown>> {
  const job = await getJob(d, botId, jobId);
  checkInput(input);
  const prefs = prefsOf(d, botId, jobId);
  const notify = input.notify ?? prefs?.notify ?? 'changes';
  const updates: Record<string, unknown> = {};
  if (input.name !== undefined) updates.name = input.name.trim();
  if (input.schedule !== undefined) updates.schedule = input.schedule.trim();
  if (input.timezone !== undefined) updates.timezone = input.timezone;
  if (input.prompt !== undefined || input.notify !== undefined) {
    const words = input.prompt?.trim() ?? prefs?.prompt ?? stripSuffix(str(job.prompt) ?? '');
    updates.prompt = promptFor(words, notify);
  }
  if (input.model !== undefined) {
    updates.model = input.model === '' ? null : input.model;
    updates.provider = input.model === null || input.model === '' ? null : (input.modelProvider ?? null);
  }
  if (Object.keys(updates).length > 0) await d.dashboard.put(`/api/cron/jobs/${jobId}`, { profile: botId, body: { updates } });
  if (input.enabled !== undefined) {
    await gateway(d, botId, 'POST', `/api/jobs/${jobId}/${input.enabled ? 'resume' : 'pause'}`);
    d.db.prepare('DELETE FROM scheduler_pauses WHERE bot_id = ? AND job_id = ?').run(botId, jobId);
  }
  savePrefs(d, botId, jobId, {
    ...(input.reportTo === undefined ? {} : { reportTo: input.reportTo }),
    notify,
    ...(input.prompt === undefined ? {} : { prompt: input.prompt.trim() }),
    ...(input.chatSessionId === undefined ? {} : { chatSessionId: input.chatSessionId }),
  });
  return taskJson(d, await getJob(d, botId, jobId), botId);
}

export async function deleteTask(d: ControlDeps, botId: string, jobId: string): Promise<void> {
  await getJob(d, botId, jobId);
  await d.dashboard.delete(`/api/cron/jobs/${jobId}`, { profile: botId });
  d.db.transaction(() => {
    d.db.prepare('DELETE FROM task_prefs WHERE bot_id = ? AND job_id = ?').run(botId, jobId);
    d.db.prepare('DELETE FROM task_runs WHERE bot_id = ? AND job_id = ?').run(botId, jobId);
    d.db.prepare('DELETE FROM scheduler_pauses WHERE bot_id = ? AND job_id = ?').run(botId, jobId);
  })();
}

/** Runs on the gateway's next tick (within a minute), with delivery, unlike the dashboard's trigger. */
export async function runTask(d: ControlDeps, botId: string, jobId: string): Promise<void> {
  requireBot(d, botId);
  checkJobId(jobId);
  await gateway(d, botId, 'POST', `/api/jobs/${jobId}/run`, {});
}

/** Stops the job's run in progress through the dashboard; false when none was running. */
export async function stopTask(d: ControlDeps, botId: string, jobId: string): Promise<{ stopped: boolean }> {
  requireBot(d, botId);
  checkJobId(jobId);
  const res = obj(await d.dashboard.post(`/api/cron/jobs/${jobId}/cancel`, { profile: botId }));
  return { stopped: bool(res.cancelled) };
}

// ── runs ───────────────────────────────────────────────────────────────────

export interface RunRow {
  bot_id: string;
  job_id: string;
  session_id: string;
  status: 'running' | 'done' | 'failed' | 'silent';
  started_at: number;
  ended_at: number | null;
  summary: string | null;
  error: string | null;
  notified_at: number | null;
}

export function runJson(r: RunRow): Record<string, unknown> {
  return {
    sessionId: r.session_id,
    taskId: r.job_id,
    botId: r.bot_id,
    status: r.status,
    startedAt: new Date(r.started_at).toISOString(),
    endedAt: r.ended_at === null ? null : new Date(r.ended_at).toISOString(),
    durationSec: r.ended_at === null ? null : Math.max(0, Math.round((r.ended_at - r.started_at) / 1000)),
    summary: r.summary,
    error: r.error,
  };
}

/** A run record from the dashboard's per-job listing, as a row (summary filled in by the caller). */
export function runFromHermes(botId: string, jobId: string, run: Obj): Omit<RunRow, 'summary' | 'notified_at'> | null {
  const sessionId = str(run.id);
  const started = msOf(run.started_at);
  if (sessionId === null || started === null) return null;
  const ended = msOf(run.ended_at);
  const outcome = obj(run.execution_outcome);
  const status = str(outcome.status);
  const endReason = str(run.end_reason) ?? '';
  let s: RunRow['status'];
  if (ended === null && run.is_active !== false) s = 'running';
  else if (status !== null && /fail|error|blocked|timeout/.test(status)) s = 'failed';
  // deliver=local reports every run's delivery as "suppressed", so only the [SILENT] reply (checked by the caller) means silent.
  else if (endReason === 'cron_suppressed') s = 'silent';
  else s = 'done';
  return { bot_id: botId, job_id: jobId, session_id: sessionId, status: s, started_at: started, ended_at: ended, error: null };
}

/** The run's answer: the last assistant message of its session. */
export async function runSummary(d: ControlDeps, botId: string, sessionId: string): Promise<string | null> {
  try {
    const res = obj(await gateway(d, botId, 'GET', `/api/sessions/${encodeURIComponent(sessionId)}/messages?order=latest&limit=20`));
    const last = arr(res.data).map(obj).find((m) => str(m.role) === 'assistant' && (str(m.content) ?? '').trim() !== '');
    const text = str(last?.content)?.trim() ?? null;
    return text === null ? null : text.slice(0, 16_000);
  } catch {
    return null;
  }
}

/** Reads the job's latest runs from Hermes into task_runs; returns the rows that just finished. */
export async function collectRuns(d: ControlDeps, botId: string, jobId: string, job?: Obj, limit = 10): Promise<RunRow[]> {
  const res = obj(await d.dashboard.get(`/api/cron/jobs/${jobId}/runs`, { profile: botId, query: { limit } }));
  const latestError = str(obj(job?.latest_execution).error) ?? str(job?.last_error);
  const finished: RunRow[] = [];
  const runs = arr(res.runs).map(obj);
  for (const [i, run] of runs.entries()) {
    const row = runFromHermes(botId, jobId, run);
    if (row === null) continue;
    const before = d.db.prepare('SELECT * FROM task_runs WHERE bot_id = ? AND job_id = ? AND session_id = ?').get(botId, jobId, row.session_id) as RunRow | undefined;
    if (before !== undefined && before.status !== 'running' && before.ended_at !== null) continue;
    const error = row.status === 'failed' && i === 0 ? (latestError?.slice(0, 500) ?? 'The run failed.') : row.status === 'failed' ? 'The run failed.' : null;
    const summary = row.status === 'done' ? await runSummary(d, botId, row.session_id) : null;
    const isSilent = row.status === 'done' && summary !== null && /^\s*\[SILENT\]\s*$/.test(summary);
    const status = isSilent ? 'silent' : row.status;
    d.db
      .prepare(
        `INSERT INTO task_runs (bot_id, job_id, session_id, status, started_at, ended_at, summary, error, notified_at) VALUES (?, ?, ?, ?, ?, ?, ?, ?, NULL)
         ON CONFLICT(bot_id, job_id, session_id) DO UPDATE SET status = excluded.status, ended_at = excluded.ended_at, summary = excluded.summary, error = excluded.error`,
      )
      .run(botId, jobId, row.session_id, status, row.started_at, row.ended_at, isSilent ? null : summary, error);
    if (status !== 'running' && before?.notified_at == null) {
      finished.push(d.db.prepare('SELECT * FROM task_runs WHERE bot_id = ? AND job_id = ? AND session_id = ?').get(botId, jobId, row.session_id) as RunRow);
    }
  }
  return finished;
}

export async function listRuns(d: ControlDeps, botId: string, jobId: string, limit: number): Promise<Record<string, unknown>[]> {
  const job = await getJob(d, botId, jobId);
  await collectRuns(d, botId, jobId, job, Math.min(limit, 100)).catch((err: unknown) => {
    d.log?.warn({ botId, jobId, err: err instanceof Error ? err.message : String(err) }, 'could not refresh runs');
  });
  const rows = d.db.prepare('SELECT * FROM task_runs WHERE bot_id = ? AND job_id = ? ORDER BY started_at DESC LIMIT ?').all(botId, jobId, limit) as RunRow[];
  return rows.map(runJson);
}

/** Todo progress ("step 4 of 9") of a running session, from its latest todo_list tool result. */
export async function progressOf(d: ControlDeps, botId: string, sessionId: string): Promise<{ step: number; steps: number } | null> {
  try {
    const res = obj(await gateway(d, botId, 'GET', `/api/sessions/${encodeURIComponent(sessionId)}/messages?order=latest&limit=60&tool_preview_chars=4000`));
    const todo = arr(res.data).map(obj).find((m) => str(m.tool_name) === 'todo_list' || str(m.tool_name) === 'todo');
    if (todo === undefined) return null;
    const summary = obj(obj(JSON.parse(str(todo.content) ?? '{}')).summary);
    const total = num(summary.total);
    const done = num(summary.completed) ?? 0;
    if (total === null || total === 0) return null;
    return { step: Math.min(total, done + ((num(summary.in_progress) ?? 0) > 0 ? 1 : 0)), steps: total };
  } catch {
    return null;
  }
}
