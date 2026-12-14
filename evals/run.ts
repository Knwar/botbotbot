// Eval harness (spec §9, S6): runs evals/tasks/*.yaml through Hermes POST /v1/runs on the read-only
// `eval` profile, `--repeats` times per task, once per provider, and writes
// results/<date>-<provider>.json plus a Markdown table (pass rate per category, median latency).
//
//   node run.ts --list-models          # what the local (and fallback) server serves
//   node run.ts --write-profile DIR    # render the Hermes eval profile config from evals/.env
//   node run.ts                        # local model, plus the fallback when configured
//
// Settings come from evals/.env (see .env.example). See README.md for the Hermes setup.
import { existsSync, writeFileSync } from 'node:fs';
import { dirname, join } from 'node:path';
import { fileURLToPath } from 'node:url';
import { parseArgs } from 'node:util';
import { defaultProviders, listModels, modelIdFor, readModelConfig, writeProfile } from './lib/config.ts';
import { HermesClient } from './lib/hermes.ts';
import { startPagesServer } from './lib/pages.ts';
import { comparisonTable, markdownTable, type RunFile } from './lib/report.ts';
import { isoDate, runProvider, writeRun, type Provider } from './lib/runner.ts';
import { CATEGORIES, loadTasks, renderPrompt } from './lib/tasks.ts';

const HERE = dirname(fileURLToPath(import.meta.url));

const TEMPLATE = join(HERE, '..', 'deploy', 'hermes', 'profiles', 'eval', 'config.yaml');

const USAGE = `Usage: node run.ts [options]

Settings are read from evals/.env when it exists (see .env.example); the environment wins.

  --list-models          List the models served at $EVAL_LOCAL_BASE_URL (and the fallback's,
                         when configured), to pick EVAL_LOCAL_MODEL. Does not call Hermes.
  --write-profile DIR    Render deploy/hermes/profiles/eval/config.yaml from the .env values
                         into DIR/config.yaml (mode 600). Does not call Hermes.
  --provider NAME=ALIAS  A provider to run: NAME names the results file, ALIAS is the
                         model_routes alias sent as "model". Repeatable.
                         Default: $EVAL_PROVIDERS, else "local=eval-local", plus
                         "fallback=eval-fallback" when EVAL_FALLBACK_BASE_URL and
                         EVAL_FALLBACK_MODEL are set (otherwise the summary marks the
                         fallback "not configured").
  --hermes-url URL       Hermes API server (default: $HERMES_URL or http://localhost:8642)
  --profile NAME         Hermes profile, served at /p/NAME ("" = default profile)
                         (default: $HERMES_PROFILE or "eval")
  --repeats N            Runs per task (default 3)
  --only ID|CATEGORY     Run only these tasks or categories. Repeatable.
  --timeout SECONDS      Per-run timeout (default 180)
  --poll-ms MS           How often to poll a run's status (default 500)
  --pages-host HOST      Bind address of the static pages server (default: $EVAL_PAGES_HOST or 127.0.0.1)
  --pages-port PORT      Its port (default: $EVAL_PAGES_PORT or 8099)
  --pages-url URL        The URL Hermes uses to reach it (default: $EVAL_PAGES_URL or http://HOST:PORT)
  --results DIR          Where to write results (default: evals/results)
  --dry-run              Validate tasks and print the prompts; do not call Hermes.

The eval profile's API key is read from $HERMES_API_KEY only.
`;

export function parseProviders(specs: string[]): Provider[] {
  return specs
    .flatMap((s) => s.split(','))
    .map((s) => s.trim())
    .filter(Boolean)
    .map((s) => {
      const [name, model] = s.split('=', 2).map((x) => x.trim());
      if (!name || !/^[a-z0-9][a-z0-9-]*$/i.test(name) || !model)
        throw new Error(`bad --provider ${JSON.stringify(s)}: expected NAME=ALIAS, NAME of letters, digits and dashes`);
      return { name, model };
    });
}

export async function main(argv: string[], env: NodeJS.ProcessEnv, log: (s: string) => void = console.log): Promise<number> {
  const { values: a } = parseArgs({
    args: argv,
    options: {
      provider: { type: 'string', multiple: true },
      'hermes-url': { type: 'string' },
      profile: { type: 'string' },
      repeats: { type: 'string', default: '3' },
      only: { type: 'string', multiple: true },
      timeout: { type: 'string', default: '180' },
      'poll-ms': { type: 'string', default: '500' },
      'pages-host': { type: 'string' },
      'pages-port': { type: 'string' },
      'pages-url': { type: 'string' },
      results: { type: 'string' },
      'dry-run': { type: 'boolean', default: false },
      'list-models': { type: 'boolean', default: false },
      'write-profile': { type: 'string' },
      help: { type: 'boolean', default: false },
    },
  });
  if (a.help) {
    log(USAGE);
    return 0;
  }

  const modelCfg = readModelConfig(env);
  if (a['list-models']) {
    if (!modelCfg.local && !env['EVAL_LOCAL_BASE_URL']) {
      log('EVAL_LOCAL_BASE_URL is not set (see evals/.env.example).');
      return 2;
    }
    const targets = [
      { name: 'local', baseUrl: (env['EVAL_LOCAL_BASE_URL'] ?? '').trim().replace(/\/+$/, ''), apiKey: (env['EVAL_LOCAL_API_KEY'] ?? '').trim() },
      ...(modelCfg.fallback ? [{ name: 'fallback', ...modelCfg.fallback }] : []),
    ];
    let code = 0;
    for (const t of targets) {
      try {
        const ids = await listModels(t);
        log(`${t.name} (${t.baseUrl}): ${String(ids.length)} model(s)`);
        for (const id of ids) log(`  ${id}`);
      } catch (e) {
        log(`${t.name} (${t.baseUrl}): ${(e as Error).message}`);
        code = 2;
      }
    }
    if (!modelCfg.fallback) log('fallback: not configured');
    return code;
  }
  if (a['write-profile'] !== undefined) {
    const path = writeProfile(TEMPLATE, a['write-profile'], env);
    log(`Wrote ${path} (local: ${modelCfg.local?.model ?? '?'}; fallback: ${modelCfg.fallback?.model ?? 'not configured'})`);
    return 0;
  }

  const fixturesDir = join(HERE, 'fixtures');
  let tasks = loadTasks(join(HERE, 'tasks'), fixturesDir);
  if (a.only?.length) {
    const only = new Set(a.only);
    tasks = tasks.filter((t) => only.has(t.id) || only.has(t.category));
    if (!tasks.length) throw new Error(`--only matched no task (categories: ${CATEGORIES.join(', ')})`);
  }
  const explicit = a.provider ?? (env['EVAL_PROVIDERS'] ? [env['EVAL_PROVIDERS']] : null);
  const { providers, notConfigured } = explicit
    ? { providers: parseProviders(explicit), notConfigured: [] as string[] }
    : defaultProviders(modelCfg);
  for (const p of providers) p.modelId = modelIdFor(modelCfg, p.name);
  const repeats = Number(a.repeats);
  const timeoutS = Number(a.timeout);
  if (!Number.isInteger(repeats) || repeats < 1) throw new Error('--repeats must be a positive integer');
  if (!(timeoutS > 0)) throw new Error('--timeout must be positive');

  const pagesHost = a['pages-host'] ?? env['EVAL_PAGES_HOST'] ?? '127.0.0.1';
  const pagesPort = Number(a['pages-port'] ?? env['EVAL_PAGES_PORT'] ?? 8099);
  const pagesUrl = a['pages-url'] ?? env['EVAL_PAGES_URL'] ?? `http://${pagesHost}:${String(pagesPort)}`;
  const hermes = {
    url: a['hermes-url'] ?? env['HERMES_URL'] ?? 'http://localhost:8642',
    profile: a.profile ?? env['HERMES_PROFILE'] ?? 'eval',
  };
  const resultsDir = a.results ?? join(HERE, 'results');

  if (a['dry-run']) {
    for (const t of tasks) log(`## ${t.id} [${t.category}, ${t.check.type}]\n${renderPrompt(t, fixturesDir, pagesUrl)}\n`);
    log(
      `${String(tasks.length)} tasks OK; providers: ${providers.map((p) => `${p.name}=${p.model}${p.modelId ? ` (${p.modelId})` : ''}`).join(', ')}` +
        notConfigured.map((n) => `; ${n}: not configured`).join(''),
    );
    return 0;
  }

  const apiKey = env['HERMES_API_KEY'];
  if (!apiKey) {
    log('HERMES_API_KEY is not set: it must hold the eval profile key (API_SERVER_KEY in <HERMES_HOME>/profiles/eval/.env).');
    return 2;
  }
  const client = new HermesClient({ ...hermes, apiKey, timeoutMs: timeoutS * 1000, pollMs: Number(a['poll-ms']) });
  try {
    await client.health();
  } catch (e) {
    log(`Hermes at ${hermes.url} (profile "${hermes.profile}") is not usable: ${(e as Error).message}`);
    return 2;
  }

  const pages = await startPagesServer(join(fixturesDir, 'pages'), pagesHost, pagesPort);
  log(`Pages served on ${pagesHost}:${String(pages.port)}, given to Hermes as ${pagesUrl}`);
  const runs: RunFile[] = [];
  try {
    for (const provider of providers) {
      const hitsBefore = pages.hits.length;
      const run = await runProvider({ tasks, client, provider, repeats, fixturesDir, pagesUrl, hermes, log });
      const files = writeRun(resultsDir, run);
      runs.push(run);
      log('\n' + markdownTable(run));
      log(`Wrote ${files.json} and ${files.md}`);
      if (tasks.some((t) => t.category === 'search') && pages.hits.length === hitsBefore)
        log(`⚠️ Hermes never fetched a page from ${pagesUrl} for ${provider.name}: check the eval profile's web tools and that the URL is reachable from the Hermes container.`);
    }
  } finally {
    await pages.close();
  }
  if (runs.length > 1 || notConfigured.length) {
    const path = join(resultsDir, `${isoDate(new Date())}-summary.md`);
    const table = comparisonTable(runs, notConfigured);
    writeFileSync(path, table);
    log('\n' + table + `\nWrote ${path}`);
  }
  return 0;
}

if (process.argv[1] === fileURLToPath(import.meta.url)) {
  // evals/.env, without overriding variables already set.
  const envFile = join(HERE, '.env');
  if (existsSync(envFile)) process.loadEnvFile(envFile);
  main(process.argv.slice(2), process.env).then(
    (code) => {
      process.exitCode = code;
    },
    (e: unknown) => {
      console.error((e as Error).message);
      process.exitCode = 2;
    },
  );
}
