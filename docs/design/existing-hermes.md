# Design: use the companion with an existing Hermes

Status: accepted, 2026-12-18. Applies to `companion/`, `app/` and `deploy/`.

**Superseded:** the companion server was removed; the app talks to Hermes directly
([plugin-architecture.md](plugin-architecture.md), [migration-from-companion.md](../migration-from-companion.md)).
Kept as a record.

## Problem

The companion only works with the Hermes that `deploy/compose.yaml` starts:

- same private Docker network (`http://hermes:8642`, `http://hermes:9119`);
- Hermes's data folder mounted read-only into the companion (`HERMES_DATA_DIR`),
  where it reads every profile's `API_SERVER_KEY`, `approvals.timeout`, provider
  keys for new bots, local-model keys, and `MEDIA:` files;
- a dashboard started for it (`HERMES_DASHBOARD=1`, `HERMES_DASHBOARD_SESSION_TOKEN`);
- messages Hermes sends on its own handed over through Hermes's ntfy platform,
  pointed at the companion's delivery port by Compose env;
- one exact Hermes version (`tested.json`: min = max = 1.0.3), and the process
  exits on anything else.

People who already run Hermes (natively on a Mac, in their own Docker setup, on
another machine) cannot point the companion at it.

## Goal

`HERMES_MODE=remote`: the companion works with a vanilla Hermes install,
wherever it runs, connecting the way the official desktop app's "Remote"
connection does. `HERMES_MODE=bundled` (the default) keeps today's behaviour.

## How the official app connects (Hermes 1.0.3)

- Connection kinds `local | remote | ssh | cloud`
  (`apps/desktop/electron/connection-registry.ts`). *Remote* is a URL plus a
  credential (`authMode: token | oauth`).
- The URL is the gateway's Web Access listener (`webapp:` in config.yaml,
  default `127.0.0.1:9120`, `gateway/webapp_listener.py`), which mounts the
  dashboard API (`gateway/run_api.py` `GatewayDashboardMount`). A non-loopback
  bind is gated by a sign-in provider (`plugins/dashboard_auth/`): `session-token`
  (`HERMES_DASHBOARD_SESSION_TOKEN`), `basic` (username/password), `self-hosted`
  (OIDC), `nous` (Nous Portal).
- REST `/api/*` takes `Authorization: Bearer <token>`; `/api/ws` takes
  `?token=` or a one-use ticket.
- Interactive providers sign a native app in with RFC 8252: `GET
  /auth/native/authorize` (PKCE S256 + a **loopback** `redirect_uri`) → the
  provider's page → redirect to the loopback URI with a one-time code → `POST
  /auth/native/token` → access + refresh token; `POST /auth/native/refresh`
  rotates them (`hermes_cli/dashboard_auth/routes.py`, `native_flow.py`).

## Feasibility (answers from the 1.0.3 source)

### 1. Can everything go through the Web Access listener with one credential?

**No.** The companion's chat engine (RunHub, chat stream proxy, approvals and
clarify answers, session list, jobs run/pause) is built on the gateway
**api_server** (`/v1/runs*`, `/v1/capabilities`, `/v1/models`, `/v1/toolsets`,
`/api/sessions*`, `/api/jobs*`), which is a separate aiohttp listener with its
own key (`API_SERVER_KEY`). Bridges checked:

- `/api/peer/...` (`hermes_cli/web_routers/peer.py`) forwards exactly these
  routes to the api_server with the agent's own key — but only for a *peer
  pass* verified by a provider with `supports_peer_pass` (only `nous`).
  Session tokens, cookies and native tokens never open it
  (`dashboard_auth/peer_pass.py`), and with no pass provider it answers 404.
- `/api/relay/<connection>/...` forwards to *other* gateways in this machine's
  saved connection list, not to its own api_server.
- The dashboard's own `/api/sessions` reads the session database, but has no
  runs, run events or approval answers. The desktop app chats over `/api/ws`
  JSON-RPC (the TUI protocol); moving the companion's run/approval engine onto
  it is a rewrite, not a port.

**Decision: two endpoints, one thing for the user to sign in to.**
- `HERMES_WEB_URL` + the web credential: everything the dashboard serves
  (bots, tasks, models, config, keys, files, rooms, status).
- `HERMES_URL` (the api_server) + `API_SERVER_KEY` per profile: chat and runs.
  The key is read through the web credential, `POST /api/env/reveal
  {key: API_SERVER_KEY}?profile=<bot>`, which any signed-in dashboard user can
  do (`_require_token` accepts every verified session behind the gate). It is
  kept in memory only. `HERMES_API_KEY` overrides it for the main profile, for
  installs that keep the key outside `.env` (e.g. `docker run -e
  API_SERVER_KEY=...` or `platforms.api_server.extra.key`), which reveal cannot see.
- Reveal is rate limited by Hermes to 5 per 30 s per process: the companion
  reveals at most 4 per window and fills in the rest later; a 401 from the
  api_server re-reads that bot's key at most once per 5 s.
- Other profiles are reachable on the shared listener only with
  `gateway.multiplex_profiles: true` (`/p/<profile>/`). Without it they run
  their own gateways on their own ports; the companion then offers the main
  profile only and says why.

This is the simplest thing that works: no Hermes code changes, no inbound
connection to the companion, and the user signs in once.

### 2. Direct reads of Hermes's data folder → API calls

| Read today (bundled) | Remote mode |
|---|---|
| `profiles.ts`: each profile's `.env` `API_SERVER_KEY` | `/api/profiles` + `/api/env/reveal` (above) |
| `profiles.ts`: `config.yaml` `approvals.timeout` | `GET /api/config?profile=default` `approvals.timeout` |
| `bots.ts` `providerKeys`: root `.env` copied into a new bot | not needed: Hermes's own `POST /api/profiles` mirrors the launch profile's keys (`mirror_credentials`, default on, `profile_provision.py`), like the desktop app's "Share keys" default |
| `endpoints.ts` `envOf`: a local model server's key, to copy it | `POST /api/env/reveal {key: <key_env>}?profile=<bot>` |
| `media.ts`: `MEDIA:` files on the mount | `GET /api/files/download?path=…&profile=<bot>` (Hermes applies its sensitive-path guard; the companion keeps its own name/size checks) |
| `library.ts`: each bot's media folders on the mount, sizes of files chats name | the bot's home is the profile's `path` from `/api/profiles`; folders are listed with `GET /api/files?path=…`, files opened through `/api/files/download` and deleted with `DELETE /api/files` (no hidden folders or key files, never another bot's) |
| `cli/doctor.ts`: profile files | remote mode reports the connection check instead |

The mount stays in bundled mode as it is (fast, tested, and it is the same
machine); remote mode never touches the filesystem. The API path does not
depend on it.

### 3. Delivery hand-off

Today Hermes's bundled ntfy platform posts messages it sends on its own (a
routine's result with `deliver=ntfy`, a reminder) to the companion's delivery
port. Configuring that on an existing Hermes (`PUT
/api/messaging/platforms/ntfy`) would need Hermes → companion reachability and
would rewrite the user's messaging setup. **Remote mode does not use it.** The
run collector (`control/collector.ts`, docs/design/hermes-delivery.md) already
pulls every routine run over the dashboard API and puts results in the app
(chat or thread, with pushes), needing no inbound connection. Tasks created
from the app already use `deliver: local`. What is lost: messages the agent
sends with `send_message` to the ntfy platform outside a routine; they stay in
Hermes. `HERMES_DELIVERY_TOKEN` is refused in remote mode.

### 4. Auth modes

| Mode | Supported | How |
|---|---|---|
| Session token (`HERMES_DASHBOARD_SESSION_TOKEN`) | yes | `HERMES_WEB_TOKEN`, or pasted in the app. Bearer on every call; works on the gated Web Access listener (`webapp_sign_in.access_token_works_alone`) and on a plain dashboard. |
| Username/password (`basic`) | yes | Entirely server-side native flow: `GET /auth/native/authorize?provider=basic` (PKCE, loopback redirect that is never visited) → `POST /auth/password-login` with the PKCE cookie → the JSON `next` carries the code → `POST /auth/native/token`. The password is used once and not stored. |
| Self-hosted OIDC, Nous | yes, when the phone can open Hermes's sign-in page | The native flow requires a loopback `redirect_uri` (`_validate_loopback_redirect_uri`). The phone is that loopback: the app listens on `127.0.0.1:<port>` for the redirect (as the desktop app does), the companion holds the PKCE verifier and redeems the code. Needs `HERMES_WEB_PUBLIC_URL` reachable from the phone and the provider's callback set to Hermes's public URL. |

Tokens (access, refresh) are stored in the companion database encrypted with
AES-256-GCM under a key in `<DATA_DIR>/secret.key` (created 0600 on first use).
Access tokens are refreshed a minute before `expires_at`, and once on a 401.
A refused refresh signs the companion out, and the app shows "Sign in again".

### 5. Version compatibility

`tested.json` now holds `supportedMin` (the oldest Hermes whose routes the
companion uses, 1.0.3) next to the tested range. The gate:

- tested range → ready;
- newer than tested → ready, logged as untested; features are probed;
- older than `supportedMin`, or no version → not ready, 503
  `hermes_unsupported` with the reason. The process keeps running (no exit 3)
  and retries, so an upgrade of Hermes is picked up.
- `COMPANION_ALLOW_UNTESTED_HERMES=1` also lets the older/unknown case through.

Features are probed, not assumed, from `/v1/capabilities` (runs, run events,
approval answers), the dashboard's answers (`/api/cron/jobs`,
`/api/providers/custom-endpoints`, `/api/files/download`) and route presence (a
404 means "this Hermes does not have it"). `/capabilities` reports them under
`features.hermes`; the app hides a screen whose feature is off and says why.
The screens added next to this work are probed the same way, each by its own
read route: `messaging` (`/api/messaging/platforms/signature`), `integrations`
(`/api/mcp/servers`), `webhooks` (`/api/webhooks`), `usage`
(`/api/analytics/usage`), `voice` (`/api/audio/voice-config`) and, in remote
mode, `library` (`/api/files`, and `files`). Without a sign-in (or, bundled,
without a dashboard token) every feature that needs Hermes's management API is
off with that reason. The pairing-request watcher starts whatever the sign-in
and polls once one exists; a Hermes without a pairing store is asked again
every 30 minutes, not every pass.

## Writes the companion would make to an existing install

Bundled mode owns its Hermes, so nothing changes there. In remote mode:

| Write | Remote mode |
|---|---|
| Provider keys from the root `.env` into each new bot | skipped; Hermes mirrors them itself |
| `MODEL_*` from the companion's env into each new bot's `.env` | skipped; `MODEL_*` are ignored in remote mode |
| A new bot's own `API_SERVER_KEY` | done: the bot is being created from the app, and the companion needs a key to reach it |
| Local model servers (and their keys) written to **every** bot | only after the user allows "Share local model servers with every bot" in Your Hermes; otherwise only the bot the server was added from (the main bot) and bots that already have it |
| A new bot gets the local model servers of the bot it came from | same permission |
| Hermes's ntfy platform pointed at the companion | never |
| An MCP server's `oauth.redirect_uri` pointed at the companion (so a sign-in started on the phone comes back) | only after the user allows "MCP sign-in from the phone" in Your Hermes; otherwise 409 `consent_required` and nothing is changed |
| `approvals.mode` | never silently; Your Hermes offers "Ask before risky commands" (sets `manual`) with an explanation and a confirm |
| Turning on the API server (`API_SERVER_KEY`, `API_SERVER_HOST=0.0.0.0`, gateway restart) | never silently; offered as a fix with an explanation and a confirm |

Everything else the app writes (a bot's model, tools, soul, a task, a skill
toggle) is an action the user takes on that item, as in bundled mode.

## Configuration

| Variable | Bundled | Remote |
|---|---|---|
| `HERMES_MODE` | `bundled` (default) | `remote` |
| `HERMES_URL` | `http://hermes:8642` | required: the api_server as the companion reaches it |
| `HERMES_WEB_URL` | — | required: Web Access / dashboard URL as the companion reaches it |
| `HERMES_WEB_PUBLIC_URL` | — | optional: the same as the phone reaches it (browser sign-in) |
| `HERMES_AUTH` | — | `token`, `password` or `browser` (default `token` when `HERMES_WEB_TOKEN` is set, else `password`) |
| `HERMES_WEB_TOKEN` | — | optional session token (can be entered in the app instead) |
| `HERMES_API_KEY` | — | optional main-profile `API_SERVER_KEY` |
| `HERMES_DATA_DIR`, `HERMES_DASHBOARD_URL/TOKEN`, `HERMES_DELIVERY_TOKEN` | as today | refused, with a message naming the replacement |

Startup validates the combination and exits 78 with one clear line.

## The app: "Your Hermes"

Settings → Your Hermes lists each requirement as OK / missing / warning with
plain-language fix steps:

- **Reachable**: the Web Access URL answers (`/api/health`).
- **Web access on**: the listener is the gated Web Access / dashboard, not a
  loopback-only one the companion cannot use.
- **Signed in**: the credential works (`/api/auth/me`); sign in here (token,
  username/password, or browser).
- **API server on**: `HERMES_URL` answers `/health` and the key is accepted.
- **Version**: supported / tested / newer than tested.
- **Approvals**: `approvals.mode` is `manual` or `smart` (off means bots run
  risky commands without asking).
- **Other bots**: `gateway.multiplex_profiles` on, or only the main bot.

Below that: the features this Hermes has, and the permissions for changes the
companion would otherwise make (above). In bundled mode the screen shows the
same checks, read-only.

## Not done

- Chat over `/api/ws` (would remove the second endpoint): a rewrite of the run
  engine; revisit if Hermes exposes runs on the Web Access listener.
- Peer passes (`/api/peer`): Nous-only, and they carry no dashboard routes.
- SSH and Cloud connection kinds.
- Browser sign-in on iOS: the app's loopback listener only answers while the
  app runs, and iOS suspends it behind the browser. Hermes's redirect then
  waits until the user switches back. Username/password and session tokens
  do not have this limit.
- Access tokens are renewed a minute before they expire, or half way through
  their life when that is shorter, and once on a 401; a renewal does not
  re-read the bots.
