import { existsSync, mkdirSync, readdirSync, readFileSync } from 'node:fs';
import { dirname, join } from 'node:path';
import { fileURLToPath } from 'node:url';
import Database from 'better-sqlite3';
import type { Logger } from 'pino';

export type Db = Database.Database;

export const MIGRATIONS_DIR = fileURLToPath(new URL('./migrations/', import.meta.url));

export interface Migration {
  version: number;
  name: string;
  sql: string;
}

export class MigrationError extends Error {
  override name = 'MigrationError';
}

const FILE = /^(\d{3})_([a-z0-9_]+)\.sql$/;

/** Numbered SQL files `NNN_name.sql`, in order, numbered 1..n with no gaps. */
export function loadMigrations(dir: string = MIGRATIONS_DIR): Migration[] {
  const migrations = readdirSync(dir)
    .filter((f) => f.endsWith('.sql'))
    .map((file) => {
      const m = FILE.exec(file);
      if (m === null) throw new MigrationError(`bad migration file name: ${file} (want NNN_name.sql)`);
      return { version: Number(m[1]), name: m[2] ?? '', sql: readFileSync(join(dir, file), 'utf8') };
    })
    .sort((a, b) => a.version - b.version);
  migrations.forEach((m, i) => {
    if (m.version !== i + 1) {
      throw new MigrationError(`migrations must be numbered 001..n without gaps; found ${String(m.version).padStart(3, '0')} at position ${String(i + 1)}`);
    }
  });
  return migrations;
}

export interface OpenDbOptions {
  log?: Pick<Logger, 'info' | 'warn'>;
  migrations?: Migration[];
}

/**
 * Opens the companion's SQLite file (WAL, foreign keys on) and brings it to
 * the latest schema (§3): pending migrations run at boot in one transaction,
 * tracked with PRAGMA user_version. Before any migration runs on an existing
 * file it is copied to `<file>.bak-<version>`.
 */
export function openDb(path: string, opts: OpenDbOptions = {}): Db {
  const memory = path === ':memory:';
  if (!memory) mkdirSync(dirname(path), { recursive: true });
  const db = new Database(path);
  try {
    db.pragma('journal_mode = WAL');
    db.pragma('synchronous = NORMAL');
    db.pragma('foreign_keys = ON');
    db.pragma('busy_timeout = 5000');
    migrate(db, opts.migrations ?? loadMigrations(), { ...opts, backupPath: memory ? null : path });
    return db;
  } catch (err) {
    db.close();
    throw err;
  }
}

export function schemaVersion(db: Db): number {
  return db.pragma('user_version', { simple: true }) as number;
}

/**
 * Migrations written on three parallel lines, each first numbered 005:
 * appearance (with 006 pairing_requests), chat_settings and hermes_connection.
 * They are now 005..008. A database made by one of those lines is at
 * user_version 5 or 6 but holds only its own line's tables, so for these
 * migrations, once a database is at 5 or later, whether one has run is read
 * from the tables it creates rather than from user_version: the ones missing
 * run, the ones present are never run twice.
 */
const PARALLEL = new Set(['appearance', 'pairing_requests', 'chat_settings', 'hermes_connection']);
const PARALLEL_FROM = 5;

/** The tables a migration creates. */
export function createdTables(sql: string): string[] {
  return [...sql.matchAll(/CREATE\s+TABLE\s+(?:IF\s+NOT\s+EXISTS\s+)?([A-Za-z_][A-Za-z0-9_]*)/gi)].map((m) => m[1] ?? '');
}

function hasTables(db: Db, m: Migration): boolean {
  const tables = createdTables(m.sql);
  if (tables.length === 0) throw new MigrationError(`migration ${m.name} creates no table; it cannot be told apart by its tables`);
  const has = db.prepare("SELECT 1 FROM sqlite_schema WHERE type = 'table' AND name = ?");
  return tables.every((t) => has.get(t) !== undefined);
}

export function migrate(
  db: Db,
  migrations: Migration[],
  opts: OpenDbOptions & { backupPath?: string | null } = {},
): { from: number; to: number } {
  const from = schemaVersion(db);
  const latest = migrations.at(-1)?.version ?? 0;
  if (from > latest) {
    throw new MigrationError(
      `database is at schema ${String(from)}, newer than this companion knows (${String(latest)}); refusing to start`,
    );
  }
  const pending = migrations.filter((m) => {
    // A database from one of the parallel lines: what it holds decides, not its number.
    if (from >= PARALLEL_FROM && PARALLEL.has(m.name)) return !hasTables(db, m);
    return m.version > from;
  });
  if (pending.length === 0) {
    if (from < latest) db.pragma(`user_version = ${String(latest)}`);
    return { from, to: latest };
  }

  if (opts.backupPath != null && from > 0) {
    const bak = `${opts.backupPath}.bak-${String(from)}`;
    if (existsSync(bak)) {
      opts.log?.warn({ backup: bak }, 'backup for this schema version already exists; keeping it');
    } else {
      // VACUUM INTO gives a consistent copy even with a WAL that has not been checkpointed.
      db.prepare('VACUUM INTO ?').run(bak);
      opts.log?.info({ backup: bak }, 'database backed up before migrating');
    }
  }

  db.transaction(() => {
    for (const m of pending) db.exec(m.sql);
    db.pragma(`user_version = ${String(latest)}`);
  }).immediate();

  const fkProblems = db.pragma('foreign_key_check') as unknown[];
  if (fkProblems.length > 0) {
    throw new MigrationError(`foreign key check failed after migrating: ${JSON.stringify(fkProblems.slice(0, 5))}`);
  }
  opts.log?.info({ from, to: latest, applied: pending.map((m) => `${String(m.version).padStart(3, '0')}_${m.name}`) }, 'database migrated');
  return { from, to: latest };
}
