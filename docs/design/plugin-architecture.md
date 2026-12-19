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

A Hermes platform plugin (`plugins/platforms`-style), Python, in this repo under `hermes-plugin/`.
One install per Hermes; enabled per bot. Its routes are mounted on Hermes's Web Access listener
(spike layout (c)), so the phone uses **one address and one login**.

| # | Job | Why it's in the plugin | Notes |
|---|---|---|---|
| P1 | **Chat transport.** The phone is a messaging platform, like Telegram. The bot chat and each side chat are chats of that platform. Replies stream as message edits. | Turns keep running when the phone disconnects (verified live). | Text, images, files, voice notes both ways. |
| P2 | **Stop, redirect, queue** a reply. | Hermes has these for platforms (`interrupt_session_activity`, busy-text modes interrupt/queue). | **To verify:** choosing stop/queue/redirect per message rather than per bot setting. |
| P3 | **Event log and catch-up.** Every chat event, approval, task result and inbox change gets a sequence number; a reconnecting phone asks "since N". | Phones drop off; the app must never miss or duplicate. | Verified in the spike. Retention: 30 days or 10k events per bot. |
| P4 | **Approvals and questions.** Shown with buttons, answerable from the phone or from the notification. | Hermes calls the plugin when a turn needs a human. | Per bot setting: **app chats and tasks only** (default) or **every approval of this bot**, including ones started from Telegram etc. (verified live). |
| P5 | **Push notifications** through ntfy / UnifiedPush, per registered phone. Payloads **end-to-end encrypted** to the phone's key. | Must happen while the phone sleeps. Hermes has no mobile push. | Hermes Mobile already encrypts previews; we must too. |
| P6 | **Needs-you inbox:** open approvals, questions, failed tasks, pairing requests. | The one place that sees all of them as they happen. | App reads it; resolving goes through the plugin. |
| P7 | **Task delivery:** scheduled jobs deliver to the app like they deliver to Telegram; results land in the task's thread and Activity. | Replaces the companion's run collector. | Uses the job's `deliver` target `botbotbot`. |
| P8 | **Pairing-request watch** for messaging platforms → inbox + push. | Hermes has no pairing event; something has to poll. | 20 s poll, as today. |
| P9 | **Small storage:** bot pictures and photos, chat backgrounds, task notification choices, registered phones. | Hermes has nowhere to keep these. | Plugin data dir, per Hermes install. |
| P10 | **Capabilities:** plugin version, Hermes version, which features work. | The app hides what isn't available (same idea as today's probing). | |
| P11 | **Its own login check** on its routes and sockets. | Hermes doesn't check logins on plugin sockets (found in the spike). | Accept only Hermes sign-in tokens / one-use tickets. |

Not in the plugin: anything Hermes already serves, cross-bot views, management.

## 2. The app, directly against Hermes

| # | Area | Hermes API | Notes |
|---|---|---|---|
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
- **Rewritten:** the app's data and sync layer (~5k lines), chat run handling (~2k), pairing → Hermes
  sign-in (~1k), cross-bot views (~1k). Plugin: ~2–3k lines of Python plus tests.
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
3. **Approvals default:** app chats and tasks go to the phone; others stay where they started, with a
   per-bot switch for "send every approval to my phone". *Recommended.*
4. **End-to-end encrypted push payloads.** *Recommended* (matches Hermes Mobile).
5. **Reaching Hermes from the phone:** Tailscale first (no public exposure); public HTTPS address as
   an advanced option. *Recommended.*
6. **Distribution:** install from our Git repository first; apply to Hermes's catalog once stable.
   *Recommended.*
7. **Supported Hermes versions:** 1.0.3 and newer, with features probed; contract tests per version.
8. **Product focus** given Hermes Mobile: open source, no Google services, no Nous account needed,
   F-Droid, self-hosted push. *Open question for the owner.*

## 5. Build order once approved

1. Plugin skeleton hardened from the spike: P1, P3, P11, P10 (chat works end to end on one bot).
2. App: Hermes sign-in (A1) and chat over the plugin; bot list (A2).
3. P4–P6: approvals, questions, inbox, encrypted push.
4. P2 stop/redirect/queue, P7 task delivery, P8 pairing, P9 storage (pictures, backgrounds).
5. App management screens moved to Hermes's API (A3–A11), cross-bot views (A12).
6. Deploy (bundled + existing Hermes), migration notes, delete the companion.

Each step is its own branch and is tested against the real pinned Hermes (`hermes-plugin/spike/run.sh`).
