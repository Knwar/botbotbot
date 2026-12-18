import { existsSync, mkdtempSync, rmSync, writeFileSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
import Database from 'better-sqlite3';
import { afterEach, beforeEach, describe, expect, it } from 'vitest';
import { createdTables, loadMigrations, migrate, MigrationError, openDb, schemaVersion, type Migration } from '../../src/db/db.ts';

/** The §3 schema: every table and its columns, as the spec lists them. */
const SPEC_SCHEMA: Record<string, string[]> = {
  devices: ['id', 'name', 'platform', 'scopes', 'token_hash', 'prev_token_hash', 'prev_valid_until', 'created_at', 'last_seen_at', 'rotated_at', 'revoked_at'],
  pairing_codes: ['code_hash', 'scopes', 'expires_at', 'used_at'],
  bots: ['id', 'display_name', 'color', 'avatar', 'hidden', 'role'],
  runs: ['run_id', 'hermes_run_id', 'bot_id', 'session_id', 'origin', 'status', 'created_by_device', 'idempotency_key', 'correlation_id', 'upstream_last_event_id', 'created_at', 'ended_at', 'last_seq'],
  events: ['seq', 'bot_id', 'run_id', 'kind', 'payload', 'created_at'],
  inbox_items: ['id', 'bot_id', 'run_id', 'kind', 'prompt_id', 'execution_generation', 'summary', 'payload', 'risk', 'answer_route', 'status', 'created_at', 'expires_at', 'resolved_at', 'resolved_by_device', 'resolution'],
  push_registrations: ['device_id', 'provider', 'endpoint', 'webpush_keys', 'updated_at'],
  action_tokens: ['token_hash', 'device_id', 'inbox_item_id', 'choice', 'expires_at', 'used_at'],
  push_log: ['msg_id', 'device_id', 'inbox_item_id', 'sent_at', 'acked_at'],
  audit_log: ['id', 'at', 'device_id', 'action', 'target', 'detail'],
  bot_messages: ['id', 'bot_id', 'body', 'created_at', 'attached_at'],
  task_prefs: ['bot_id', 'job_id', 'report_to', 'notify', 'prompt', 'chat_session_id', 'created_at'],
  task_runs: ['bot_id', 'job_id', 'session_id', 'status', 'started_at', 'ended_at', 'summary', 'error', 'notified_at'],
  scheduler_pauses: ['bot_id', 'job_id', 'paused_at'],
  config_revisions: ['id', 'profile', 'yaml', 'saved_at', 'device_id'],
  bot_appearance: ['bot_id', 'avatar_seed', 'avatar_image', 'background', 'updated_at'],
  chat_backgrounds: ['bot_id', 'session_id', 'background', 'updated_at'],
  appearance_images: ['id', 'bot_id', 'type', 'size', 'created_at'],
  pairing_requests: ['bot_id', 'platform', 'request_id', 'user_id', 'user_name', 'first_seen_at', 'last_seen_at', 'status', 'closed_at', 'closed_by_device'],
  chat_settings: ['bot_id', 'session_id', 'provider', 'model', 'reasoning_effort', 'locked', 'updated_at'],
  hermes_auth: ['id', 'kind', 'sealed', 'user_name', 'provider', 'expires_at', 'updated_at'],
  hermes_consents: ['name', 'granted_at', 'device_id'],
};

const hash = (n: number) => Buffer.alloc(32, n);

describe('migrations create the §3 schema', () => {
  const db = openDb(':memory:');

  it('has every table with exactly the spec columns', () => {
    const tables = (db.prepare("SELECT name FROM sqlite_schema WHERE type = 'table' AND name NOT LIKE 'sqlite_%' ORDER BY name").all() as { name: string }[]).map((t) => t.name);
    expect(tables).toEqual(Object.keys(SPEC_SCHEMA).sort());
    for (const [table, columns] of Object.entries(SPEC_SCHEMA)) {
      const cols = (db.prepare(`SELECT name FROM pragma_table_info(?)`).all(table) as { name: string }[]).map((c) => c.name);
      expect(cols, table).toEqual(columns);
    }
  });

  it('sets user_version to the latest migration and WAL-ready pragmas', () => {
    expect(schemaVersion(db)).toBe(loadMigrations().at(-1)?.version);
    expect(db.pragma('foreign_keys', { simple: true })).toBe(1);
  });

  it('keys runs by (bot_id, run_id) and keeps hermes_run_id nullable', () => {
    const ins = db.prepare("INSERT INTO runs (run_id, bot_id, origin, status, created_at) VALUES (?, ?, 'chat', 'running', 0)");
    ins.run('chat:s:1', 'default');
    ins.run('chat:s:1', 'work');
    expect(() => ins.run('chat:s:1', 'default')).toThrow(/UNIQUE/);
    expect(() => db.prepare("INSERT INTO runs (run_id, bot_id, origin, status, created_at) VALUES ('r', 'b', 'run', 'queued', 0)").run()).toThrow(/CHECK/);
  });

  it('de-duplicates inbox items by (run_id, kind, prompt_id)', () => {
    const ins = db.prepare("INSERT INTO inbox_items (id, bot_id, run_id, kind, prompt_id, summary, payload, status, created_at) VALUES (?, 'b', 'r1', 'approval', 'p1', 's', '{}', 'pending', 0)");
    ins.run('i1');
    expect(() => ins.run('i2')).toThrow(/UNIQUE/);
    expect(() => db.prepare("INSERT INTO inbox_items (id, bot_id, kind, summary, payload, status, created_at) VALUES ('i3', 'b', 'approval', 's', 'not json', 'pending', 0)").run()).toThrow(/CHECK/);
  });

  it('enforces token hashes, scopes and cascades from devices', () => {
    const dev = db.prepare("INSERT INTO devices (id, name, platform, scopes, token_hash, created_at) VALUES (?, 'p', 'android', ?, ?, 0)");
    dev.run('d1', 'chat,approve,admin', hash(1));
    expect(() => dev.run('d2', 'chat', hash(1))).toThrow(/UNIQUE/);
    expect(() => dev.run('d3', 'chat', Buffer.alloc(8))).toThrow(/CHECK/);
    expect(() => dev.run('d4', 'chat;drop', hash(4))).toThrow(/CHECK/);

    db.prepare("INSERT INTO action_tokens (token_hash, device_id, inbox_item_id, choice, expires_at) VALUES (?, 'd1', 'i1', 'once', 0)").run(hash(9));
    expect(() => db.prepare("INSERT INTO action_tokens (token_hash, device_id, inbox_item_id, choice, expires_at) VALUES (?, 'nope', 'i1', 'once', 0)").run(hash(8))).toThrow(/FOREIGN KEY/);
    db.prepare("DELETE FROM devices WHERE id = 'd1'").run();
    expect(db.prepare('SELECT count(*) AS n FROM action_tokens').get()).toEqual({ n: 0 });
  });
});

describe('migrate', () => {
  let dir: string;
  beforeEach(() => { dir = mkdtempSync(join(tmpdir(), 'companion-db-')); });
  afterEach(() => { rmSync(dir, { recursive: true, force: true }); });

  const m = (version: number, sql: string): Migration => ({ version, name: `m${String(version)}`, sql });

  it('is idempotent across boots and only backs up an existing schema', () => {
    const path = join(dir, 'c.db');
    openDb(path).close();
    expect(existsSync(`${path}.bak-0`)).toBe(false);
    const db = openDb(path);
    expect(schemaVersion(db)).toBe(loadMigrations().length);
    db.close();
  });

  it('copies the file to .bak-<version> before migrating it', () => {
    const path = join(dir, 'c.db');
    const v1 = [m(1, 'CREATE TABLE t (x INTEGER);')];
    const db = new Database(path);
    db.pragma('journal_mode = WAL');
    migrate(db, v1, { backupPath: path });
    db.prepare('INSERT INTO t VALUES (42)').run();
    expect(migrate(db, [...v1, m(2, 'ALTER TABLE t ADD COLUMN y TEXT;')], { backupPath: path })).toEqual({ from: 1, to: 2 });
    db.close();

    const bak = new Database(`${path}.bak-1`, { readonly: true });
    expect(schemaVersion(bak)).toBe(1);
    expect(bak.prepare('SELECT x FROM t').all()).toEqual([{ x: 42 }]);
    bak.close();
  });

  it('rolls back every pending migration when one fails', () => {
    const db = new Database(':memory:');
    expect(() => migrate(db, [m(1, 'CREATE TABLE a (x);'), m(2, 'CREATE TABLE oops (;')])).toThrow();
    expect(schemaVersion(db)).toBe(0);
    expect(db.prepare("SELECT count(*) AS n FROM sqlite_schema WHERE name = 'a'").get()).toEqual({ n: 0 });
  });

  it('refuses a database newer than this companion', () => {
    const db = new Database(':memory:');
    db.pragma('user_version = 7');
    expect(() => migrate(db, [m(1, 'SELECT 1;')])).toThrow(MigrationError);
  });

  it('rejects badly named or gapped migration files', () => {
    writeFileSync(join(dir, '001_a.sql'), '');
    writeFileSync(join(dir, '003_c.sql'), '');
    expect(() => loadMigrations(dir)).toThrow(/without gaps/);
    writeFileSync(join(dir, '2_b.sql'), '');
    expect(() => loadMigrations(dir)).toThrow(/bad migration file name/);
  });
});

describe('databases from the parallel lines (005 appearance, chat_settings, hermes_connection)', () => {
  let dir: string;
  beforeEach(() => { dir = mkdtempSync(join(tmpdir(), 'companion-db-')); });
  afterEach(() => { rmSync(dir, { recursive: true, force: true }); });

  const all = loadMigrations();
  const named = (name: string): Migration => {
    const found = all.find((x) => x.name === name);
    if (found === undefined) throw new Error(name);
    return found;
  };
  const tables = (db: Database.Database) =>
    (db.prepare("SELECT name FROM sqlite_schema WHERE type = 'table' AND name NOT LIKE 'sqlite_%' ORDER BY name").all() as { name: string }[]).map((t) => t.name);

  /** A database as one line left it: 001..004, then that line's own migrations numbered from 005. */
  const lineDb = (path: string, own: string[]) => {
    const db = new Database(path);
    const line = [...all.filter((x) => x.version <= 4), ...own.map((name, i) => ({ ...named(name), version: 5 + i }))];
    migrate(db, line);
    expect(schemaVersion(db)).toBe(4 + own.length);
    return db;
  };

  it('numbers them 005..008 after the shared 004', () => {
    expect(all.filter((x) => x.version >= 5).map((x) => `${String(x.version).padStart(3, '0')}_${x.name}`)).toEqual([
      '005_appearance',
      '006_pairing_requests',
      '007_chat_settings',
      '008_hermes_connection',
    ]);
    expect(createdTables(named('appearance').sql)).toEqual(['bot_appearance', 'chat_backgrounds', 'appearance_images']);
  });

  it('upgrades a chat-settings database (at 5) without running chat_settings again, keeping its rows', () => {
    const path = join(dir, 'a.db');
    const db = lineDb(path, ['chat_settings']);
    db.prepare("INSERT INTO chat_settings (bot_id, session_id, model, updated_at) VALUES ('default', 's1', 'm', 1)").run();
    db.close();

    const up = openDb(path);
    expect(schemaVersion(up)).toBe(all.length);
    expect(tables(up)).toEqual(Object.keys(SPEC_SCHEMA).sort());
    expect(up.prepare('SELECT model FROM chat_settings').all()).toEqual([{ model: 'm' }]);
    expect(existsSync(`${path}.bak-5`)).toBe(true);
    up.close();
    // And again: nothing left to run.
    const again = openDb(path);
    expect(schemaVersion(again)).toBe(all.length);
    again.close();
  });

  it('upgrades an existing-Hermes database (at 5) without running hermes_connection again, keeping the sign-in', () => {
    const path = join(dir, 'c.db');
    const db = lineDb(path, ['hermes_connection']);
    db.prepare("INSERT INTO hermes_auth (id, kind, sealed, updated_at) VALUES (1, 'token', 'x', 1)").run();
    db.prepare("INSERT INTO hermes_consents (name, granted_at) VALUES ('share_endpoints', 1)").run();
    db.close();

    const up = openDb(path);
    expect(schemaVersion(up)).toBe(all.length);
    expect(tables(up)).toEqual(Object.keys(SPEC_SCHEMA).sort());
    expect(up.prepare('SELECT kind, sealed FROM hermes_auth').all()).toEqual([{ kind: 'token', sealed: 'x' }]);
    expect(up.prepare('SELECT count(*) AS n FROM hermes_consents').get()).toEqual({ n: 1 });
    up.close();
  });

  it('upgrades an appearance-and-pairing database (at 6) by running only 007 and 008', () => {
    const path = join(dir, 'b.db');
    const db = lineDb(path, ['appearance', 'pairing_requests']);
    db.prepare("INSERT INTO bot_appearance (bot_id, avatar_seed, updated_at) VALUES ('default', 'seed', 1)").run();
    db.close();

    const applied: string[][] = [];
    const up = openDb(path, { log: { info: (o: object) => { const a = (o as { applied?: string[] }).applied; if (a) applied.push(a); }, warn: () => undefined } as never });
    expect(applied).toEqual([['007_chat_settings', '008_hermes_connection']]);
    expect(tables(up)).toEqual(Object.keys(SPEC_SCHEMA).sort());
    expect(up.prepare('SELECT avatar_seed FROM bot_appearance').all()).toEqual([{ avatar_seed: 'seed' }]);
    up.close();
  });

  it('leaves a database that was at 004 on the usual path', () => {
    const db = new Database(':memory:');
    migrate(db, all.filter((x) => x.version <= 4));
    expect(migrate(db, all)).toEqual({ from: 4, to: all.length });
    expect(tables(db)).toEqual(Object.keys(SPEC_SCHEMA).sort());
  });
});
