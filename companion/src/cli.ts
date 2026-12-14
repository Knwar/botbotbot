import { parseArgs } from 'node:util';
import QRCode from 'qrcode';
import { doctorExitCode, formatChecks, runDoctor } from './cli/doctor.ts';
import { ConfigError, loadConfig, type Config } from './config.ts';
import { openDb, type Db } from './db/db.ts';
import { DEFAULT_PAIRING_TTL_MS, DeviceStore, MAX_PAIRING_TTL_MS, parseScopes, type Clock, type Scope } from './devices/devices.ts';

/**
 * The operator's commands, run in the container:
 *   docker compose exec companion companion <command>
 * They work on the same database file as the running service (WAL allows
 * both). A revoke made here closes the device's open streams in the service
 * within a few seconds (StreamRegistry.watch).
 */

export interface CliIo {
  out: (text: string) => void;
  err: (text: string) => void;
}

export interface CliDeps {
  config: Config;
  db: Db;
  now?: Clock;
}

const USAGE = `usage: companion <command>

  pair [--scopes chat,approve,admin] [--ttl 10m] [--name <label>] [--url <https url>]
        make a one-time pairing code and show it as a QR code
  devices
        list paired devices
  revoke <deviceId>
        revoke a device: its token stops working and its streams close
  doctor
        check Hermes, its keys, ntfy, the database, HTTPS and the model endpoint
`;

export class UsageError extends Error {
  override name = 'UsageError';
}

/** `90s`, `10m`, `1h` → milliseconds. */
export function parseDuration(s: string): number {
  const m = /^(\d+)(s|m|h)$/.exec(s.trim());
  if (m === null) throw new UsageError(`--ttl: "${s}" is not a duration like 90s, 10m or 1h`);
  const ms = Number(m[1]) * { s: 1000, m: 60_000, h: 3_600_000 }[m[2] as 's' | 'm' | 'h'];
  if (ms <= 0 || ms > MAX_PAIRING_TTL_MS) throw new UsageError('--ttl must be between 1s and 24h');
  return ms;
}

export function pairingLink(publicUrl: string, code: string): string {
  return `botbotbot://pair?u=${encodeURIComponent(publicUrl)}&c=${code}`;
}

function when(ms: number | null): string {
  return ms === null ? '-' : new Date(ms).toISOString().replace(/\.\d{3}Z$/, 'Z');
}

function table(rows: string[][]): string {
  const widths = rows[0]?.map((_, i) => Math.max(...rows.map((r) => (r[i] ?? '').length))) ?? [];
  return rows.map((r) => r.map((c, i) => c.padEnd(widths[i] ?? 0)).join('  ').trimEnd()).join('\n') + '\n';
}

/** Runs one command; returns the exit code. */
export async function runCli(argv: string[], deps: CliDeps, io: CliIo): Promise<number> {
  const [command, ...rest] = argv;
  const store = new DeviceStore(deps.db, deps.now);
  try {
    switch (command) {
      case 'pair': {
        const { values } = parseArgs({
          args: rest,
          options: { scopes: { type: 'string' }, ttl: { type: 'string' }, name: { type: 'string' }, url: { type: 'string' } },
          strict: true,
          allowPositionals: false,
        });
        let scopes: Scope[] | undefined;
        try {
          scopes = values.scopes === undefined ? undefined : parseScopes(values.scopes);
        } catch (e) {
          throw new UsageError(`--scopes: ${(e as Error).message}`);
        }
        if (scopes?.length === 0) throw new UsageError('--scopes needs at least one scope');
        const ttlMs = values.ttl === undefined ? DEFAULT_PAIRING_TTL_MS : parseDuration(values.ttl);
        const url = (values.url ?? deps.config.publicUrl)?.replace(/\/+$/, '') ?? null;
        if (url !== null && !url.startsWith('https://')) throw new UsageError('--url must be an https URL');
        const { code, expiresAt, scopes: granted } = store.createPairingCode({
          ...(scopes === undefined ? {} : { scopes }),
          ttlMs,
          ...(values.name === undefined ? {} : { label: values.name }),
        });
        if (url !== null) {
          const link = pairingLink(url, code);
          io.out(await QRCode.toString(link, { type: 'terminal', small: true, errorCorrectionLevel: 'M' }));
          io.out(`\nScan this with the botbotbot app, or paste:\n  URL:  ${url}\n  Code: ${code}\n  Link: ${link}\n`);
        } else {
          io.out(`Code: ${code}\n`);
          io.err('PUBLIC_URL is not set, so there is no QR code; pass --url https://<your companion> to get one.\n');
        }
        io.out(`Scopes: ${granted.join(', ')}. Single use, valid until ${when(expiresAt)}.\n`);
        return 0;
      }
      case 'devices': {
        if (rest.length > 0) throw new UsageError('devices takes no arguments');
        const devices = store.list();
        if (devices.length === 0) {
          io.out('No paired devices.\n');
          return 0;
        }
        io.out(
          table([
            ['ID', 'NAME', 'PLATFORM', 'SCOPES', 'LAST SEEN', 'REVOKED'],
            ...devices.map((d) => [d.id, d.name, d.platform, d.scopes.join(','), when(d.lastSeenAt), when(d.revokedAt)]),
          ]),
        );
        return 0;
      }
      case 'revoke': {
        const [id, ...extra] = rest;
        if (id === undefined || extra.length > 0) throw new UsageError('usage: companion revoke <deviceId>');
        const r = store.revoke(id, null);
        if (!r.found) {
          io.err(`No device with ID ${id}.\n`);
          return 1;
        }
        io.out(r.alreadyRevoked ? `${id} was already revoked.\n` : `Revoked ${id}.\n`);
        return 0;
      }
      case undefined:
      case 'help':
      case '--help':
      case '-h':
        io.out(USAGE);
        return command === undefined ? 64 : 0;
      default:
        throw new UsageError(`unknown command "${command}"`);
    }
  } catch (e) {
    if (e instanceof UsageError || (e as { code?: string }).code?.startsWith('ERR_PARSE_ARGS') === true) {
      io.err(`${(e as Error).message}\n\n${USAGE}`);
      return 64; // EX_USAGE
    }
    throw e;
  }
}

async function main(): Promise<void> {
  const argv = process.argv.slice(2);
  let config: Config;
  try {
    config = loadConfig();
  } catch (err) {
    if (!(err instanceof ConfigError)) throw err;
    process.stderr.write(`invalid configuration: ${err.message}\n`);
    process.exitCode = 78; // EX_CONFIG
    return;
  }
  // doctor checks the database itself, so it runs before the CLI opens it.
  if (argv[0] === 'doctor') {
    if (argv.length > 1) {
      process.stderr.write(`doctor takes no arguments\n\n${USAGE}`);
      process.exitCode = 64;
      return;
    }
    const checks = await runDoctor({ config });
    process.stdout.write(`${formatChecks(checks)}\n`);
    process.exitCode = doctorExitCode(checks);
    return;
  }
  const db = openDb(config.dbPath);
  try {
    process.exitCode = await runCli(argv, { config, db }, {
      out: (t) => process.stdout.write(t),
      err: (t) => process.stderr.write(t),
    });
  } finally {
    db.close();
  }
}

if (import.meta.main) {
  main().catch((err: unknown) => {
    process.stderr.write(`companion: ${err instanceof Error ? err.message : String(err)}\n`);
    process.exit(1);
  });
}
