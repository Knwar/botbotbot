# botbotbot as a Hermes plugin: what goes where

Status: **proposal, waiting for sign-off.** Built on the spike in [plugin-spike.md](plugin-spike.md),
which ran against Hermes 1.0.3 (four checks passed live, client generation partly).

The companion server goes away. Two pieces replace it:

- **The app talks to Hermes directly** for everything Hermes already does: sign-in, management,
  files, voice, usage. Like the official desktop app's "Remote" connection.
- **The `botbotbot` plugin** runs inside Hermes and does only what must run on the machine while the
  phone sleeps, or what Hermes doesn't store.

Rule of thumb: **if Hermes has an API for it, the app calls Hermes. If it must keep running when the
phone is off, or Hermes has nowhere to keep it, it's the plugin.**

---

## 1. The plugin

A small Hermes plugin, Python, in this repo under `hermes-plugin/`. One install per Hermes; enabled
per bot. Its routes are mounted on Hermes's Web Access listener (spike layout (c)), so the phone uses
**one address and one login**.

**Chat is not in the plugin.** Hermes's own app channel (`/api/ws`, the one its desktop app uses)
already does chat, stop, catch-up and answering approvals (see A0). The plugin only does what has to
happen **while the phone is not connected**, and what Hermes has nowhere to keep.

| # | Job | Why it's in the plugin | Notes |
|---|---|---|---|
| P1 | **Watch for "needs you" moments:** an approval or question waiting, a task finished or failed, a reply arriving in an app chat while no phone is watching, a pairing request. | Nothing on the phone runs while it sleeps. | Observes through hooks; it does **not** take approvals away from where they started. Pairing has no hook, so a 20 s poll, as today. |
| P2 | **Push** through ntfy / UnifiedPush, per registered phone, payloads **end-to-end encrypted** to the phone's key. | Hermes has no mobile push. | Hermes Mobile already encrypts previews; we must too. |
| P3 | **Answer from the notification:** approve, deny or reply without opening the app. | A notification action runs in the background and may have no live connection. | One small route that calls Hermes's own resolvers. |
| P4 | **Needs-you inbox:** what is waiting, across all bots, with seen/handled state. | The one place that saw all of it happen. | If Hermes can list pending approvals itself, the app reads Hermes instead and this shrinks. |
| P5 | **Small storage:** bot pictures and photos, chat backgrounds, task notification choices, registered phones. | Hermes has nowhere to keep these. | Plugin data dir, per Hermes install. |
| P6 | **Capabilities:** plugin version, Hermes version, which features work. | The app hides what isn't available. | |
| P7 | **Its own login check** on its routes. | Hermes doesn't check logins on plugin sockets (found in the spike). | Accept only Hermes sign-in tokens / one-use tickets. |

Optional, only if A0's checks fail: the platform-style chat transport from the spike (layout (c)).

## 2. The app, directly against Hermes

| # | Area | Hermes API | Notes |
|---|---|---|---|
| A0 | **Chat:** send, stream, stop, redirect, queue, catch-up after being offline, approvals and questions, photos, slash commands | `/api/ws` JSON-RPC: `prompt.submit`, `session.interrupt`, `session.control`, `session.events.since`, `session.resume`/`detach`, `approval.respond`, `clarify.respond`, `image.attach_bytes`, `commands.catalog`, `slash.exec` | **To verify first (spike 2):** the reply keeps running when the phone drops without saying goodbye; how far back `events.since` reaches; redirect and queue through `session.control`; Web Access sign-in works on the socket from a phone; other files and voice notes. |
| A1 | **Sign-in** per machine: username and password, your own login provider, Nous account; token in step for scripted setups | `dashboard_auth` native flow (PKCE), cookie-named sign-out | Each phone has its own renewable, revocable login. QR on the machine carries the address. |
| A2 | Bots: create, clone, rename, hide, persona, memories, delete | `/api/profiles*`, `/api/learning/*` | App enables the plugin and sets its token on a new or cloned bot (clone drops the token). |
| A3 | Models, sign-in to providers, local model servers, fallbacks, routing | `/api/model*`, `/api/providers/*`, config writes | |
| A4 | Keys | `/api/env` | Values never shown in full. |
| A5 | Skills, plugins, MCP, tools and providers, memory providers | `/api/skills*`, `/api/dashboard/*plugins*`, `/api/mcp/*`, `/api/tools/*`, `/api/memory/*` | |
| A6 | Messaging platforms, allowlists, approving or revoking strangers | `/api/messaging/*`, `/api/pairing*` | Pushes for new requests come from P8. |
| A7 | Scheduled tasks: create, edit, run now, pause, history | `/api/cron/*` | Delivery from P7. |
| A8 | Webhooks, usage and cost, library and files, logs, config file, restart | `/api/webhooks*`, `/api/analytics/*`, `/api/files*`, logs, config, gateway ops | |
| A9 | Voice in and out | `/api/audio/transcribe`, `/api/audio/speak` | |
| A10 | Other conversations (Telegram, CLI…), read-only | `/api/profiles/sessions`, session messages | |
| A11 | Group rooms | `/api/ws` JSON-RPC `groups.*` | As the companion does today, now from the app. |
| A12 | **Cross-bot views:** Activity, all tasks, usage, library | one call per bot, combined in the app | Was companion aggregation. |

API client: request models generated from Hermes's `/openapi.json`; response models hand-written and
pinned by contract tests against each supported Hermes version.

## 3. What stays, changes, goes

- **Stays:** all app screens, the design system, the encrypted on-phone database, the outbox and
  queued messages.
- **Rewritten:** the app's data and sync layer (~5k lines), chat run handling onto `/api/ws` (~2k),
  pairing → Hermes sign-in (~1k), cross-bot views (~1k). Plugin: ~1–1.5k lines of Python plus tests
  (smaller now that chat stays in Hermes).
- **Deleted:** the companion (~14k lines of TypeScript and ~11k of tests), its Docker service, our
  pairing codes and device tokens.
- **Deploy:** the bundled setup becomes Hermes + the plugin preinstalled + ntfy + Tailscale publishing
  Hermes Web Access. For an existing Hermes: install the plugin, turn on Web Access, sign in on the
  phone.
- **Last companion version:** `redesign/integration` stays as the final release of the companion
  design. No dual backend.

## 4. Decisions to confirm

1. **Hard switch, no dual backend.** The companion line ends at `redesign/integration`.
   *Recommended.*
2. **Require Hermes's multi-bot mode** (`gateway.multiplex_profiles`), so one route serves every bot.
   Without it, only the main bot works. *Recommended.*
3. **Approvals:** the plugin only *notifies*; approvals stay answerable wherever they started (Telegram,
   desktop, phone). A per-bot switch adds pushes for approvals started outside the app. *Recommended.*
4. **End-to-end encrypted push payloads.** *Recommended* (matches Hermes Mobile).
5. **Reaching Hermes from the phone:** Tailscale first (no public exposure); public HTTPS address as
   an advanced option. *Recommended.*
6. **Distribution:** install from our Git repository first; apply to Hermes's catalog once stable.
   *Recommended.*
7. **Supported Hermes versions:** 1.0.3 and newer, with features probed; contract tests per version.
8. **Product focus** given Hermes Mobile: open source, no Google services, no Nous account needed,
   F-Droid, self-hosted push. *Open question for the owner.*

## 5. Build order once approved

0. **Spike 2:** prove A0 (chat over Hermes's own app channel) against the real Hermes.
1. App: Hermes sign-in (A1), bot list (A2) and chat over `/api/ws` (A0) on one bot.
2. Plugin: P6, P7, P1 and P2: notifications with encrypted push.
3. P3 answer from the notification, P4 inbox, P5 storage (pictures, backgrounds).
4. App management screens moved to Hermes's API (A3–A11), cross-bot views (A12).
5. Deploy (bundled + existing Hermes), migration notes, delete the companion.

Each step is its own branch and is tested against the real pinned Hermes (`hermes-plugin/spike/run.sh`).
