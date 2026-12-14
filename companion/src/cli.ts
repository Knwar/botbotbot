import { ConfigError, loadConfig } from './config.ts';
import { doctorExitCode, formatChecks, runDoctor } from './cli/doctor.ts';

/**
 * The companion CLI: `docker compose exec companion companion <cmd>` (spec §4).
 * The image's `companion` command runs `node /app/src/cli.ts`.
 */
const USAGE = `usage: companion <command>

commands:
  doctor    check Hermes, its keys, ntfy, the database, HTTPS and the model endpoint`;

const commands: Record<string, (args: string[]) => Promise<number>> = {
  doctor: async () => {
    const checks = await runDoctor({ config: loadConfig() });
    process.stdout.write(`${formatChecks(checks)}\n`);
    return doctorExitCode(checks);
  },
};

async function cli(argv: string[]): Promise<number> {
  const [name, ...args] = argv;
  if (name === undefined || name === '-h' || name === '--help' || name === 'help') {
    process.stdout.write(`${USAGE}\n`);
    return name === undefined ? 64 : 0;
  }
  const command = commands[name];
  if (command === undefined) {
    process.stderr.write(`unknown command: ${name}\n\n${USAGE}\n`);
    return 64; // EX_USAGE
  }
  try {
    return await command(args);
  } catch (err) {
    if (err instanceof ConfigError) {
      process.stderr.write(`invalid configuration: ${err.message}\n`);
      return 78;
    }
    throw err;
  }
}

cli(process.argv.slice(2)).then(
  (code) => { process.exitCode = code; },
  (err: unknown) => {
    process.stderr.write(`${err instanceof Error ? (err.stack ?? err.message) : String(err)}\n`);
    process.exitCode = 1;
  },
);
