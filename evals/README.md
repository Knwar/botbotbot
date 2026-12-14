# Evals (spike S6)

How well does a model do the bot's everyday jobs? 40 fixed tasks, each run 3 times through
Hermes `POST /v1/runs` on a read-only `eval` profile, once per provider (the local model and
the fallback). Routines whose category scores below the bar use the fallback provider (spec §9).

**Status:** the local model only for now (oMLX serving a Qwen3-family model on a Mac on the
tailnet). No fallback provider is chosen: its slot is off and the summary marks it "not
configured". The first real run is **pending** the Compose stack (card "Compose v0 stack") and
the oMLX host, port and model id.

| Folder / file | What it holds |
|---|---|
| `tasks/*.yaml` | The tasks: 12 triage, 10 scheduling, 10 search+answer, 8 summarise |
| `fixtures/mail/` | Emails for triage (inlined into the prompt) |
| `fixtures/pages/` | A small fixed website for search+answer, served by `run.ts` |
| `fixtures/docs/` | Documents for summarise (inlined into the prompt) |
| `run.ts`, `lib/` | The harness |
| `results/` | `<date>-<provider>.json`, `<date>-<provider>.md`, and `<date>-summary.md` when several providers ran (date in UTC) |
| `test/` | Unit and end-to-end tests against a stub Hermes (`test/stub-hermes.ts`) |

## Task format

```yaml
- id: sched-01-tomorrow-3pm          # lower-case, unique
  category: scheduling                # triage | scheduling | search | summarise
  prompt: |                           # {{PAGES_URL}} is replaced with the pages server's URL
    ...
  fixtures: []                        # paths under fixtures/; pages/... are served, others inlined
  check:
    type: json_match                  # json_match | regex | contains | manual
    expected: { date: '2026-12-15', time: '15:00', timezone: Europe/London }
```

- `json_match`: the answer's JSON object (a ```json block, the whole answer, or the outermost
  `{...}`) must contain every expected key with the same value; strings compare trimmed and
  case-insensitively, extra keys are fine.
- `regex`: `expected` is a JavaScript pattern; optional `flags` (e.g. `i`).
- `contains`: every entry must appear (case-insensitive); an entry that is a list passes if any
  of its strings appears.
- `manual`: `expected` is a rubric for a person; these attempts are reported as "Manual" and are
  left out of the pass rate.

An attempt whose run fails, is cancelled, times out or errors counts as a failure. Median
latency is over completed attempts: client wall time from `POST /v1/runs` until the poll sees
the run finished (polling every 500 ms, so up to ~0.5 s coarse). Hermes's own
`updated_at - created_at` is kept per attempt as `serverLatencyMs`.

## Model setup

Nothing about the model is hard-coded. `run.ts` reads `evals/.env` (copy `.env.example`; real
environment variables win):

| Variable | What |
|---|---|
| `EVAL_LOCAL_BASE_URL` | OpenAI-compatible base URL up to `/v1` (oMLX on the Mac) |
| `EVAL_LOCAL_MODEL` | The model id exactly as `GET /v1/models` lists it |
| `EVAL_LOCAL_API_KEY` | Only if the server asks for one |
| `EVAL_FALLBACK_BASE_URL`, `_MODEL`, `_API_KEY` | Any OpenAI-compatible provider. Off while base URL or model is empty |
| `HERMES_URL`, `HERMES_PROFILE`, `HERMES_API_KEY` | The eval profile's API server and key |

Steps:

1. Find the Mac running oMLX and its port; set `EVAL_LOCAL_BASE_URL`.
2. `node run.ts --list-models` lists what the server serves (and the fallback's, when set);
   copy the id into `EVAL_LOCAL_MODEL`.
3. `node run.ts --write-profile ../deploy/data/hermes/profiles/eval` renders the eval profile
   config from the template `deploy/hermes/profiles/eval/config.yaml` (git-ignored output,
   mode 600, since it may hold keys). The fallback route is left out unless configured. The
   Compose card mounts it as `<HERMES_HOME>/profiles/eval/config.yaml`.
4. Run the harness (below). With no `--provider`, it runs `local=eval-local`, and
   `fallback=eval-fallback` only when the fallback is set; otherwise `<date>-summary.md` has a
   "fallback: not configured" column. Each results file records the alias and the real model id.

## Running

```sh
cd evals
corepack pnpm install
corepack pnpm lint && corepack pnpm typecheck && corepack pnpm test
node run.ts --dry-run                      # validate the tasks, print every prompt and the providers
node run.ts --list-models                  # models at EVAL_LOCAL_BASE_URL
node run.ts                                # local (and fallback when configured)
node run.ts --help                         # all options (--only, --repeats, --timeout, ...)
```

Against the stub, without Hermes:

```sh
HERMES_API_KEY=stub-key node test/stub-hermes.ts 18642 &
HERMES_API_KEY=stub-key node run.ts --hermes-url http://127.0.0.1:18642 --results /tmp/eval-smoke
```

The key is read only from `HERMES_API_KEY` and is never written to the results.

## What Hermes needs (set up with the Compose stack)

Checked against hermes-agent's `gateway/platforms/api_server.py`; confirm on the pinned tag.

1. **A named profile `eval`** (served at `/p/eval/...` with `gateway.multiplex_profiles: true`).
   Its key is `API_SERVER_KEY` in `<HERMES_HOME>/profiles/eval/.env`: pass it as `HERMES_API_KEY`.
2. **Read-only tools**: in that profile, `platform_toolsets: { api_server: [web] }` (only
   `web_search` and `web_extract`: no terminal, files, browser, memory or cron). The harness
   denies any approval request and reports it under the table, since a read-only profile
   should never raise one.
3. **Model aliases.** Hermes picks the provider per request from the `model` field through
   `platforms.api_server.extra.model_routes`; there is no per-request `provider` field. The
   harness sends `model: eval-local` (and `model: eval-fallback` when configured); the routes
   are in `deploy/hermes/profiles/eval/config.yaml`, filled from `.env` by `--write-profile`.
   Use other aliases with `--provider NAME=ALIAS` (NAME names the results file).
4. **Pages reachable from Hermes** for the search tasks: `web_extract` must be able to fetch
   `EVAL_PAGES_URL`. That needs an extract backend that fetches arbitrary URLs and
   `security.allow_private_urls: true` in the eval profile only (the user's profiles keep
   `false`). If Hermes never requests a page, `run.ts` prints a warning after the table.

### Unverified on the pinned Hermes tag

The eval profile template is written from hermes-agent's source, not yet tried. To confirm
when the Compose stack boots (and fix the template if any is wrong):

- **Per-profile `model_routes`**: that `platforms.api_server.extra.model_routes` is read from
  a profile's own `config.yaml` under `gateway.multiplex_profiles: true`, not only from the root
  config. If it is root-only, move the routes there (aliases are unique to evals).
- **`base_url` / `api_key` per route**: that a route can point at its own OpenAI-compatible
  server and key rather than a named provider.
- **The profile's default `model:` block** (`provider: custom`, `default`, `base_url`,
  `api_key`): key names.
- **`web_extract` backend**: which setting makes `web_extract` fetch the URL itself (a hosted
  extract service cannot reach the Compose network). Left as a comment in the template.
- **`security.allow_private_urls`** honoured per profile.
- **`platform_toolsets: { api_server: [web] }`** giving exactly `web_search` + `web_extract`.
- **Reaching oMLX**: the Hermes container must reach `EVAL_LOCAL_BASE_URL` on the Mac over
  the tailnet (MagicDNS name or tailnet IP), and oMLX must listen on more than localhost.
- **Session id**: `lib/hermes.ts` sends `session_id` in the `POST /v1/runs` body. If Hermes
  ignores it (S8 tests whether it honours the `X-Hermes-Session-Id` header instead), runs are
  session-less, which is harmless here since every attempt wants a fresh session. Re-check
  once S8 answers.
- **oMLX**: that it serves `GET /v1/models` and tool calls in the OpenAI format for Qwen3
  reasoning models (reasoning text must not end up in the answer the checks read).

Port 8642 is only on the Compose `backend` network, so run the harness in a container on it,
with the pages server listening on all interfaces under a name Hermes can resolve:

```sh
docker run --rm --name botbotbot-evals --network <project>_backend \
  -v "$PWD/evals:/evals" -w /evals -e HERMES_API_KEY \
  -e HERMES_URL=http://hermes:8642 -e EVAL_PAGES_HOST=0.0.0.0 \
  -e EVAL_PAGES_URL=http://botbotbot-evals:8099 \
  node:24 sh -c 'corepack pnpm install --frozen-lockfile && node run.ts'
```
