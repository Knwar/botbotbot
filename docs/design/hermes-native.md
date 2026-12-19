# What Hermes already does for the plugin's seven jobs

Status: research, 2026-12-19. Branch `plugin/research`. Checks the plugin list P1–P7 in
[plugin-architecture.md](plugin-architecture.md) against Hermes 1.0.3 and the official plugin it
installs by default. Rule from the owner: **anything Hermes does natively stays out of our plugin.**

**Answer: Hermes, with its default official plugin `hermes-mobile-app-connector`, already does six
of the seven jobs, and does the seventh (P7) for its own routes. Our Hermes plugin can be empty.**
What Hermes does not have is a push relay that reaches *our* app. That is a small web service next
to ntfy, not a Hermes plugin. One job (a push for a new pairing request) has no native trigger.

Sources:
- **source**: the Hermes 1.0.3 image (`/opt/hermes`, digest `a573bcc2…`). Paths below are relative to it.
- **connector**: `NousResearch/hermes-official-plugins`, directory `hermes-mobile-app-connector`, at
  `49283ed8`, the SHA Hermes 1.0.3's catalog pins (`plugin-catalog/hermes-mobile-app-connector.yaml:3`).
  Version 2.0.3.
- **live**: run against the real image with `hermes-plugin/native-check/run.sh` (this branch).
  Hermes's own ntfy platform on a minimal ntfy server, the connector at the pinned SHA, a stand-in
  relay at `http://127.0.0.1:7777`, and the repo's scripted fake model.

---

## 0. The key finding: Hermes ships mobile push, and it accepts any relay

- **Installed by default.** `hermes-mobile-app-connector` is the only catalog entry with
  `default: true` (`plugin-catalog/*.yaml`). Its tier is `official` and it needs Hermes `>=0.23.6`
  (`plugin-catalog/hermes-mobile-app-connector.yaml:8-12`). Hermes installs default entries of tier
  official or verified at boot (`hermes_cli/default_plugins.py:97-100`, `plugin_catalog.py:41`).
  Hermes's docs say the same: updating Hermes "automatically installs and enables" it
  (hermesagent.com/docs/user-guide/mobile, read 2026-12-19).
  - Live: offline, the install fails and Hermes retries at the next start: `Default plugins not
    installed: the plugin catalog is unreachable (offline?)`. Our bundled e2e Hermes logs this at
    every start since 2026-12-18. A bundled deploy must install it explicitly.
- **What it does** (connector `README.md:21-28`): it registers a send-only `push` platform
  (`deliver: push`) and 12 hooks. It sends `POST {relay}/notify` for finished turns (`reply`), waits
  on the user (`approval`, `clarify`, `sudo`, `secret`, `input`), cron and webhook deliveries
  (`delivery`) and gateway restarts (`system`). It sends `POST {relay}/activity` for Live Activity
  snapshots.
- **Pairing sets the relay** (`README.md:69-76`, `dashboard/pair_api.py:193-223`). The app calls
  `POST /api/plugins/hermes-mobile-app-connector/pair?profile=<bot>` with `{"relay_url": …}` over its
  signed-in Web Access connection. The answer holds `install_key`, `install_id` and `preview_key`. A
  running gateway follows a re-pair without a restart. The relay URL may be any `https://` URL, or
  `http://` to localhost (`README.md:78`).
- **Encrypted previews** (`push/privacy.py:93-165`). The text, profile, session and request ids are
  sealed with AES-256-GCM under `preview_key`. The additional data is
  `"hermes-preview-v1:" + sha256(install_key)`. The relay sees only the kind, the stored session id,
  the source class, an HMAC event id and an HMAC thread id. Without the key or `cryptography` it
  sends a content-free alert, never plaintext.
- **Nous's relay serves only Nous's app.** It forwards to APNs and FCM for Hermes Mobile
  (catalog description; `README.md:42`). Nothing in Hermes ties pushes to it. Another third-party
  app (Hermate, issue #17 in `phni3j9a/hermate`) already runs its own FCM relay against the same
  `POST /notify` contract.

**Live: end-to-end, for an app chat.**

```
POST /api/plugins/hermes-mobile-app-connector/pair {"relay_url":"http://127.0.0.1:7777"}
  -> {install_key (43 chars), install_id, preview_key (44 chars), source: "plugin", notifications_ready: true}
/api/ws session.create, prompt.submit "#scenario:approval-terminal", then the socket closed
  -> event approval.request {prompt_id: 09b62014…, execution_generation: 1, choices: [once, deny, session, always]}
relay got POST /notify, Authorization: Bearer <install_key>
  visible:   {kind: approval, title: "Hermes Agent", body: "New activity. Open Hermes Agent to view.",
              hermes: {session_id, source: cli, event_id, sealed: {v: 1, data: …}}, thread_id: <hmac>}
  decrypted: {title: "Approval needed", body: "Reason: delete in root path\nCommand: rm -rf /tmp/s1-probe && …",
              hermes: {profile: default, session_id, kind: approval, request_id: 09b62014…}}
a NEW /api/ws: session.resume {session_id} -> prompts: [{prompt_id: 09b62014…, execution_generation: 1}]
               approval.respond {session_id, execution_generation: 1, prompt_id, choice: once} -> {status: resolved}
tool result: "s1-probe-42", "approved by the user"
relay got POST /notify kind reply, decrypted body "Done: approval scenario finished."
```

Also live: an approval in an api_server run (`/v1/runs`) pushed `kind approval`, and its reply pushed
`kind reply`. Cron jobs with `deliver: push` and `deliver: ntfy` each pushed a `delivery`.

---

## 1. The seven jobs

### P1 Watch for "needs you" moments: **Hermes does it (connector), except pairing requests**

| Moment | Hermes mechanism | Evidence |
|---|---|---|
| Approval or question waiting | `on_session_prompt` (gateway session owner, fired with the `prompt_id` that answers it) and `on_human_input_request` | `gateway/session_prompt_hooks.py:3,29`; `hermes_cli/plugins.py:155-160`; connector `push/adapter.py:1458-1494`. **Live** for app chats and api_server runs. |
| Turn finished | `on_session_end` → `kind reply` | connector `push/adapter.py:938-1046`. **Live.** |
| Task (cron) finished | `kind delivery` for every cron run, whatever its `deliver` | connector `push/adapter.py:960-1000`. **Live** for `deliver: push` and `deliver: ntfy`. |
| Task or turn **failed** | **Turn: not pushed.** The hook returns on `interrupted`, `failed` or not `completed`. **Task: pushed by Hermes's scheduler** (its failure notice goes to the task's delivery targets, so `push` gets a `delivery`) | connector `push/adapter.py:957`. The relay schema has a `turn_error` kind (`push/privacy.py:103`) that this version never sends. Task: `cron/scheduler.py` `for_failure`, **live** on `direct/hermes-plugin`. |
| Reply while no phone watches | Every reply is pushed. The app drops it when that chat is on screen. `quiet_while_active` holds replies back while a *computer* is active | connector `README.md:89-104`. |
| Pairing request (a stranger on Telegram…) | **None.** No hook fires on a new pairing request. Hermes only tells the home channel about *ignored* senders | `gateway/run_inbound_unauthorized.py:74-115`; `/api/pairing` lists pending requests (`hermes_cli/web_routers/ops.py:86-90`). |

Limits:
- Turns on messaging platforms that notify natively (Telegram, Slack, ntfy…) are not pushed.
  `HERMES_MOBILE_PUSH_HOOK_PLATFORMS` changes that (connector `push/adapter.py:177-184`,
  `README.md:27,87`).
- Prompts in `hermes serve` sidecar sessions send no push (`README.md:106-108`). That does not hit
  us: on Web Access, `/api/ws` goes to the gateway (`hermes_cli/web_server_app.py:170`). Live, it
  pushed.
- The approval does not move: it stays answerable wherever it started (no approval transport is
  selected). Live, the app channel answered an approval waiting in an **ntfy** chat:
  `session.resume` + `approval.respond` → `resolved`, and the ntfy topic got `Done: approval
  scenario finished.`

What would stay in a plugin: only the pairing-request push. Without a plugin: (a) show pending
requests when the app opens (`GET /api/pairing?profile=`), or (b) a script-only cron job whose stdout
is delivered verbatim and whose empty stdout sends nothing (`cron/job_args.py:163-166`), with
`deliver: push`, printing new entries of `/api/pairing`. (b) is not tested.

### P2 Push via ntfy / UnifiedPush, end-to-end encrypted: **partly. Hermes encrypts and sends; a relay must reach our app**

- Hermes side: done by the connector (section 0), encrypted with the key the phone gets from `/pair`.
- Missing: something at `relay_url` that turns `POST /notify` into a UnifiedPush message. ntfy cannot
  take it directly. The path is `{relay}/notify`, and every request carries the install key as a
  bearer token (`push/adapter.py:140-152`), which ntfy would read as an ntfy token.
- So we need a **small relay service** (~100 lines): accept `POST /notify` with the bearer key, keep
  the phone's UnifiedPush endpoint(s) for that `install_id`, and forward the body (sealed, ~2–3 KB,
  under ntfy's 4096-byte limit). `/activity` and `/devices/{id}/wake` can answer 404, as Hermate's
  relay does. It runs beside ntfy (bundled deploy), or ships inside our ntfy image. It is not a Hermes
  plugin, and it never sees plaintext.

**Hermes's own ntfy platform was checked as the alternative, and it is not one** (`plugins/platforms/ntfy/adapter.py`):
- It is a *chat channel*. A topic is one user (`user_id == topic`, `adapter.py:256-260`). It carries
  the conversations of that topic only, not app chats, not other bots' chats.
- It publishes plain text: `Content-Type: text/plain`, no title, no actions, no ids
  (`adapter.py:69-79,274-299`). Hermes adds no encryption anywhere on this path.
- Live, it works as a chat: a message on `hermes-in` started a turn. The approval prompt arrived on
  `hermes-out` as text ("Reply `/approve` to run it once … Why it was flagged: delete in root path").
  Publishing `/approve` to `hermes-in` ran it: `✅ Command approved`, then tool output `s1-probe-42`.
  `deliver: ntfy` cron output arrived the same way.
- For our app that means parsing prose, no request ids, a separate conversation per topic, and
  readable text on the ntfy server. Per-bot topics work: each profile reads its own `NTFY_*`
  (`adapter.py:30,311-321`, scoped secrets). Encryption cannot be added without a plugin.
- Routing *all* approvals to ntfy needs an approval transport. A selected transport **replaces every
  built-in prompt surface** (`approval/prompt.py:199-206`). The community `ntfy-approval` plugin
  (catalog `ntfy-approval.yaml`) does that in plain text. Anyone who reads the topic can approve.

### P3 Answer from the notification: **Hermes does it (app channel); not one plain HTTPS call**

- Approve or deny: open `/api/ws` with the stored Hermes token (`?token=`), then `session.resume
  {session_id}` (gives `prompts[].execution_generation`), then `approval.respond {session_id,
  execution_generation, prompt_id, choice}`. `prompt_id` is the push's `request_id`. Handlers:
  `gateway/session_controls.py:296-302,1143-1153`. **Live** from a fresh connection, for an app chat
  and for an ntfy chat.
- A question: `clarify.respond {…, answer}` (same file, line 1149), or `clarify.lock` per question
  (`gateway/session_controls.py:341-342`). From source only. The push carries `question_id`
  and `answer_mode` (`push/adapter.py:1170-1200`).
- Reply text: `prompt.submit {session_id, text, submission_id}` on the same socket. A busy session
  queues it (`gateway/session_controls.py:920-1033`).
- api_server runs: `POST /v1/runs/{id}/approval {request_id, execution_generation, choice}` with
  that bot's API key (`gateway/platforms/api_server_authority_runs.py:114-136`). **Live.**
- The push does not carry `execution_generation`, so it takes two calls on one socket. There is no
  REST route that resolves a gateway approval: no dashboard router handles approvals
  (`hermes_cli/web_routers/*`). A background notification handler must open a short WebSocket.

### P4 Needs-you inbox across bots: **Hermes does it, one set of calls per bot**

| Part | Hermes call | Evidence |
|---|---|---|
| What is waiting now | `/api/ws session.active_list {profile}`: every live session of the bot, any surface, `status` `waiting` / `working` / `starting` / `idle` | `gateway/session_active_list.py:17-60`. **Live:** an ntfy chat, an app chat and an api_server run showed `waiting`, a finished chat `idle`. |
| The waiting prompt itself | `session.resume` → `prompts[]`, or `approval.pending {session_id}` | `gateway/session_ancillary.py:29`. **Live.** |
| Finished tasks | `inbox.list` / `inbox.read` (cron runs with `deliver: inbox`, unread watermark shared with other clients) | `gateway/session_inbox.py:1-40`. **Live:** `{items: [{job_name: "t-inbox", unread: true…}], unread_count: 1}`. |
| Seen / handled | `PATCH /api/sessions/{id} {unread|pinned|archived}`; `last_read_at`, `unread` on each row; a prompt that is gone is handled | `hermes_cli/web_routers/sessions.py:1230-1240`. Fields seen live on `/api/sessions`. |
| Pairing requests | `GET /api/pairing?profile=` | `hermes_cli/web_routers/ops.py:86-90`. |
| Across bots | the app asks each bot (the profile list is `/api/profiles`) | as A12 in plugin-architecture.md. |

Gap: no history of "needs you" moments that were answered elsewhere. Hermes shows what is waiting,
not what was. The app keeps that history in its own database if we want it.

### P5 Storage: **Hermes does it**

| Item | Hermes place | Evidence |
|---|---|---|
| Bot picture | `profiles.set_asset {name, asset: "avatar", data}` / `profiles.get_asset`; PNG, JPEG or WebP up to 2 MB, `profiles.list` reports `has_avatar`. The desktop app uses it (`apps/desktop/src/app/agent-settings/settings-general.tsx`). | `tui_gateway/methods_profiles.py:268,415-466`. **Live** over `/api/ws`: `{ok: true, size: 70}`, then `found: true`, `has_avatar: true`. |
| Colour, chat background choice, task notification choices, any small app settings per bot | `profiles.configure {name, ui_meta: {"botbotbot": {…}}}`: our own key in `profile.yaml`, 64 KB cap, per-key revisions | `tui_gateway/methods_profiles.py:387-399,497-540`. **Live:** stored, returned by `profiles.list` with `ui_meta_revisions: {botbotbot: 1}`. REST `/api/profiles` shows only `hermes-bots`. |
| Background picture, other photos | `POST /api/files/upload?profile= {path, data_url}`, `GET /api/files/download` | `hermes_cli/web_routers/files.py:1113-1125,1045`. **Live:** upload `ok`, download 200. |
| Registered phones | push pairing per bot in the connector (`<profile>/plugin-data/hermes-mobile-push/pairing.json`); the phones' push endpoints live in **our relay** | connector `README.md:69-70,115-118`. |

Not usable: `profiles.set_asset` takes `avatar` only (live: `unknown asset 'background'`).
`/api/ui-preferences` takes Desktop key prefixes only (`hermes_cli/ui_preferences.py:43,122`).

### P6 Capabilities: **Hermes does it**

- Version: `GET /api/status` → `{"version":"1.0.3", "auth_providers":[…], "platforms":{…}}` (**live**).
- Socket features: `runtime.describe` → `capabilities: [durable-admission-v1, event-replay-v1,
  clarify-batch-v1, client-identity-v1, …]` and the `session.create` parameters (**live**).
  `gateway.ready` says `session_authority: true` (**live**).
- Plugins: `plugins.list` over `/api/ws` (**live**).
- Push: `GET /api/plugins/hermes-mobile-app-connector/setup` → `{protocol_version: 2,
  plugin_version: "2.0.3", state: "ready", profiles: [...]}`. `GET …/pair?profile=` →
  `notifications_ready` (**live**).
- Request shapes: `/openapi.json` (plugin-spike.md, check 5).

### P7 Login check on plugin routes: **not needed**

There are no plugin routes of ours. The connector's HTTP routes sit behind Hermes's sign-in. Live:
`GET …/pair` without a token → 401. Device-access routes also need a device token (connector
`openapi.yaml`). The relay checks the install key Hermes sends it.

---

## 2. Revised list

**botbotbot Hermes plugin: none.**

| Piece | Where it lives | Size |
|---|---|---|
| Push relay: `POST /notify` (bearer install key) → the phone's UnifiedPush endpoint(s); phones register `install_id` + endpoint; `/activity` → 404 | beside ntfy in the bundled deploy (or in our ntfy image); public for existing-Hermes users | ~100–150 lines + tests |
| App: pair each bot (`POST …/pair` with our relay URL), keep `preview_key`, decrypt, act (P3), build the inbox (P4), store in `ui_meta`, avatar, files (P5), read capabilities (P6) | app | part of the rewrite already planned |
| Deploy: make sure the connector is installed and enabled (`hermes plugins install hermes-mobile-app-connector`, `plugins.enabled`) | deploy / setup checks | small |
| Optional: pairing-request push | app on open (`/api/pairing`), or a script-only cron job with `deliver: push` | small |

## 3. What each removal costs

- **Push depends on Nous's plugin, not ours.** The relay contract (`/notify` body, sealed envelope,
  AAD string) is the connector's internal behaviour. It is not in its `openapi.yaml`, which covers
  the dashboard routes only. A connector update can change it. Mitigation: pin the tested connector
  version in setup checks, and write a contract test against `run.sh`.
- **Offline or locked-down installs** do not get the connector automatically (live). Our setup must
  install it, and the setup screen must say when it is missing.
- **One relay URL per bot.** Pairing is per profile. The preview key is shared across the install
  (`push/privacy.py:59-63`). All phones of one bot share one install key, so the relay fans out.
- **Relay needs TLS** for non-localhost URLs. UnifiedPush endpoints are HTTPS anyway.
- **No failure pushes** for failed turns in connector 2.0.3 (our `botbotbot` plugin adds them). A
  failed cron run that delivers to `push` is pushed by Hermes's scheduler (checked later, on
  `direct/hermes-plugin`).
- **Messaging-platform turns are not pushed** by default. The user gets them in Telegram etc.
  Approvals there stay answerable from the app (live).
- **Answering from a notification is a short WebSocket** (resume + respond), not one HTTPS POST.
  On Android a UnifiedPush receiver can do it in the background. Pushes for an expired login fail
  quietly. The app must keep the refresh token fresh (refresh 30 d, plugin-spike.md check 3).
- **Hermes's ntfy platform is not used for app traffic.** It stays a user-visible chat channel. Using
  it would give plaintext on the ntfy server, prose instead of ids, and no app chats.
- **Live Activity snapshots** (`/activity`) are dropped by our relay. iOS-only, and we have no iOS
  Live Activities.
- **What our app still adds**, now that Hermes does the plumbing: FOSS and F-Droid builds, no Google
  or Apple push and no Nous account (UnifiedPush through the user's own ntfy), self-hosted relay,
  and our screens. The difference is distribution and privacy of the push path, not features Hermes
  lacks.

## 4. Not verified

- The connector arriving by default on a Hermes with network access (only offline was seen: the
  install was attempted and failed).
- Pairing a second bot (`?profile=scout`) and pushes under `multiplex_profiles` for it. Source says
  per profile.
- `clarify.respond` / `clarify.lock` from a fresh connection. The repo's clarify scenario is out of
  date for 1.0.3 (plugin-spike.md).
- `prompt.submit` from a background handler, and `sudo` / `secret` pushes.
- What a failed cron run delivers.
- The script-only cron job for pairing pushes.
- Nous's relay contract beyond what Hermes sends (device registration, `prefs`, mutes). Hermes's
  GitHub releases page could not be read here, so the release that first shipped the connector is
  from the catalog (`>=0.23.6`) and Hermes's docs only.
- A real UnifiedPush hop (ntfy → phone). Only the Hermes → relay leg was run.

## Reproduce

```
hermes-plugin/native-check/run.sh up        # Hermes 1.0.3 + ntfy platform + connector + relay stub
T=$(cat hermes-plugin/native-check/.work/token.txt)
curl -XPOST -H "Authorization: Bearer $T" -H 'content-type: application/json' \
  http://127.0.0.1:39120/api/plugins/hermes-mobile-app-connector/pair -d '{"relay_url":"http://127.0.0.1:7777"}' \
  > hermes-plugin/native-check/.work/pair.json
# in the Hermes image, from hermes-plugin/native-check mounted at /w on network nhnet:
#   ws_start_approval.py   app chat that waits on an approval, then disconnects
#   decrypt.py /w/.work/pair.json <notify bodies>   (from docker logs nh-relay)
#   ws_answer.py <session_id> <request_id> once
#   ws_list.py <session_id>   active list, stored sessions, inbox, approval.pending
#   ws_store.py   avatar and ui_meta;  ws_caps.py   gateway.ready, runtime.describe, plugins.list
curl -XPOST http://127.0.0.1:38080/hermes-in -d 'clean up #scenario:approval-terminal'   # ntfy platform
curl http://127.0.0.1:38080/_log
hermes-plugin/native-check/run.sh down
```
