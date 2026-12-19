# Moving from the companion server to Hermes directly

Earlier versions of botbotbot ran a companion server next to Hermes. The phone
paired with the companion, and the companion talked to Hermes. That server is
gone: the app now talks to Hermes itself, through Hermes's Web Access, and
signs in with Hermes's own login.

## What changes

| Before | Now |
| --- | --- |
| The companion service in the Compose stack | No service of ours in front of Hermes. Its container, database and settings can go. |
| A pairing link or code from the companion, and a device token per phone | Each phone signs in to Hermes's Web Access: a username and password, your own login provider, or an access token. |
| The companion's API server key per bot | Not used. The app does not use Hermes's API server. |
| Pushes sent by the companion to ntfy | Hermes's official mobile connector sends them, through the botbotbot push relay, to your own ntfy. The small `botbotbot` Hermes plugin adds the two it doesn't send (a failed reply, a new pairing request). |
| Devices screen (phones paired with the companion) | Hermes keeps no list of phones. The screen shows this phone's sign-in, with sign-out. |

## 1. Turn on Web Access

In Hermes's `config.yaml`:

```yaml
webapp:
  enabled: true
  host: 0.0.0.0
  port: 9120
```

Set up a sign-in for it (a username and password, or a login provider), then
restart Hermes. For more than the main bot, also turn on
`gateway.multiplex_profiles`; the app's Your Hermes screen can do that for
you once you are signed in.

The phone must reach Web Access: over Tailscale, or over HTTPS. The home stack
publishes it for you. For a Hermes you already run, see
[deploy/README.md](../deploy/README.md).

## 2. Set up push

Pushes need three things on the machine:

- Hermes's official `hermes-mobile-app-connector` plugin, on every bot.
- The botbotbot push relay, where Hermes reaches it on `localhost` (or over
  HTTPS), and ntfy, where the phone reaches it.
- The `botbotbot` Hermes plugin, for failed replies and pairing requests.

The home stack runs the relay and ntfy for you. To run them yourself, see
[relay/README.md](../relay/README.md) and
[hermes-plugin/botbotbot/README.md](../hermes-plugin/botbotbot/README.md).
The app pairs each bot with the connector and registers with the relay when
you turn on notifications.

## 3. Add the machine again

Update the app. A machine you set up with the companion now reads
"Add it again: the app now connects to Hermes directly", on Machines and on
Add a machine.

1. Tap it, or tap **Add again**. You land on the address field of Add a Hermes
   machine.
2. Type the machine's Web Access address, or scan its code.
3. Sign in.
4. When the new entry works, forget the old one from its menu on Machines. It
   is only removed from the phone.

## What is kept, and what isn't

Kept, because it lives on Hermes:

- Your bots (Hermes profiles), their models, keys, persona, memories, skills,
  tools, MCP servers and messaging platforms.
- Chats. Chats you had through the companion were made on Hermes's API server,
  so they show under **Other chats**, read-only. New chats in the app are
  Hermes chats of their own.
- Scheduled tasks. A task that notified through the companion shows Notify as
  off: turn it on again to have it notify through push.

Not kept:

- Bot appearance and chat settings the companion kept in its own database:
  bot colours, pictures, roles, chat backgrounds, and a chat's own model or
  effort. The app now keeps these on Hermes, in each bot's profile; set them
  again.
- The companion's devices, pairing codes and device tokens.
- Answered approvals and questions: Hermes lists open ones only.
- What the phone had cached for the machine. It loads afresh from Hermes when
  you switch to the new entry.
