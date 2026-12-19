# botbotbot Hermes plugin

A small Hermes plugin that sends the two phone notifications Hermes and its official
`hermes-mobile-app-connector` don't send:

1. **A reply that failed:** "*bot* couldn't finish a reply."
2. **A new pairing request:** "*name* wants to talk to *bot* on *Telegram*", when a stranger on a
   chat app (Telegram, WhatsApp, Discord...) asks to talk to a bot.

Everything else (approvals, questions, finished replies, scheduled-task results and failures,
webhook deliveries, restarts) the connector and Hermes already push.

The plugin sends through the connector's running `push` platform, so it uses the connector's
pairing, push relay and encryption. Title and body are sealed with the phone's preview key; the
relay sees only "Hermes Agent / New activity", the kind `delivery` and the stored session id. The
sealed part carries what the app needs to open the right screen:

| Push | Sealed `hermes` fields | Text |
|---|---|---|
| Failed reply | `kind: failure`, `profile`, `session_id`, `platform`, `source` | title "Reply failed", subtitle the bot, body "*bot* couldn't finish a reply." |
| Pairing request | `kind: pairing`, `profile`, `platform`, `request_id` | title "Pairing request", subtitle the bot, body "*name* wants to talk to *bot* on *Platform*." |

`request_id` is the id `GET /api/pairing?profile=<bot>` lists and approving by request id uses.
The pairing code itself never leaves Hermes (Hermes stores only a hash of it).

The bot's name is its display name (`display_name` in the profile's `profile.yaml`), else the
profile name.

## Which failed replies are pushed

The connector's own rules for reply pushes apply:

- Pushed: chats from the app, the desktop, the CLI and the API server.
- Not pushed: a turn the user stopped; delegated subagent turns; scheduled tasks (Hermes's
  scheduler sends its own "Cron '*name*' failed" notice to the task's delivery targets, so a task
  that delivers to `push` already notifies); Kanban and one-shot runs; chat apps that notify on
  their own (Telegram, WhatsApp...), unless `HERMES_MOBILE_PUSH_HOOK_PLATFORMS` names them; and,
  when the push platform's `quiet_while_active` is on, turns from a computer the user is active at.

How a failure is seen (Hermes 1.0.3): a turn that fails in Hermes's turn finalizer fires
`on_session_end` with `failed`, pushed at once. A turn that fails on a provider error (the provider
refused the request, retries ran out) fires `api_request_error` but no `on_session_end`; the plugin
then waits about 8 seconds, and pushes if no new request started for the session (a retry or a
fallback provider) and the session's newest transcript row is Hermes's `failed_turn` row with an
error. While a retry is waiting out its backoff it keeps looking, for up to 10 minutes.

## Install

Needs Hermes 0.23.6 or later with the `hermes-mobile-app-connector` plugin (2.0.3 tested)
installed, enabled and paired with a phone on the same bot. With multi-bot mode
(`gateway.multiplex_profiles: true`) each bot is a profile, and Hermes loads plugins per profile:
from that profile's own `plugins/` folder, enabled by that profile's `plugins.enabled`. So install
it on every bot that should notify:

```
hermes plugins install Knwar/botbotbot/hermes-plugin/botbotbot --enable           # default bot
hermes -p <bot> plugins install Knwar/botbotbot/hermes-plugin/botbotbot --enable  # each other bot
```

(`owner/repo/path` shorthand; for any other Git URL write `<url>#hermes-plugin/botbotbot`.) A
running gateway loads it at once. Or copy this folder to `<bot home>/plugins/botbotbot/`
(`~/.hermes/plugins/botbotbot/` for the default bot, `~/.hermes/profiles/<bot>/plugins/botbotbot/`
for the others; only `plugin.yaml` and the `*.py` files are needed), add `botbotbot` to that bot's
`plugins.enabled` in `config.yaml`, and restart the gateway.

The plugin must run inside the gateway process (the default, `plugins.isolation: in_process`): it
reaches the connector's live `push` platform there. Under `plugins.isolation: host` it would load
but send nothing (the plugin host process has no gateway; from Hermes's source, not tried).

If the connector is missing, disabled or not paired, the plugin sends nothing and logs one line
saying so. Pairing a phone starts the connector's push platform in the running gateway; no
restart is needed.

## Switching a push off

Per bot, in that bot's `config.yaml` (read on every push, no restart needed):

```yaml
plugins:
  entries:
    botbotbot:
      settings:
        failed_replies: false        # no "couldn't finish a reply" pushes
        pairing_requests: false      # no pairing-request pushes
        pairing_poll_seconds: 15     # how often to look for new pairing requests (5 to 300)
```

or `hermes [-p <bot>] config set plugins.entries.botbotbot.settings.failed_replies false`.
Requests that arrive while pairing pushes are off are not pushed later.

## How it works

- `failed_reply.py`: hooks `on_session_end`, `api_request_error` and `pre_api_request`.
- `pairing_requests.py`: a background thread per bot reads `platforms/pairing/{platform}-pending.json`
  every 15 seconds (no hook fires for a new request) and pushes each new request once. Requests
  already waiting when the gateway starts are not pushed again. Stopped when the plugin unloads.
- `push.py`: finds the connector's `push` adapter for the bot and calls its `send()`.

Private Hermes names, all in `push.live_push_adapter()`: `gateway.run._gateway_runner_ref`,
`runner.adapters`, `runner._profile_adapters` and `runner._primary_profile_name` (the way
`gateway/pairing.py` finds live adapters; no plugin API hands out another platform's adapter).
Hermes file formats read: the pairing files (`gateway/pairing.py`) and the `failed_turn` row,
through Hermes's storage interface (`persistence_assembly`).

## Tests

```
cd hermes-plugin/botbotbot && python3 -m pytest
```

Unit tests use a fake gateway, ctx and push adapter; no Hermes install is needed.

Live, against the pinned Hermes 1.0.3 image, two bots, the connector 2.0.3 and a stand-in relay:

```
HP_DIR=/tmp/hp hermes-plugin/botbotbot/live/run.sh up     # start, sign in, pair both bots
HP_DIR=/tmp/hp hermes-plugin/botbotbot/live/run.sh check  # failed replies, pairing request, failed task
hermes-plugin/botbotbot/live/run.sh down
```
