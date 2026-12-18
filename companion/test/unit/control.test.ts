import { describe, expect, it, vi } from 'vitest';
import { AppearanceStore } from '../../src/appearance/store.ts';
import { Consents } from '../../src/hermes/consents.ts';
import { openDb, type Db } from '../../src/db/db.ts';
import { RunCollector } from '../../src/control/collector.ts';
import type { DashboardClient } from '../../src/control/dashboard.ts';
import { expandEnv, type ControlDeps } from '../../src/control/deps.ts';
import { doctorIssues, redactLine } from '../../src/control/machine.ts';
import { maskConfig, restoreSecrets, SECRET_PLACEHOLDER } from '../../src/control/secrets.ts';
import { DashboardSocket } from '../../src/control/socket.ts';
import { promptFor, runFromHermes, SILENT_SUFFIX, taskJson } from '../../src/control/tasks.ts';
import type { ProfileStore } from '../../src/hermes/profiles.ts';
import type { BotMessage, MessageStore } from '../../src/messages/store.ts';

describe('config file secrets', () => {
  const file = [
    'model:',
    '  provider: custom',
    '  base_url: ${MODEL_BASE_URL}',
    '  key_env: MODEL_API_KEY',
    '  api_key: plain-text-key-123',
    'mcp_servers:',
    '  github:',
    '    env:',
    '      GITHUB_TOKEN: ghp_abcdefghijklmnop',
    '    args: [--flag, sk-abcdefghijklmnopqrstu]',
    '',
  ].join('\n');

  it('masks secret-looking values and leaves ${VAR} references and *_env names alone', () => {
    const { yaml, masked } = maskConfig(file);
    expect(masked).toBe(3);
    expect(yaml).not.toContain('plain-text-key-123');
    expect(yaml).not.toContain('ghp_abcdefghijklmnop');
    expect(yaml).not.toContain('sk-abcdefghijklmnopqrstu');
    expect(yaml).toContain('${MODEL_BASE_URL}');
    expect(yaml).toContain('key_env: MODEL_API_KEY');
  });

  it('returns a file with nothing secret unchanged, comments included', () => {
    const text = '# a comment\nmodel:\n  provider: custom\n';
    expect(maskConfig(text)).toEqual({ yaml: text, masked: 0 });
  });

  it('masks a broken file line by line', () => {
    const { yaml, masked } = maskConfig('model:\n  api_key: sk-abcdefghijklmnop\n  bad: [unclosed\n');
    expect(masked).toBe(1);
    expect(yaml).toContain(SECRET_PLACEHOLDER);
    expect(yaml).toContain('bad: [unclosed');
  });

  it('puts each secret back where its placeholder was', () => {
    const edited = maskConfig(file).yaml.replace('provider: custom', 'provider: openrouter');
    const restored = restoreSecrets(edited, file);
    expect(restored).toContain('provider: openrouter');
    expect(restored).toContain('api_key: plain-text-key-123');
    expect(restored).toContain('GITHUB_TOKEN: ghp_abcdefghijklmnop');
    expect(restored).not.toContain(SECRET_PLACEHOLDER);
  });

  it('refuses a placeholder moved to a path that held no secret', () => {
    const edited = `${maskConfig(file).yaml}extra:\n  api_key: "${SECRET_PLACEHOLDER}"\n`;
    expect(() => restoreSecrets(edited, file)).toThrow(expect.objectContaining({ status: 400, code: 'secret_placeholder_moved' }));
  });

  it('refuses invalid YAML', () => {
    expect(() => restoreSecrets('a: [b', file)).toThrow(expect.objectContaining({ status: 400, code: 'invalid_yaml' }));
  });
});

describe('machine helpers', () => {
  it('reads the numbered issues out of hermes doctor', () => {
    const lines = [
      '◆ Summary',
      '  Found 2 issue(s) to address:',
      '  1. Run \'hermes setup\' to configure missing API keys',
      '     for full tool access',
      '  2. Install ripgrep',
      '  Tip: run hermes doctor --fix',
    ];
    expect(doctorIssues(lines)).toEqual(["Run 'hermes setup' to configure missing API keys for full tool access", 'Install ripgrep']);
    expect(doctorIssues(['All checks passed'])).toEqual([]);
  });

  it('redacts keys in log lines', () => {
    expect(redactLine('OPENROUTER_API_KEY=sk-or-abcdefghijklmnop')).not.toContain('abcdefghijklmnop');
  });

  it('expands ${VAR} from the env the hermes container gets', () => {
    expect(expandEnv({ hermesEnv: { MODEL_NAME: 'qwen' } }, '${MODEL_NAME}')).toBe('qwen');
    expect(expandEnv({ hermesEnv: {} }, '${MODEL_NAME}')).toBe('${MODEL_NAME}');
  });
});

describe('task runs', () => {
  it('asks for [SILENT] only for "only on changes"', () => {
    expect(promptFor('Watch', 'changes')).toBe(`Watch${SILENT_SUFFIX}`);
    expect(promptFor('Watch', 'always')).toBe('Watch');
  });

  it('maps a Hermes run record to a run row', () => {
    const base = { id: 's1', started_at: 1_700_000_000, ended_at: 1_700_000_060, end_reason: 'cron_complete' };
    // deliver=local reports every delivery as "suppressed": that does not make a run silent.
    expect(runFromHermes('scout', 'j1', { ...base, execution_outcome: { status: 'completed', delivery_outcome: 'suppressed' } })).toMatchObject({
      status: 'done',
      started_at: 1_700_000_000_000,
      ended_at: 1_700_000_060_000,
    });
    expect(runFromHermes('scout', 'j1', { ...base, execution_outcome: { status: 'failed' } })?.status).toBe('failed');
    expect(runFromHermes('scout', 'j1', { ...base, ended_at: null, is_active: true })?.status).toBe('running');
    expect(runFromHermes('scout', 'j1', { started_at: 1 })).toBeNull();
  });
});

interface Fake {
  d: ControlDeps;
  db: Db;
  notifyTask: ReturnType<typeof vi.fn>;
  published: unknown[][];
  chat: string[];
  bot: BotMessage[];
}

function fakeDeps(opts: { jobs: () => unknown[]; runs: () => unknown; reply: string; now?: number }): Fake {
  const db = openDb(':memory:');
  const notifyTask = vi.fn<(botId: string, taskId: string, failed: boolean) => Promise<string[]>>(() => Promise.resolve([]));
  const published: unknown[][] = [];
  const chat: string[] = [];
  const bot: BotMessage[] = [];
  const dashboard = {
    configured: true,
    get: (path: string) => Promise.resolve(path === '/api/cron/jobs' ? opts.jobs() : opts.runs()),
  } as unknown as DashboardClient;
  const profiles = {
    profiles: [{ botId: 'scout', prefix: '/p/scout', key: 'k' }],
    profile: (id: string) => (id === 'scout' ? { botId: 'scout', prefix: '/p/scout', key: 'k' } : undefined),
  } as unknown as ProfileStore;
  const messages = {
    add: (botId: string, body: string) => {
      chat.push(body);
      return { id: chat.length, botId, body, createdAt: 0 };
    },
  } as unknown as MessageStore;
  const d: ControlDeps = {
    db,
    dashboard,
    socket: new DashboardSocket({ configured: false } as unknown as DashboardClient),
    profiles,
    hermesUrl: 'http://hermes.test',
    hermesDataDir: '/nowhere',
    hermesContainerHome: '/opt/data',
    hermesEnv: {},
    machineName: 'test',
    mode: 'bundled',
    consents: new Consents(db, 'bundled'),
    messages,
    appearance: new AppearanceStore(db, '/nowhere'),
    onBotMessage: (m) => { bot.push(m); },
    push: { notifyTask, notifyPairing: () => Promise.resolve([]) },
    bus: { publish: (...args: unknown[]) => { published.push(args); } } as ControlDeps['bus'],
    now: () => opts.now ?? 1_700_000_100_000,
    fetch: () => Promise.resolve(Response.json({ data: [{ role: 'assistant', content: opts.reply }] })),
  };
  return { d, db, notifyTask, published, chat, bot };
}

const job = (status: string) => ({ id: 'j1', name: 'Release watch', profile: 'scout', latest_execution: { id: `x-${status}`, status } });
const run = (status: string) => ({ runs: [{ id: 's1', started_at: 1_700_000_000, ended_at: 1_700_000_060, execution_outcome: { status } }] });

describe('the run collector', () => {
  it('records a finished run once and pushes per the task\'s preferences', async () => {
    const f = fakeDeps({ jobs: () => [job('completed')], runs: () => run('completed'), reply: 'Two new releases.' });
    f.db.prepare("INSERT INTO task_prefs (bot_id, job_id, report_to, notify, created_at) VALUES ('scout', 'j1', 'thread', 'changes', 0)").run();
    const c = new RunCollector(f.d, 1000);
    await c.tick();
    await c.tick();
    expect(f.notifyTask).toHaveBeenCalledTimes(1);
    expect(f.notifyTask).toHaveBeenCalledWith('scout', 'j1', false);
    expect(f.published).toContainEqual(['task.run', 'scout', null, { taskId: 'j1', sessionId: 's1', status: 'done' }]);
    const row = f.db.prepare('SELECT status, summary, notified_at FROM task_runs').get() as { status: string; summary: string; notified_at: number | null };
    expect(row).toMatchObject({ status: 'done', summary: 'Two new releases.' });
    expect(row.notified_at).not.toBeNull();
    expect(taskJson(f.d, job('completed')).runCount).toBe(1);
  });

  it('posts the result in the bot\'s chat when the task reports there', async () => {
    const f = fakeDeps({ jobs: () => [job('completed')], runs: () => run('completed'), reply: 'Two new releases.' });
    f.db.prepare("INSERT INTO task_prefs (bot_id, job_id, report_to, notify, created_at) VALUES ('scout', 'j1', 'chat', 'always', 0)").run();
    await new RunCollector(f.d).tick();
    expect(f.chat).toEqual(['Release watch\n\nTwo new releases.']);
    expect(f.bot).toHaveLength(1);
    expect(f.notifyTask).not.toHaveBeenCalled();
  });

  it('keeps quiet for a [SILENT] run unless the task says always', async () => {
    const quiet = fakeDeps({ jobs: () => [job('completed')], runs: () => run('completed'), reply: '[SILENT]' });
    quiet.db.prepare("INSERT INTO task_prefs (bot_id, job_id, report_to, notify, created_at) VALUES ('scout', 'j1', 'thread', 'changes', 0)").run();
    await new RunCollector(quiet.d).tick();
    expect(quiet.notifyTask).not.toHaveBeenCalled();
    expect(quiet.db.prepare('SELECT status, summary FROM task_runs').get()).toEqual({ status: 'silent', summary: null });

    const always = fakeDeps({ jobs: () => [job('completed')], runs: () => run('completed'), reply: '[SILENT]' });
    always.db.prepare("INSERT INTO task_prefs (bot_id, job_id, report_to, notify, created_at) VALUES ('scout', 'j1', 'thread', 'always', 0)").run();
    await new RunCollector(always.d).tick();
    expect(always.notifyTask).toHaveBeenCalledWith('scout', 'j1', false);
  });

  it('pushes a failure unless the task says never', async () => {
    const f = fakeDeps({ jobs: () => [job('failed')], runs: () => run('failed'), reply: '' });
    await new RunCollector(f.d).tick();
    expect(f.notifyTask).toHaveBeenCalledWith('scout', 'j1', true);
    expect(f.db.prepare('SELECT status, error FROM task_runs').get()).toEqual({ status: 'failed', error: 'The run failed.' });

    const never = fakeDeps({ jobs: () => [job('failed')], runs: () => run('failed'), reply: '' });
    never.db.prepare("INSERT INTO task_prefs (bot_id, job_id, report_to, notify, created_at) VALUES ('scout', 'j1', 'thread', 'never', 0)").run();
    await new RunCollector(never.d).tick();
    expect(never.notifyTask).not.toHaveBeenCalled();
  });

  it('records runs that ended long before boot without a push', async () => {
    const f = fakeDeps({ jobs: () => [job('completed')], runs: () => run('completed'), reply: 'old news', now: 1_800_000_000_000 });
    await new RunCollector(f.d).tick();
    expect(f.notifyTask).not.toHaveBeenCalled();
    expect(f.db.prepare('SELECT COUNT(*) AS n FROM task_runs').get()).toEqual({ n: 1 });
  });
});

/** A WebSocket that answers JSON-RPC calls from a handler. */
function fakeWebSocket(handle: (method: string, params: unknown) => unknown): { Impl: typeof WebSocket; sockets: EventTarget[] } {
  const sockets: EventTarget[] = [];
  class FakeWs extends EventTarget {
    readyState = 0;
    url: string;
    constructor(url: string) {
      super();
      this.url = url;
      sockets.push(this);
      setTimeout(() => {
        this.readyState = 1;
        this.dispatchEvent(new Event('open'));
      }, 0);
    }
    send(text: string): void {
      const msg = JSON.parse(text) as { id: number; method: string; params: unknown };
      let reply: unknown;
      try {
        reply = { jsonrpc: '2.0', id: msg.id, result: handle(msg.method, msg.params) };
      } catch (err) {
        reply = { jsonrpc: '2.0', id: msg.id, error: { code: -32000, message: (err as Error).message } };
      }
      setTimeout(() => { this.dispatchEvent(new MessageEvent('message', { data: JSON.stringify(reply) })); }, 0);
    }
    close(): void {
      this.readyState = 3;
      this.dispatchEvent(new Event('close'));
    }
  }
  return { Impl: FakeWs as unknown as typeof WebSocket, sockets };
}

describe('the dashboard socket', () => {
  const dashboard = { configured: true, wsUrl: (p: string) => `ws://dash.test${p}?token=t` } as unknown as DashboardClient;

  it('answers calls and passes server events to listeners', async () => {
    const { Impl, sockets } = fakeWebSocket((method) => {
      if (method === 'groups.list') return { groups: [{ id: 'room-1' }] };
      throw new Error('unknown method');
    });
    const socket = new DashboardSocket(dashboard, { WebSocketImpl: Impl, timeoutMs: 1000 });
    await expect(socket.call('groups.list')).resolves.toEqual({ groups: [{ id: 'room-1' }] });
    await expect(socket.call('nope')).rejects.toMatchObject({ status: 400, code: 'hermes_rejected' });
    const seen: string[] = [];
    socket.onEvent((event) => { seen.push(event); });
    sockets[0]?.dispatchEvent(new MessageEvent('message', { data: JSON.stringify({ jsonrpc: '2.0', method: 'event', params: { type: 'groups.changed', payload: {} } }) }));
    expect(seen).toEqual(['groups.changed']);
    expect(sockets).toHaveLength(1);
    socket.close();
  });
});
