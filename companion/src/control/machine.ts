import { HttpProblem } from '../http/errors.ts';
import { DEFAULT_BOT_ID } from '../hermes/profiles.ts';
import { gateway, requireBot, type ControlDeps } from './deps.ts';
import { arr, num, obj, str } from './json.ts';
import { botOfJob, jobsOf } from './tasks.ts';

/**
 * The Machines screen: the gateway, the scheduler, a health check and logs.
 * Hermes has no scheduler switch: "off" pauses every running job and records
 * which, so "on" resumes those and leaves jobs the user paused alone.
 */
interface HealthState {
  running: boolean;
  checkedAt: number | null;
  passed: boolean | null;
  issues: string[];
}

const health = new WeakMap<ControlDeps, HealthState>();
const healthOf = (d: ControlDeps): HealthState => {
  let h = health.get(d);
  if (h === undefined) {
    h = { running: false, checkedAt: null, passed: null, issues: [] };
    health.set(d, h);
  }
  return h;
};

function healthJson(h: HealthState): Record<string, unknown> {
  return {
    running: h.running,
    checkedAt: h.checkedAt === null ? null : new Date(h.checkedAt).toISOString(),
    passed: h.passed,
    issues: h.issues,
  };
}

export async function getMachine(d: ControlDeps): Promise<Record<string, unknown>> {
  const [status, jobs] = await Promise.all([d.dashboard.get('/api/status'), jobsOf(d).catch(() => [])]);
  const s = obj(status);
  const platforms = Object.entries(obj(s.gateway_platforms)).map(([name, p]) => ({ name, state: str(obj(p).state) ?? 'unknown' }));
  const paused = (d.db.prepare('SELECT COUNT(*) AS n FROM scheduler_pauses').get() as { n: number }).n;
  const active = jobs.filter((j) => j.enabled !== false && str(j.state) !== 'paused').length;
  return {
    name: d.machineName,
    hermesVersion: str(s.version) ?? 'unknown',
    overall: str(s.overall) ?? 'unknown',
    gateway: {
      state: str(s.gateway_state) ?? (s.gateway_running === true ? 'running' : 'stopped'),
      running: s.gateway_running === true,
      activeSessions: num(s.active_sessions) ?? 0,
      platforms,
    },
    scheduler: {
      enabled: paused === 0,
      jobs: jobs.length,
      activeJobs: active,
      heartbeatAgeSec: num(obj(jobs[0]).scheduler_heartbeat_age_s),
      tickSeconds: 60,
    },
    health: healthJson(healthOf(d)),
    memoryPressure: str(obj(s.memory).pressure),
    diskPressure: str(obj(s.disk).pressure),
    bots: d.profiles.profiles.length,
  };
}

export async function restartGateway(d: ControlDeps): Promise<void> {
  await d.dashboard.post('/api/gateway/restart', { profile: DEFAULT_BOT_ID });
}

export async function setScheduler(d: ControlDeps, enabled: boolean): Promise<Record<string, unknown>> {
  if (!enabled) {
    const jobs = await jobsOf(d);
    for (const j of jobs) {
      const id = str(j.id);
      if (id === null || j.enabled === false || str(j.state) === 'paused' || str(j.state) === 'completed') continue;
      const botId = botOfJob(j);
      if (d.profiles.profile(botId) === undefined) continue;
      await gateway(d, botId, 'POST', `/api/jobs/${id}/pause`, { reason: 'scheduler off (app)' });
      d.db.prepare('INSERT OR REPLACE INTO scheduler_pauses (bot_id, job_id, paused_at) VALUES (?, ?, ?)').run(botId, id, d.now());
    }
  } else {
    const rows = d.db.prepare('SELECT bot_id, job_id FROM scheduler_pauses').all() as { bot_id: string; job_id: string }[];
    for (const r of rows) {
      try {
        if (d.profiles.profile(r.bot_id) !== undefined) await gateway(d, r.bot_id, 'POST', `/api/jobs/${r.job_id}/resume`);
      } catch (err) {
        // A job deleted meanwhile has nothing to resume.
        if (!(err instanceof HttpProblem && err.status === 404)) throw err;
      }
      d.db.prepare('DELETE FROM scheduler_pauses WHERE bot_id = ? AND job_id = ?').run(r.bot_id, r.job_id);
    }
  }
  return obj((await getMachine(d)).scheduler);
}

/** `hermes doctor`'s numbered issues. */
export function doctorIssues(lines: string[]): string[] {
  const text = lines.join('\n');
  const at = text.search(/Found \d+ issue\(s\) to address:/);
  if (at < 0) return [];
  const tail = text.slice(at).replace(/^Found \d+ issue\(s\) to address:/, '');
  const out: string[] = [];
  const re = /(?:^|\s)\d+\.\s+([\s\S]+?)(?=\s+\d+\.\s|\s+Tip:|$)/g;
  for (const m of tail.matchAll(re)) {
    const issue = (m[1] ?? '').replace(/\s+/g, ' ').trim();
    if (issue !== '') out.push(issue.slice(0, 300));
  }
  return out.slice(0, 20);
}

export async function runHealthCheck(d: ControlDeps, opts: { pollMs?: number; maxWaitMs?: number } = {}): Promise<Record<string, unknown>> {
  const h = healthOf(d);
  if (h.running) return healthJson(h);
  await d.dashboard.post('/api/ops/doctor', { profile: DEFAULT_BOT_ID });
  h.running = true;
  const pollMs = opts.pollMs ?? 2000;
  const deadline = d.now() + (opts.maxWaitMs ?? 180_000);
  const poll = async (): Promise<void> => {
    try {
      const st = obj(await d.dashboard.get('/api/actions/doctor/status', { query: { lines: 600 } }));
      if (st.running === true && d.now() < deadline) {
        setTimeout(() => { void poll(); }, pollMs).unref();
        return;
      }
      const lines = arr(st.lines).filter((l): l is string => typeof l === 'string');
      h.issues = doctorIssues(lines);
      h.passed = num(st.exit_code) === 0 && h.issues.length === 0;
      h.checkedAt = d.now();
    } catch (err) {
      h.passed = false;
      h.issues = [err instanceof Error ? err.message : 'the health check could not be read'];
      h.checkedAt = d.now();
    }
    h.running = false;
  };
  setTimeout(() => { void poll(); }, pollMs).unref();
  return healthJson(h);
}

const LOG_FILES = new Set(['agent', 'errors', 'gateway']);
const SECRETISH = /((?:sk|pk|rk)-[A-Za-z0-9_-]{6}|xox[abp]-|ghp_|github_pat_|AIza|Bearer\s+)[A-Za-z0-9._-]+/g;
const KEY_ASSIGN = /\b([A-Z0-9_]*(?:KEY|TOKEN|SECRET|PASSWORD)[A-Z0-9_]*)=([^\s'"]+)/g;

export function redactLine(line: string): string {
  return line.replace(SECRETISH, '$1…').replace(KEY_ASSIGN, '$1=…');
}

export async function getLogs(d: ControlDeps, q: { file?: string; lines?: number; bot?: string; search?: string }): Promise<Record<string, unknown>> {
  const file = q.file ?? 'agent';
  if (!LOG_FILES.has(file)) throw new HttpProblem(400, 'validation_failed', 'file must be agent, errors or gateway');
  const bot = q.bot ?? DEFAULT_BOT_ID;
  requireBot(d, bot);
  const res = obj(
    await d.dashboard.get('/api/logs', {
      profile: bot,
      query: { file, lines: Math.min(Math.max(q.lines ?? 200, 1), 500), ...(q.search === undefined || q.search === '' ? {} : { search: q.search }) },
    }),
  );
  return { file, lines: arr(res.lines).filter((l): l is string => typeof l === 'string').map((l) => redactLine(l.replace(/\n$/, ''))) };
}
