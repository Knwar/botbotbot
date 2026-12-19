# Design: messages Hermes sends on its own always reach the app

Status: proposed, 2026-12-15. Applies to `deploy/`, `companion/` and the Hermes seed.

**Superseded:** the companion server was removed; the app talks to Hermes directly
([plugin-architecture.md](plugin-architecture.md), [migration-from-companion.md](../migration-from-companion.md)).
Kept as a record.

## Problem

Messages Hermes sends on its own (a routine's result, a reminder) reach the app
through one path today:

```
cron run → deliver=ntfy → Hermes's bundled ntfy platform → companion delivery port (:8090)
         → messages table → app chat + push
```

That path only works while three things stay true, and Hermes itself can make
any of them false:

1. **The job's `deliver` is exactly `ntfy`.** For jobs created through the
   companion (API-server chats), an omitted or `origin` deliver resolves to
   *local only*: the run is saved and delivered nowhere. `ntfy:<topic>` goes to
   another topic. Hermes chooses this value when it creates or edits a job.
2. **The ntfy platform points at the companion.** `deploy/compose.yaml` sets
   `NTFY_SERVER_URL=http://companion:8090` and friends as container env, but
   Hermes loads `/opt/data/.env` with override, and that file is writable by
   the agent. Any `NTFY_*` line there silently rewires delivery.
3. **Hermes does not confuse "its ntfy platform" with "the ntfy server".** The
   stack ships a real ntfy server on the same `backend` network. An agent that
   decides delivery is "broken" will plausibly try to "fix" it by aiming at the
   real server.

### What happened on 2026-12-15 (reference install)

- Hermes, while debugging notifications in chat, wrote `NTFY_SERVER_URL=http://ntfy`,
  the phone's UnifiedPush topic and another token into `/opt/data/.env`
  (11:51 CT). Delivery to the companion stopped; nothing reached the app for
  about 6 hours.
- It set both routines to `deliver=ntfy:<phone topic>`. Their results went to
  the real ntfy server and echoed back into Hermes's own ntfy platform as an
  unknown user, which answered "I don't recognize you yet".
- It recorded the wrong model of the setup in its memory and two skill notes,
  and tried the companion's app API (`/messages`) without credentials.
- Six results were lost to the user until they were copied in by hand.

A manual fix (strip `.env`, reset `deliver`, rewrite memory) repaired that
install. It does not protect any other install, or this one next time.

## Goal

For any deployment of this repo: **every finished routine run shows up in the
app chat**, whatever `deliver` says and whatever Hermes does to its own
settings. When delivery cannot work, the user sees that in the app within
minutes.

Non-goals: stopping the agent from creating pointless jobs; delivering
messages to destinations other than the app.

## Verified facts (Hermes 1.0.3, checked on the reference install)

| Fact | How checked |
|---|---|
| Every agent run of a routine is a session with `source: "cron"`, `end_reason: "cron_complete"`, title `"<job name> · <Mon D HH:MM>"`. | `GET /api/sessions?source=cron` on the API server (:8642, API_SERVER_KEY). |
| `GET /api/sessions?source=cron&limit=N&offset=M` filters and pages (`has_more`), newest first. | Same. `source=api_server` returns chat sessions only. |
| A run's final reply is the last `assistant` row with `finish_reason: "stop"` in `GET /api/sessions/{id}/messages?order=latest`. | Same; the companion already uses this route for chat recovery. |
| Sessions carry no job id in the API. The id is only inside the session's frozen policy. | `GET /api/sessions/{id}`; `gateway/session_cron.py`. |
| `GET /api/jobs/{id}` gives `name`, `deliver`, `last_run_at`, `last_status`, `last_run_silent`, `last_delivery_error`, `no_agent`. | Same API. |
| `/api/cron/jobs/{id}/runs` is not served by the API server (404). | Same API. |
| Each run also writes `cron/output/<job id>/<time>.md` with the job id, run time and a `## Response` section. The companion already mounts Hermes's data read-only at `/hermes`. | Files on disk; `compose.yaml` companion volumes. |
| Hermes has an administrator-managed scope: `/etc/hermes/.env` (and `config.yaml`) is applied **last, with override**, so it beats `/opt/data/.env`. Enforcement is filesystem permissions. | `hermes_cli/env_loader.py` `_apply_managed_env`, `hermes_cli/managed_scope.py`. |
| Hermes's own routine Inbox (`deliver=inbox`) is the default only for jobs created from its Desktop/Web GUI (`INBOX_DEFAULT_SOURCES = {"gui"}`), not from API-server chats. | `cron/inbox.py`. |

## Decision

Five changes, in order of importance. Change 1 is the guarantee; 2 and 3
remove the ways Hermes can break the path; 4 and 5 make it less likely and
visible.

### 1. The companion collects routine results itself

A new companion service, the **run collector**, pulls finished routine runs from
Hermes instead of relying only on Hermes pushing them.

- Every 60 s, per bot (Hermes profile): `GET /api/sessions?source=cron`
  through the existing per-profile Hermes client, newest first, until it
  reaches its watermark (the newest `started_at` already handled). On first
  start the watermark is "now": history is not replayed.
- For each session with `ended_at` set:
  - `end_reason == "cron_complete"`: read the final reply. `[SILENT]` or empty
    → record the run, send nothing. Otherwise → a message.
  - any other end reason (failure, cancelled, crashed): a short notice
    message, `Routine "<name>" did not finish (<end_reason>)`, so failures are
    not silent either.
- The job name comes from the session title (text before the last ` · `). The
  collector does not need the job id to deliver; it is resolved best-effort
  against `GET /api/jobs` for display and the routines link. (Asking upstream
  to expose `job_id` on cron sessions is an open item.)
- Runs are recorded in a new table `hermes_runs (bot_id, session_id PK,
  job_name, started_at, ended_at, outcome, message_id)`.

**Duplicates with the push path.** The delivery port stays: it is the fast
path, and the only path for messages Hermes sends outside a routine. A routine
result can then arrive twice, once from each side. The rule, applied by
whichever side comes second:

> Same bot, same text after trimming, and the pushed message's time is within
> `[run started_at, run ended_at + 10 min]` → the same message. Link it
> (`hermes_runs.message_id`), store nothing new, send no second push.

With `cron.wrap_response: false` the pushed text equals the final reply. If an
install turns wrapping on, the check is "pushed text contains the final reply".

**Script-only jobs** (`no_agent: true`) write no session. The collector reads
`/hermes/cron/output/<job id>/` for those jobs only (listed from
`GET /api/jobs`), using the same table and duplicate rule, keyed by file name.
This depends on an internal file format; it is the fallback, not the main path.

Result: a routine's result reaches the app whether `deliver` is `ntfy`,
`origin`, `local`, `ntfy:<anything>`, or a broken platform. The push path can
only make it faster.

### 2. Delivery wiring lives in Hermes's managed scope

- `hermes-init` (root, runs before Hermes on every `up`) renders
  `NTFY_SERVER_URL`, `NTFY_TOPIC`, `NTFY_TOKEN`, `NTFY_HOME_CHANNEL`,
  `NTFY_HOME_CHANNEL_NAME` from `HERMES_DELIVERY_TOKEN` into a `hermes-managed`
  volume as `.env`, owner `root:hermes`, mode `0640`.
- The `hermes` service mounts that volume read-only at `/etc/hermes`. The same
  keys are removed from its `environment:`.
- Effect: a `NTFY_*` line in `/opt/data/.env` no longer matters (managed is
  applied last, with override), and the agent, which runs as the `hermes`
  user with the `local` terminal backend (Phase 0 D1), cannot write the mount.
- `hermes-init` also deletes `NTFY_*` lines from `/opt/data/.env` and logs that
  it did, so drift is visible in `docker compose logs hermes-init`.

Limit: the managed scope is enforced by file permissions only. A tool running
inside the gateway process could still change its own `os.environ` until the
next restart. Change 1 covers that case.

### 3. Hermes cannot reach the ntfy server

Split the single `backend` network:

| Network | Members |
|---|---|
| `agent` | hermes, companion |
| `edge` | companion, ntfy, the Tailscale/Caddy front |

Hermes keeps internet access (its network is not `internal`), but the `ntfy`
name does not resolve from it. ntfy is still reachable over the tailnet URL if
the host is on the tailnet; there the barrier is credentials: in a clean
install Hermes holds no ntfy account, phone accounts are read-only, and only
the `companion` user may write (`deploy/ntfy/init.sh`). The README states this
so nobody "fixes" notifications by handing Hermes an ntfy login.

### 4. The rule ships with the repo

`hermes-init` installs a repo-owned skill, `skills/botbotbot/delivery/SKILL.md`,
overwriting it on every start (it is ours, not the agent's). It says, briefly:

- Results of routines reach the user's app automatically. You do not need to
  choose a delivery target; `deliver=ntfy` is the fast path.
- The `ntfy` platform is the botbotbot app, not an ntfy server. Never set
  `NTFY_*` in `.env`, never post to an ntfy server, never call the companion's
  API.
- If delivery looks broken, say so to the user and stop; do not repair it.

Telling Hermes that results arrive anyway removes the reason it went looking
for another route.

### 5. Broken delivery is visible

- The companion already sees Hermes's ntfy subscription (`GET /<topic>/json`,
  held open). New state per bot: `delivery: up | down` (down after 3 min with
  no subscription) and `lastRoutineResultAt` from the collector.
- The app gets these with the bot's details and as an event when they change
  (exact route to be fixed in the contract); it shows a banner on the bot's
  chat and Today screen while delivery is down: "Hermes can't send messages
  right now. Routine results will still appear here."
- `companion doctor` gains checks: subscription up, `/etc/hermes/.env`
  present and read-only from inside Hermes, `ntfy` not resolvable from Hermes,
  collector watermark advancing.

## Alternatives considered

- **Only the managed-scope lock (2).** Fixes `.env` drift but not `deliver`
  values. Rejected as insufficient alone.
- **Forcing `deliver` on every job** (a companion sweep that PATCHes jobs back
  to `ntfy`). Fights the agent; races with its edits; still loses runs that
  happen before the sweep. Rejected.
- **Hermes's routine Inbox** (`deliver=inbox`). Built for this, but defaults
  on only for GUI-created jobs, and its list/mark-read RPCs are not on the API
  server we use. Worth revisiting if upstream adds API-server access; the
  collector could then read the Inbox instead of `source=cron` sessions.
- **Collector only, no push path.** Simpler, but up to 60 s slower, and loses
  messages Hermes sends outside a routine (`send_message`). Rejected.

## Rollout

1. Collector + `hermes_runs` + duplicate rule, behind
   `COLLECT_ROUTINE_RUNS=true` (default on). Tests: delivery via push only,
   collector only, both in either order, `[SILENT]`, failed run, wrapped text,
   script-only job, first start does not replay history, multiple profiles.
2. Managed scope in `compose.yaml` + `hermes-init`; drop `NTFY_*` from the
   `hermes` environment. Test: a `NTFY_SERVER_URL` line in `/opt/data/.env`
   has no effect after restart.
3. Network split. Test: `getent hosts ntfy` fails inside `hermes`; pushes,
   app API and delivery still work.
4. Delivery skill in the seed.
5. `delivery` status, app banner, `companion doctor` checks.

Existing installs: `docker compose up -d` applies 2–4; the collector starts
from "now", so nothing old is redelivered.

## Open items

- Confirm a `[SILENT]` run's final reply is the literal `[SILENT]` (and not an
  empty or missing assistant row) before relying on it.
- Confirm script-only jobs write `cron/output/` files in 1.0.3.
- Ask upstream to expose `job_id` (and the cron inbox) on the API server.
- Decide whether failed-run notices also push, or only appear in chat.
