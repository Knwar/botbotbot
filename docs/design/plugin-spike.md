# Spike: the app talks to Hermes directly, plus a botbotbot Hermes plugin

Status: spike, 2026-12-19. Branch `spike/hermes-plugin`. Hermes 1.0.3 (the pinned image).
The spike code (platform plugin, dashboard routes, harness, and later the Dart client in
`hermes-plugin/spike_client/`) was removed; it lives in commit 0d60647.
Question: can we drop the companion and have the app use Hermes's own management API and sign-in,
plus a Python platform plugin for what must run on the machine (chat, approvals, clarify, pushes,
scheduled-task delivery, offline catch-up, small storage)?

**Answer: yes, technically. Every check passed live, except the generated API client (check 5),
which is only partly useful.** One design came out better than the brief assumed: the plugin's own
HTTP routes are mounted on Hermes's Web Access listener (check 1). The phone then needs one address
and Hermes's own login, and no port of ours.

## What was built

| Path | What |
|---|---|
| `hermes-plugin/botbotbot/` | Platform plugin: `plugin.yaml`, `adapter.py` (430 lines), `dashboard/api.py` (routes Hermes mounts on Web Access) |
| `hermes-plugin/spike_client/bin/hermes_direct.dart` | Dart CLI: phone-style sign-in, list bots, change a bot's model, renew and revoke the token, fetch the OpenAPI spec |
| `hermes-plugin/spike/` | Harness: `run.sh up` starts the pinned Hermes image with the plugin in two profiles, the fake model (re-streamed word by word by `stream-proxy.mjs`) and an ntfy stub. `phone.mjs` is a scripted phone, `transport.mjs` answers transport approvals, `signin.py` gets a token |

Plugin protocol (spike): a WebSocket replays event-log rows after `since` and then streams new
ones. The phone sends `{type: send | approve | clarify}` frames. A chat id is `<bot>~<chat>`.

Everything below marked **live** was run against the real container (`docker run` of
`nousresearch/hermes-agent:v1.0.3@sha256:a573bc…`). Everything marked **source** comes from reading
`/opt/hermes` in that image.

## The five checks

### 1. One plugin serves several bots through ONE port: GO (live)

Three layouts were tried. All three work.

**(a) Profile routes, one adapter (live).** The plugin runs in the default profile and listens on
8765. Each phone message carries `guild_id=<bot>`. A top-level `profile_routes` entry
(`{platform: botbotbot, guild_id: scout, profile: scout}`) sends that bot's turns to its profile:
the ack says `"profile":"scout"`, the scout agent log shows `platform=botbotbot`, and the session
key is `agent:scout:botbotbot:dm:scout~c1`. Replies, approvals and clarify cards come back through
the same adapter. Limits:
- Routes are read only when the gateway starts. A route added through `PUT /api/config` did not take
  effect until a restart: the message was answered by the default profile (`profile:null`) until then.
- A profile without the plugin gets no tools on this platform. `hermes-botbotbot` resolves only
  where the platform is registered (`tools/toolsets.py:380`, `_plugin_platform_bundle`). Requests
  for scout reached the fake model with `tools: 0`.
- That profile's scheduled tasks cannot deliver to the platform: `cron.scheduler: Job
  '2d79460c84fe': platform 'botbotbot' not configured/enabled`.

**(b) Adapter in every profile (live).** Secondary profiles never bind their own port. Under
`multiplex_profiles` the runner builds them in shared-listener mode
(`gateway/run_adapters.py:1553-1564`), and `bind_listener` publishes the app instead of binding it
(`gateway/platforms/shared_ingress.py:53-80`). The default profile's api_server port then forwards
`/p/<profile>/…` to it, under that profile's scope (`shared_ingress.py:129-163`). Live results:
`curl :28642/p/scout/botbotbot/health` returned `{"bot":"scout"}`, and a WebSocket through
`/p/scout/botbotbot/ws` streamed a full reply. There were no port clashes. Limits:
- The default bot still listens on its own port, so the phone needs two ports.
- The first start was refused with `Profile 'default' and 'scout' both configure botbotbot with the
  same credential`. Fixed with `credential_exclusive=False` (`gateway/platform_registry.py`,
  PlatformEntry).
- Each profile's plugin module is imported separately (`hermes_plugins.botbotbot__home_<hash>`), so
  each one has its own state. The spike keeps one shared event log under the launch home
  (`_shared_data_dir`, `adapter.py:67`) and pumps new rows to the sockets.
- Live: a scout scheduled task delivered to `scout~tasks`, and it arrived on the default port's
  socket.

**(c) Plugin routes on Web Access (live). This is the recommended layout.** A plugin may ship
`dashboard/manifest.json` with `"api": "api.py"`. Hermes mounts its FastAPI router at
`/api/plugins/botbotbot/` on the dashboard / Web Access listener, behind Hermes's sign-in
(`hermes_cli/web_server_dashboard.py:608,1270,1421`). Live results:
- `GET /api/plugins/botbotbot/ping` without a token returned 401. With the phone's own Hermes token it
  returned `pid 194`: the gateway process. All three live adapters (default, scout, nova) were
  visible.
- `POST /api/plugins/botbotbot/send` for `nova` and for `scout` started turns in those profiles. It
  ran on the gateway's own event loop (`same_loop_as_gateway: true`) and the replies were streamed
  into the log.
- No `profile_routes` and no plugin port are needed.
- A bot created from the API (`POST /api/profiles {name: nova, clone_from: scout}`) inherited the
  plugin directory and `plugins.enabled`, but not `BOTBOTBOT_*`, because cloning strips channel
  secrets. After `PUT /api/env?profile=nova`, the log showed `✓ botbotbot connected (profile: nova)`
  and `Re-scanned profile 'nova' after config/.env change`, with no restart.

Caveats for (c):
- WebSocket routes on plugin APIs are **not** gated by the sign-in: `/api/plugins/botbotbot/echo`
  accepted a connection with no token. The plugin must check a ticket itself. The helpers are
  `POST /api/auth/ws-ticket` and `hermes_cli.dashboard_auth.ws_tickets.consume_ticket`, which is a
  private import.
- An edited `api.py` was not remounted until a gateway restart (a new plugin is hot-mounted).

### 2. Streaming, approval buttons, clarify, attachments; turns survive a phone disconnect: GO (live)

- **Streaming:** `edit_message` is enough, and `send_draft` is not needed. With `streaming.enabled`,
  one reply produced a `message` and then 12 `edit` rows ~100 ms apart, ending with
  `"final":true`. The gateway logged `Suppressing normal final send … streamed=True`. Scout's streaming
  block is read from its own config (`gateway/run_config_loaders.py:82`).
- **Approvals:** `_send_exec_approval_prompt` received an `ExecApprovalPrompt` with `request_id`,
  `session_key`, the full command and the choices Allow Once / Allow Session / Always Allow / Deny.
  The phone answered with `approval.gate.resolve_gateway_approval_card` (`approval/gate.py:210`) and
  got `resolved: 1`.
  - "once": the fake model recorded the tool result `"output": "s1-probe-42" … approved by the user`.
  - "deny": the result was `BLOCKED: Command denied by user`.
  - Both worked for the default bot and for scout (routed).
- **Clarify:** `send_clarify` received the question and choices (`["red (Recommended)", "blue"]`).
  `resolve_gateway_clarify` returned the tool result `"user_response": "blue", "status": "answered"`.
  The repo's `clarify.json` scenario is out of date: Hermes 1.0.3's clarify takes
  `questions=[…]`, and the spike adds `clarify2.json`.
- **Attachments out:** `MEDIA:/opt/data/spike-report.txt` in a reply became `send_document`. The
  phone fetched the file from `/botbotbot/media/<name>` (200 with the token, 401 without).
- **Attachments in:** a base64 PNG went through `cache_media_bytes` into `MessageEvent.media_urls`.
  Hermes ran vision on it (`tools.vision_tools: Image analysis completed`).
- **Phone disconnect mid-reply:** the phone closed the socket after the first preview. The turn
  went on, because the adapter only appends to the log. Reconnecting 12 s later with `since=144`
  replayed 37 edit rows and the final `"final":true` text, with no gaps.
- **Bonus: approvals from anywhere (live).** `ctx.register_approval_transport("botbotbot", …)` with
  `security.approval.transport: botbotbot` sends every approval of the profile to the phone,
  whatever surface asked (`approval/gate.py:1138`, `approval/prompt.py:199`). Live: a `POST
  /v1/runs` on the api_server (not the phone) needing approval showed up on the phone as
  `surface: gateway, transport: true`. The phone answered "once" and the run completed: the tool
  result was `s1-probe-42`. This also covers the official desktop app, the CLI and Telegram. It
  answers "approvals while the user is away".

Rough edges found (all in our code, easy to fix):
- Pushes fire on the first preview instead of the final text.
- Every edit is a log row. The log needs compaction to the latest edit per message.
- The clarify text carries Hermes's `Reply "skip"` hint.
- Phone answers skip `may_answer` (`actor_id=None`), because the adapter authenticates the phone
  itself.

### 3. Hermes's sign-in works for a phone, with its own renewable, revocable login: GO with caveats (live)

`hermes_direct.dart` against Web Access with the `basic` provider:

```
[status]  auth_providers: [basic], auth_flows: [cookie, native_pkce]
[authorize] 302 -> /login (cookies: hermes_session_pkce_b7dd404ef0fcd08f)
[password-login] 200 next=http://127.0.0.1:9/botbotbot?code=<43 chars>&state=matches
[token] 200 keys=[access_token, refresh_token, token_type, expires_at, provider, user_id] expires_in=43199s
[me] 200 {"user_id":"admin","provider":"basic",…}
[refresh] 200 new access differs=true new refresh differs=true
[logout with bearer only] 302; token afterwards: 200
[logout with cookies hermes_session_at_b7dd…/_rt_b7dd…] 302
[access token after logout] 401
[refresh token after logout] 401 {"error":"session_expired",…}
```

- This is a per-sign-in token pair: access 12 h, refresh 30 d, rotated on every refresh. It is not
  the shared session token.
- Signing out revokes that sign-in only (`basic-revoked-sessions.json`).

Caveats:
- `/auth/logout` reads the session cookies, not the bearer header (`dashboard_auth/routes.py:618`).
  The app must send `hermes_session_at_<gw>` / `hermes_session_rt_<gw>` cookies. The suffix is the
  one on the PKCE cookie.
- An old refresh token is still accepted for 30 s after rotation, by design
  (`refresh_singleflight.py:28`).
- There is no list of signed-in devices and no "sign out that phone". Changing the password ends
  every session.
- OIDC / Nous sign-in needs a loopback redirect: same limits as in `existing-hermes.md`, including
  iOS. Not run.

### 4. Management API covers the app's screens without a companion aggregating across bots: GO with gaps (live + source)

**What works:**
- Live: list bots (`GET /api/profiles`) and change a bot's model (`PUT /api/profiles/scout/model` →
  `{"ok":true}`, then `GET /api/model/info?profile=scout` showed the new model). Scheduled tasks:
  create, trigger and delete per bot (`/api/cron/jobs?profile=`). Env writes (`PUT /api/env`). Config
  writes (`PUT /api/config`, a merge of the given keys). Bot creation (`POST /api/profiles`).
- Every Hermes route the companion uses today (22 groups) is in Hermes's spec.
- Per-bot data is `?profile=<bot>`. Cross-bot data exists for sessions (`/api/profiles/sessions`).

**What the app has to do itself (fan-out over bots):**
- The tasks list, usage, library and activity across bots: one call per bot.
- Bot pictures, task preferences, the inbox and the phone's push registration. Hermes has none of
  these, so they go in plugin storage (`plugin_data_dir`) behind the plugin's Web Access routes.

**Awkward:**
- Setting a model with provider `custom` (an inline `base_url` endpoint) returned 400 `Unknown
  provider 'custom'`. The companion sends the same call, so this is not new.
- The secret reveal limit (5 per 30 s) no longer matters: the phone never needs `API_SERVER_KEY`.
- Some routes do not declare `profile` in the spec (`/api/files`, `/api/profiles/{name}/model`).
- A new bot needs three calls before the phone can chat with it: create, set `BOTBOTBOT_TOKEN`, and
  (only in layout (a)) a route plus a restart.

### 5. Machine-readable API spec for generating the app's client: PARTIAL (live)

- **What Hermes serves:** `GET /openapi.json` behind sign-in. The default FastAPI app
  (`hermes_cli/web_server.py:218`) returns OpenAPI 3.1.0, `info.version 1.0.3`, 377 paths, 428
  operations and 142 schemas.
- **Request side, good:** 144 of 147 request bodies are typed (Pydantic).
- **Response side, bad:** 0 of 428 operations declare a response schema. Every `200` is `{}`.
- **Generation:** the app's own generator (swagger_parser → retrofit + freezed, as in `gen_api.sh`)
  built it into 155 files, and `dart analyze` reported "No issues found". But every call returns
  `Object?` (411) or `Map<String, Object?>` (21). Method names are long
  (`listProfilesEndpointApiProfilesGet`). There is one duplicate operationId (`/api/relay/…`), and
  `/api/ws` is not in the spec.
- **Stability:** the dashboard API is not covered by Hermes's plugin compatibility contract, which
  covers `ctx` and the ABCs only (`plugins/AGENTS.md`). Response shapes are only knowable by calling
  the routes. The spec helps for request models and the route list. Response models stay
  hand-written, pinned by contract tests against the pinned image, as today.

## Distribution, admission, push

- **Install:** `hermes plugins install <git URL | owner/repo | catalog name> [--ref SHA]` (source).
  The dashboard also installs per profile (`/api/dashboard/agent-plugins/install?profile=`), so the
  app can add the plugin to a new bot.
- **Enable:** user plugins are opt-in through `plugins.enabled`, per profile
  (`hermes_cli/plugins_discovery.py:266-320`). A clone copies the plugin and the enable list
  (live), but not the token.
- **Validate:** `hermes plugins validate` on our plugin (live) passed: security scan "safe", tools,
  hooks and middleware match. It warns about one private core import
  (`gateway.platforms.shared_ingress.bind_listener`, catalog rule 9). Production should also import
  the approval and clarify resolvers from `tools.approval` / `tools.clarify_gateway`, the names in
  `hermes_cli/data/plugin_api.json`.
- **Isolation:** platform plugins and approval transports always run in-process
  ("Isolation — in-process only"). They cannot be moved to `plugins.isolation: host`.
- **Catalog** (`plugin-catalog/README.md`): optional for us, because install from a Git URL works.
  Entries are added only through a human-merged PR, pin a full commit SHA, must not self-update,
  declare capabilities that match, use public surfaces only, and are scanned at admission. In-tree
  plugins are closed to "third-party products", so we would be a catalog entry, not a bundled
  plugin.
- **Push:** Hermes 1.0.3 has no mobile push of its own: no APNs/FCM, and its `ntfy` platform is a
  chat channel. **We still need our ntfy.** The plugin posts to it (live: approval, clarify and
  offline-message pushes reached the stub).

## Risks

1. **Private internals:**
   - The plugin leans on `shared_ingress`, `approval.gate`, `ws_tickets`,
     `get_routing_process_hermes_home` and adapter attributes (`_owner_profile`).
   - Hermes moves fast and removed its compatibility layer for moved modules (`plugins/AGENTS.md`,
     "Internal import paths are not API").
   - Expect breakage on Hermes upgrades. Layout (c) needs fewer internals than (a) or (b).
2. **In-process code:** a plugin bug runs inside the user's gateway. Every chat platform shares that
   risk.
3. **The phone is exposed to the whole of Web Access:** env reveal, files, config. Today the
   companion narrows this. The user must publish Web Access, with TLS and `webapp.public_url`, to
   the phone.
4. **Untyped responses:** no typed responses, and no stability promise for the dashboard API.
5. **Per-profile setup:** each bot needs the plugin and its env, and a clone strips the token.
6. **Unauthenticated WebSockets:** WebSocket routes on plugin APIs are not gated by Hermes. Our code
   must authenticate them.

## Rough size of a full switch

Today: the companion is 14.3k lines of TypeScript (+10.7k of tests). The app is about 46.7k lines of
Dart, about 30k of them in `features/`.

| Part | Fate | Rough size |
|---|---|---|
| App screens (`features/*`), design system, drift UI state | **keep** | 0 |
| App data layer (`data/remote`, `repositories`, `sync`, generated `companion_api`) | **rewrite** against Hermes's API (request models generated, response models hand-written) and the plugin protocol | ~5k lines |
| App chat run handling (`features/chat`, the run and stream parts) | **rewrite** onto the event log protocol | ~2k |
| Pairing → Hermes sign-in (`features/pairing`, `features/hermes`) | **rewrite** (native PKCE, cookie logout) | ~1k |
| Cross-bot views (tasks, usage, library, activity) | **move** the companion's aggregation into the app | ~1k |
| Companion `control/` (5.8k), `hermes/` (1.75k), `proxy/`, `runs/`, `devices/`, `auth/`, `http/`, `cli/`, `db/` | **delete** | -11k |
| Companion `push/`, `inbox/`, `events/`, `appearance/`, `messages/` | **rewrite in the plugin** (Python): event log, pushes, approvals inbox, bot pictures, task prefs | ~2–3k Python + tests |
| `deploy/`: companion service, its front | **change**: the front publishes Hermes Web Access; ntfy stays | small |

Estimate: about 4–6 weeks for one developer to match today's features. The plugin itself is the
smaller half.

## Not verified

- OIDC / Nous browser sign-in from a phone.
- `hermes plugins install` from a Git URL. The plugin was copied into place.
- A ticket-authenticated WebSocket on the plugin's Web Access route. Only an unauthenticated echo
  and an HTTP `send` were run.
- Web Access over TLS with `public_url`.
- Approvals pending across a gateway restart.
- A Hermes without `multiplex_profiles`, where each profile runs its own gateway.
- `send_draft`, voice and video.
- Load: many bots, a long event log.
