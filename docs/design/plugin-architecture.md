# botbotbot on Hermes directly: no companion, one small plugin for the gaps

Status: **built** (branches `direct/*`; the companion is removed). Built on the spike in
[plugin-spike.md](plugin-spike.md) and the research in [hermes-native.md](hermes-native.md), both run
against the real Hermes 1.0.3. Where the build differs from this plan, see [As built](#as-built).

The companion server goes away. Our Hermes plugin is small: it only adds the notifications Hermes and
its connector don't send (section 1, R3). Hermes already ships the rest of what a phone app needs:

- **Hermes's app channel** (`/api/ws`, used by its desktop app) does chat, stop, catch-up, approvals,
  questions and slash commands.
- **The official `hermes-mobile-app-connector` plugin** (catalog `tier: official`, `default: true`,
  installed by default on Hermes 0.23.6+) does push for approvals, questions, finished replies, task
  and webhook deliveries and restarts, with **AES-256-GCM encrypted previews**. It posts to whatever
  push relay the app gives it when pairing (`POST {relay}/notify`, install key as bearer).
- **Hermes's dashboard API** does management, storage (bot picture via `profiles.set_asset`, our
  settings under our own key via `profiles.configure`, images via `/api/files/upload`) and
  capabilities (`/api/status`, `runtime.describe`, `plugins.list`).

Rule: **if Hermes or its official connector does it, the app uses that. We only build what neither
does.**

## 1. What we still build on the machine side

| # | Piece | Why | Notes |
|---|---|---|---|
| R1 | **A small push relay** (`relay/`, ~370 lines) next to ntfy: takes the connector's `POST /notify` and forwards it to the phone's UnifiedPush endpoint (ntfy). Phones register their endpoint under the bot's install key (`POST /register`). | Nous's relay sends to Apple/Google push for *their* app; ntfy can't take the connector's request directly. | Payload stays encrypted end to end; the relay only forwards. The connector takes `https://`, or `http://` to localhost only, so in the home stack the relay shares Hermes's network (`http://127.0.0.1:8088`) and phones reach it through the front (:8444). Pinned to connector 2.0.3 with a contract test ([relay/CONTRACT.md](../../relay/CONTRACT.md)); verified live up to the ntfy topic, not on a phone. |
| R2 | **Setup** makes sure the connector is installed and enabled on every bot, and pairs each phone with our relay. | Installing it needs network access; our bundled test Hermes failed that install offline. | Bundled image ships it pre-installed. |
| R3 | **The `botbotbot` Hermes plugin** (`hermes-plugin/botbotbot/`): pushes what Hermes doesn't: a failed reply, and a new pairing request from a stranger on Telegram and other chat apps (watches each bot's `{platform}-pending.json`). | Neither Hermes nor the connector pushes these. | Sends through the connector's live `push` adapter (`send(chat_id, content, metadata)`), so it reuses the connector's pairing, relay and encryption; sealed `kind` is `failure` or `pairing`. Does nothing if the connector isn't paired. No routes, no storage. A failed reply is seen two ways: `on_session_end` with `failed`, and, because a provider error ends the turn without `on_session_end`, `api_request_error` followed by Hermes's `failed_turn` row in the transcript. Verified live. |

Failed scheduled tasks: Hermes's scheduler sends its own failure notice to the task's delivery
targets, so a task that delivers to `push` already notifies on failure (checked live on
`direct/hermes-plugin`: a `delivery` push, body "⚠️ Cron '<name>' failed: <error>…"). The app tells
it from a result by that text or the task's `last_status`; the plugin adds nothing for tasks.
Still a gap: turns on Telegram and other chat apps aren't pushed unless a setting is switched on.

## 2. The app, directly against Hermes

| # | Area | Hermes API | Notes |
|---|---|---|---|
| A0 | **Chat:** send, stream, stop, redirect, queue, catch-up after being offline, approvals and questions, photos, slash commands | `/api/ws` JSON-RPC: `prompt.submit`, `session.interrupt`, `session.control`, `session.events.since`, `session.resume`/`detach`, `approval.respond`, `clarify.respond`, `image.attach_bytes`, `commands.catalog`, `slash.exec` | Verified live: an approval waiting after the socket closed was answered from a fresh connection (`session.resume`, `approval.respond`). **Still to verify:** a reply keeps running when the phone drops without saying goodbye; how far back `events.since` reaches; redirect and queue through `session.control`; Web Access sign-in works on the socket from a phone; other files and voice notes. |
| A1 | **Sign-in** per machine: username and password, your own login provider, Nous account; token in step for scripted setups | `dashboard_auth` native flow (PKCE), cookie-named sign-out | Each phone has its own renewable, revocable login. QR on the machine carries the address. |
| A2 | Bots: create, clone, rename, hide, persona, memories, delete | `/api/profiles*`, `/api/learning/*` | App enables the plugin and sets its token on a new or cloned bot (clone drops the token). |
| A3 | Models, sign-in to providers, local model servers, fallbacks, routing | `/api/model*`, `/api/providers/*`, config writes | |
| A4 | Keys | `/api/env` | Values never shown in full. |
| A5 | Skills, plugins, MCP, tools and providers, memory providers | `/api/skills*`, `/api/dashboard/*plugins*`, `/api/mcp/*`, `/api/tools/*`, `/api/memory/*` | |
| A6 | Messaging platforms, allowlists, approving or revoking strangers | `/api/messaging/*`, `/api/pairing*` | No push for new requests (R3). |
| A7 | Scheduled tasks: create, edit, run now, pause, history | `/api/cron/*` | Deliver to `push` (connector) for notifications. |
| A8 | Webhooks, usage and cost, library and files, logs, config file, restart | `/api/webhooks*`, `/api/analytics/*`, `/api/files*`, logs, config, gateway ops | |
| A9 | Voice in and out | `/api/audio/transcribe`, `/api/audio/speak` | |
| A10 | Other conversations (Telegram, CLI…), read-only | `/api/profiles/sessions`, session messages | |
| A11 | Group rooms | `/api/ws` JSON-RPC `groups.*` | From the app. Verified live with `default` and `scout` (`deploy/test/e2e.sh`): both answer. The second bot's turns used to end `turn.failed runtime_draining`: not a Hermes limit but our setup. A test harness made Hermes's home writable by others (mode 0777); Hermes then refuses its private control socket (`unsafe_control_permissions`), which a room uses to reach a bot other than the main one, and maps that to `runtime_draining`. `deploy/hermes/seed.sh` keeps every bot's home `go-w`. A turn that fails for any other reason is shown in the room as "<bot> couldn't answer" (the app reads `turn.failed` as an empty line from that bot), not dropped. |
| A13 | **Push pairing and the inbox:** pair the phone with the connector (our relay's address); Needs-you from `session.active_list`, `inbox.list`, `PATCH /api/sessions` read state and `/api/pairing`, per bot | connector `/api/plugins/hermes-mobile-app-connector/*`, `/api/ws` | Answering from a notification: a short socket (`session.resume` then `approval.respond`), verified live. |
| A14 | **Bot pictures, backgrounds, task notification choices** | `profiles.set_asset` (avatar), `profiles.configure` under a `botbotbot` key, `/api/files/upload` | Synced by Hermes itself. |
| A12 | **Cross-bot views:** Activity, all tasks, usage, library | one call per bot, combined in the app | Was companion aggregation. |

**How the app moves without rewriting every screen:** the app keeps its own typed contract
(then `companion.v1.yaml`, now `app/contract/app.v1.yaml`, and the generated `companion_api`
models) as an *internal* API, and the
companion's work moves into the app: a Dio adapter answers each contract call by calling Hermes
directly (`app/lib/hermes/`). Screens and their tests stay as they are. Chat, the event stream and
notifications get a gateway of their own over `/api/ws`, because their shape changes. Calls not
moved yet answer `not_moved_yet` and the screen shows its error state, never fake data. Once every
call is moved, the contract is renamed and trimmed to what the app uses.

## 3. What stays, changes, goes

- **Stays:** all app screens, the design system, the encrypted on-phone database, the outbox and
  queued messages.
- **Rewritten:** the app's data and sync layer onto Hermes's dashboard API and `/api/ws` (~5k lines),
  chat run handling (~2k), pairing → Hermes sign-in and connector pairing (~1k), cross-bot views
  (~1k).
- **New:** the push relay (R1, ~150 lines plus tests), a contract test against the connector, and the
  small `botbotbot` plugin (R3).
- **Deleted:** the companion (~14k lines of TypeScript and ~11k of tests), its Docker service, our
  pairing codes and device tokens, the spike plugin.
- **Deploy:** bundled = Hermes (connector pre-installed) + relay + ntfy + Tailscale publishing Web
  Access. Existing Hermes: turn on Web Access, run the relay + ntfy (or use a hosted one), sign in on
  the phone.
- **Last companion version:** `redesign/integration`.

## 4. Decisions to confirm

1. **Hard switch, no dual backend.** The companion line ends at `redesign/integration`.
   *Recommended.*
2. **Only a small botbotbot Hermes plugin**, for the two missing notifications. Everything else uses
   Hermes's app channel and the official mobile connector. *Approved.*
3. **Require Hermes 0.23.6+ with the connector**, and multi-bot mode (`gateway.multiplex_profiles`).
   *Recommended.*
4. **Push through our own relay to ntfy / UnifiedPush** (no Google, no Apple push on Android).
   iPhone: either our relay to Apple push (needs an Apple developer account) or Nous's relay.
   *Recommended: Android first via ntfy.*
5. **Reaching Hermes from the phone:** Tailscale first; public HTTPS as an advanced option.
6. **Gaps:** the plugin covers failed replies and pairing requests; turns on other chat apps stay
   unpushed unless the user turns that on.
7. **Product focus** given Hermes Mobile (and Hermate, a third-party app on the same connector):
   open source, no Google services, no Nous account, F-Droid, self-hosted push. *Open question.*

## 5. Build order

1. Push relay (R1) + contract test against the connector, verified with a real ntfy and phone; the
   `botbotbot` plugin (R3); the app's Hermes core (sign-in, REST and `/api/ws` clients, the adapter).
2. App: Hermes sign-in (A1), bot list (A2), chat over `/api/ws` (A0) on one bot.
3. App: connector pairing and push handling, answering from notifications, inbox (A13).
4. Storage moved to Hermes (A14); management screens to Hermes's API (A3–A11); cross-bot views (A12).
5. Deploy (bundled + existing Hermes), migration notes, delete the companion and the spike plugin.

Each step is its own branch and is tested against the real pinned Hermes.

## As built

What differs from the plan above, and what Hermes 1.0.3 does not allow. The details are in
[app/lib/hermes/README.md](../../app/lib/hermes/README.md).

**Deviations**

- **The plugin has one more hook than planned.** A provider error ends a turn without
  `on_session_end`, so the plugin also listens to `api_request_error` and then looks for Hermes's
  `failed_turn` row in the transcript (R3). Both paths push once per failed reply.
- **The contract stays, trimmed and moved.** It lives at `app/contract/app.v1.yaml` and holds only
  the calls the app makes; every one has a handler on the phone, and a test checks that none
  answers 501. The generated package keeps the name `companion_api` (renaming it would touch every
  file that imports it). Chat, run progress and the app's events are not contract calls: they go
  over `/api/ws` (`HermesChatGateway`).
- **Capabilities keep old field values.** `companionVersion` reads `hermes-direct` and
  `chatTransport` reads `chat_stream`, though chat goes over `/api/ws`.
- **A new or copied bot gets its plugins from the main bot.** Hermes installs a new profile's
  plugins from the network; the app copies the connector and the botbotbot plugin from the main
  bot instead. A bot whose main bot lacks one shows as not ready on Your Hermes, with the install
  command. A copy does not take the connector's phone pairing.
- **Machines set up with the companion are added again** (decision 1, a hard switch): the app lists
  them as "Add it again", one tap from Add a Hermes machine. See
  [migration-from-companion.md](../migration-from-companion.md).

**Hermes limits the app lives with**

- The inbox lists open prompts only: Hermes keeps no history of answered ones. A prompt's expiry is
  known only when the app saw it being asked, and retry works for prompts this app run saw go away.
- Catch-up after the socket comes back reaches 512 events per session; past that, or after a Hermes
  restart, the reply is finished from the transcript.
- Messages bots send on their own are read from Hermes's inbox: only jobs that deliver to it.
- A delivery push names no task, so tapping it opens Activity.
- A chat on the bot's model reads as using the bot's model.
- Hermes cannot switch a bot back by name to an inline `provider: custom` model once it moved off
  it; the config editor (or a revision) puts it back.
- Pairing requests have no per-request deny in Hermes: the app keeps denials in the profile's
  `ui_meta` for 3 hours.
- Telegram and WhatsApp setups live in Hermes's memory for a few minutes.
- Webhooks: only the main bot's routes, and no address to give out for a loopback or any-address
  listener.
- Hermes keeps no list of phones: there is no devices list, only this phone's sign-in.
