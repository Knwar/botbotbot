# The app on Hermes directly

This folder lets the app talk to a Hermes machine (Hermes 1.0.3, its Web
Access) without the companion server.

The app keeps its own contract, `companion/openapi/companion.v1.yaml`, and
the generated client in `packages/companion_api`. For a Hermes machine,
those contract calls never leave the phone. `HermesBackendAdapter` answers
them inside the app by calling Hermes. Screens, providers and their tests
stay as they are. A call can move to Hermes one handler at a time.

## The pieces

| File | What it is |
| --- | --- |
| `auth/hermes_sign_in.dart` | `HermesSignIn`: discover what a machine offers, then sign in (password, browser, token), renew, sign out. |
| `auth/hermes_credential.dart` | `HermesCredential` (this phone's tokens) and `HermesCredentialStore` (secure storage, in the machine's token slot). |
| `auth/loopback_redirect.dart` | `LoopbackRedirect`: the `http://127.0.0.1:<port>` page the browser comes back to. |
| `auth/hermes_address.dart` | `HermesAddress`: normalize an address, read a QR code, build the `/api/ws` URL. |
| `rest/hermes_rest.dart` | `HermesRest`: the dashboard API (`/api/*`) with the bearer, `?profile=`, renewal and typed errors. |
| `socket/hermes_socket.dart` | `HermesSocket`: JSON-RPC 2.0 over `/api/ws`. One per machine, shared. |
| `backend/hermes_backend_adapter.dart` | `HermesBackendAdapter`: the dio transport that answers contract calls. |
| `backend/hermes_backend.dart` | `HermesContext`, `HermesRequest`, `HermesResponse`, `HermesProblem`, `HermesCache`. |
| `backend/moved_handlers.dart` | Which contract calls are answered from Hermes, and by which handler. |
| `backend/handlers/` | The handlers. |
| `backend/contract_routes.g.dart` | Every contract route, generated from the contract. |
| `hermes_machine.dart` | `HermesMachine`: one machine's sign-in, REST client, socket, context and adapter. |
| `hermes_providers.dart` | The Riverpod providers (below). |
| `push/` | Push from Hermes: pairing each bot with the mobile connector and registering with the relay (`push_registrar.dart`), the keys (`push_pairing_store.dart`, secure storage), opening the sealed preview (`sealed_preview.dart`, `hermes_push_message.dart`), answering from a notification (`prompt_answer.dart`). |

Adding a machine is `features/pairing/data/hermes_connect.dart`
(`HermesConnect`) and `features/pairing/presentation/pairing_screen.dart`.

## Getting a machine's socket or client

```dart
// The active machine (null when it is a companion machine).
final machine = ref.watch(activeHermesMachineProvider);

// Any machine, by address.
final socket = ref.watch(hermesSocketProvider(address));
final rest = ref.watch(hermesMachineProvider(address)).rest;

final result = await socket.callMap('session.active_list', {'profile': 'default'});
socket.events.where((e) => e.type == 'message.delta').listen(...);
```

There is one socket per machine. It opens on the first call, reconnects with
backoff, pings (`gateway.ping`) when Hermes asks for a heartbeat, and closes
while the app is in the background (`backgroundStreamGuardProvider`). Do not
open another one.

`HermesMachineRegistry` (`hermesMachineRegistryProvider`) says which paired
machines are Hermes machines. `companionDioProvider` and `machineDioProvider`
install the machine's adapter for those.

## Adding a handler

1. Find the call's key in `backend/contract_routes.g.dart`, for example
   `'GET /bots/{id}/sessions'`.
2. Write the handler in `backend/handlers/`. It gets the machine
   (`HermesContext`) and the call (`HermesRequest`), and returns the
   contract's response schema:

   ```dart
   Future<HermesResponse> listSessions(HermesContext ctx, HermesRequest req) async {
     final bot = req.param('id');
     final r = await ctx.socket.callMap('session.list', {'profile': bot});
     return HermesResponse.json([for (final s in r['sessions'] as List) _session(s)]);
   }
   ```

   - `req.param('id')`, `req.queryParam('limit')`, `req.jsonBody`.
   - `ctx.rest.get('/api/…', bot: id)` for the dashboard API. `bot:` adds
     `?profile=`.
   - `ctx.socket.callMap('method', params)` for `/api/ws`.
   - `ctx.cache.get(key, maxAge, load)` to reuse an answer for a while.
   - Throw `HermesProblem(404, 'bot_not_found')` for a refusal of your own.
     Let Hermes errors through: the adapter maps them (below).
3. Add it to `movedHandlers` in `backend/moved_handlers.dart`.
4. Test it against the fake Hermes in `test/hermes/support/fake_hermes.dart`
   through the generated client (see `test/hermes/backend_test.dart`).
5. Add a line to the table below.

When the contract changes, regenerate the routes from `app/`:

```sh
dart run tool/gen_hermes_routes.dart          # write
dart run tool/gen_hermes_routes.dart --check  # fail if out of date
```

## Calls answered from Hermes

Any other contract call answers HTTP 501 with code `not_moved_yet`. The app
never makes up data for a call that has not moved.

| Call | Handler | From Hermes |
| --- | --- | --- |
| `GET /capabilities` | `getCapabilities` | `/api/status` for the version. `runtime.describe` on the socket for chat and approvals. The dashboard routes probed for the other features (kept 5 minutes). |
| `GET /bots` | `listBots` | `profiles.list` on the socket (the REST list hides our `ui_meta`). |
| `GET\|POST /bots/{id}/hermes/api/sessions`, `GET\|PATCH\|DELETE .../{sid}` | `chat/sessions_handler.dart` | REST `/api/sessions` (source `local`: chats of the app and of Hermes's desktop app); create is `session.create` on the socket. Changes carry `request_id` and the row's `runtime_revision` / `runtime_generation`, as Hermes asks. |
| `GET /bots/{id}/hermes/api/sessions/{sid}/messages` | `listChatMessages` | REST `/api/sessions/{sid}/messages`, rows under `data`. |
| `POST /bots/{id}/hermes/v1/runs`, `GET .../{rid}`, `POST .../{rid}/stop\|steer` | `chat/runs_handler.dart` | A run is one message: `prompt.submit`, `prompt.receipt`, `prompt.cancel`, `session.steer`. Its id is `chat:<session>:<admission>`. |
| `GET /inbox`, `POST /inbox/{id}/resolve\|retry` | `chat/inbox_handler.dart` | `session.active_list` (sessions that wait), `session.resume` (their open prompts), `approval.respond` / `clarify.respond`; retry sends the companion's re-ask message. |
| `GET /messages` | `listBotMessages` | `inbox.list` per bot (results of scheduled jobs that deliver to Hermes's inbox), text from the run's transcript. |
| `POST /bots/{id}/bot-chat` | `openBotChat` | `session.resume {title: "Bot Chat"}`, else `session.create` with that title. |
| `GET /bots/{id}/sessions/archived\|other` | `listArchivedChats`, `listOtherChats` | REST `/api/sessions?archived=only`, `/api/profiles/sessions` without source `local`. |
| `GET\|PUT /bots/{id}/sessions/{sid}/settings` | `chat/chat_settings_handler.dart` | The session's own model and effort (`session.resume` info, `session.mutate` `model` / `reasoning`), `/api/profiles`, `/api/model/options`. |
| `GET /bots/{id}/media`, `POST /bots/{id}/files` | `chat/files_handler.dart` | `/api/files/download` (with the companion's name and folder rules), `/api/chat/file-upload`. |
| `GET /bots/{id}/voice`, `POST .../voice/transcribe\|speak` | `chat/voice_handler.dart` | `/api/audio/voice-config`, `/api/tools/toolsets/stt/config`, `/api/audio/transcribe`, `/api/audio/speak`. |
| `POST /bots`, `POST /bots/{id}/duplicate` | `createBot`, `duplicateBot` (`backend/bots/`) | `POST /api/profiles` (`clone_from` for a copy), tools in `agent.*` (`PUT /api/config`), our settings (`profiles.configure`), the machine's model servers. The connector and the botbotbot plugin are copied from the main bot (`/api/files`), switched on in `plugins.enabled` and loaded (`/api/dashboard/agent-plugins/activate`). |
| `PATCH /bots/{id}`, `DELETE /bots/{id}` | `updateBot`, `deleteBot` | `profiles.configure` (`botbotbot`, and the name as `hermes-bots.title`); `DELETE /api/profiles/{name}`. |
| `GET\|PATCH /bots/{id}/setup` | `getBotSetup`, `updateBotSetup` | `/api/profiles`, `/api/config`, `/api/cron/jobs`, `/api/profiles/sessions`, `/api/learning/graph`, `/api/skills`, `/api/mcp/servers`; `PUT /api/profiles/{name}/description\|model`. |
| `GET\|PUT /bots/{id}/persona` | `getBotPersona`, `putBotPersona` | `/api/profiles/{name}/soul` (SOUL.md). |
| `GET\|PUT\|DELETE /bots/{id}/memories` | `listBotMemories`, `updateBotMemory`, `deleteBotMemory` | `/api/learning/graph`, `/api/learning/node`. |
| `GET\|PUT /bots/{id}/appearance`, `PUT\|DELETE /bots/{id}/appearance/chats/{sid}` | `getBotAppearance`, `putBotAppearance`, `putChatBackground`, `deleteChatBackground` | `profiles.set_asset` for the picture, `profiles.configure` for the rest. |
| `POST /bots/{id}/images`, `GET /bots/{id}/images/{imageId}` | `uploadBotImage`, `getBotImage` | Photos are files in the bot's folder (`botbotbot/images/`, `/api/files/upload\|read`); the picture is the profile avatar (`profiles.get_asset`). |
| `GET /models`, `PUT /models/default`, `PUT /models/scheduled` | `getModels`, `setDefaultModel`, `setScheduledModel` (`backend/models/`) | `/api/model/options`, `/api/env`, `/api/providers/oauth`, `/api/profiles`; `PUT /api/profiles/{name}/model` on the main bot and the bots that follow it; `cron.model` on every bot. |
| `POST /models/providers/{provider}/sign-in`, `GET …/sign-in/{sessionId}` | `startProviderSignIn`, `pollProviderSignIn` | `/api/providers/oauth/{provider}/start\|poll`. |
| `GET\|POST /models/endpoints`, `POST /models/endpoints/test`, `DELETE /models/endpoints/{endpointId}` | `listModelEndpoints`, `saveModelEndpoint`, `testModelEndpoint`, `deleteModelEndpoint` | `/api/providers/custom-endpoints` on every bot (`/validate` to test). A key goes to a bot that lacks it through `/api/env/reveal`. |
| `GET\|PUT /models/routing`, `PUT /models/fallbacks` | `getModelRouting`, `setModelRouting`, `setModelFallbacks` | `/api/config`; changes are made in the raw file (`/api/config/raw`): Hermes's merge cannot take a setting out. |
| `GET /keys`, `PUT\|DELETE /keys/{name}` | `listKeys`, `setKey`, `deleteKey` | `/api/env` (whether each is set, never a value), on every bot. |
| `GET /machine` | `getMachine` (`backend/machine/`) | `/api/status`, `/api/cron/jobs`, `profiles.list`, `/api/actions/doctor/status`. |
| `POST /machine/gateway/restart`, `PUT /machine/scheduler`, `POST /machine/health-check`, `GET /machine/logs` | `restartGateway`, `setScheduler`, `runHealthCheck`, `getLogs` | `/api/gateway/restart`; `/api/cron/jobs/{id}/pause\|resume`; `/api/ops/doctor`; `/api/logs` (keys in lines shortened). |
| `GET\|PUT /config-file`, `GET /config-file/revisions`, `GET /config-file/revisions/{rid}` | `getConfigFile`, `putConfigFile`, `listConfigRevisions`, `getConfigRevision` | `/api/config/raw`, `/api/config/issues`; secrets masked as `<kept on the machine>`; revisions are files in the bot's folder (`botbotbot/config-revisions/`). |
| `GET /health`, `GET /healthz` | `getHealthStatus`, `getHealth` | `/api/health`. |
| `GET /hermes/connection`, `DELETE /hermes/connection/sign-in`, `POST /hermes/connection/fixes/{fix}` | `getHermesConnection`, `signOutOfHermes`, `fixHermes` | The phone's own sign-in, `/api/health`, `/api/auth/me`, `/api/config`, the probed features, each bot's plugins. |
| Skills, skills hub (`/skills/**`, `/skills-hub/**`) | `backend/integrations/skills.dart` | `/api/skills?profile=` per bot, merged by name; `/api/skills/toggle`; `/api/skills/hub/*`. |
| Plugins (`/plugins/**`) | `backend/integrations/plugins.dart` | `/api/dashboard/plugins/hub` and `/catalog`, `/api/dashboard/agent-plugins/*`; on and off per bot in each profile's config (`plugins.enabled` / `plugins.disabled`). |
| MCP servers (`/mcp-servers/**`, `/mcp-catalog`) | `backend/integrations/mcp.dart` | `/api/mcp/servers?profile=` per bot, `/api/mcp/servers/{name}/auth`, `/api/mcp/oauth/flows/{id}`. The catalog is a short list in the app (Hermes's is empty). |
| Bot tools (`/bots/{id}/tools/**`) | `backend/integrations/toolsets.dart` | `/api/tools/toolsets?profile=` and its `/config`, `/models`, `/provider`, `/env`, `/model`, `/post-setup`; `/api/actions/tools-post-setup/status`. |
| Memory providers (`/bots/{id}/memory-providers/**`) | `backend/integrations/memory_providers.dart` | `/api/memory`, `/api/memory/provider`, `/api/memory/providers/{name}/config` and `/setup`. |
| Messaging (`/bots/{id}/messaging/**`) | `backend/messaging/` | `/api/messaging/platforms`, `/api/messaging/catalog/{name}/install`, `/api/messaging/{telegram,whatsapp}/onboarding/*`, `/api/pairing*`. |
| `GET /pairing-requests` | `listPairingRequests` | `/api/pairing?profile=` per bot, less the app's denials. |
| `GET /library`, `DELETE /bots/{id}/library` | `backend/library/library.dart` | `/api/files?path=` over the media folders, `/api/sessions` and their messages for the files replies name; `DELETE /api/files`. |
| Webhooks (`/webhooks/**`) | `backend/library/webhooks.dart` | `/api/webhooks*` (main bot); runs from `/api/sessions?source=webhook` per bot. |
| `GET /usage` | `getUsage` | `/api/analytics/usage` and `/models` per bot, summed. |
| `PUT /push/registration` | `putPushRegistration` | Pairs each bot with the mobile connector (`GET`/`POST /api/plugins/hermes-mobile-app-connector/pair?profile=`, the relay as Hermes reaches it), then `POST /register` on the push relay. `none`: `POST /unregister`. Never unpairs. |
| `POST /push/test` | `sendTestPush` | A test sealed with the bot's keys, sent by the app to the relay's `/notify`. |
| `POST /push/ack` | `ackPush` | Nothing to tell (204). |
| `GET /tasks`, `POST /bots/{id}/tasks`, `GET\|PATCH\|DELETE /bots/{id}/tasks/{jid}` | `tasks/tasks_handlers.dart` | `/api/cron/jobs` (`profile=all` for the list); `PUT {updates}`, `pause`, `resume`. Notify is the job's `deliver` (`push`, `local`) plus a `[SILENT]` line for "only on changes"; report to chat adds `bot-chat`; the follow-up chat is in `ui_meta.botbotbot.taskChats`. |
| `POST /bots/{id}/tasks/{jid}/run`, `…/stop`, `…/runs` | same | `trigger` (waits 8 s), `cancel`, `runs`; a run's answer is the last assistant message of its session. |
| `GET /activity` | `getActivity` | The jobs' live, next and latest runs; webhook runs from `/api/sessions?source=webhook`. |
| `GET\|POST /rooms`, `DELETE /rooms/{rid}`, `GET\|POST /rooms/{rid}/messages` | `rooms/rooms_handlers.dart` | `groups.list`, `groups.create`, `groups.disband`, `groups.log`, `groups.send`. The room screen reads again on `groups.changed`. A bot's `turn.failed` is a message from it with empty text (a real message is never empty); the room and the chat list show "<bot> couldn't answer". Turn events name a bot by member id (`hermes` for the main bot), mapped back to the bot id. |

What these leave out for now:

- `GET /capabilities`: `push` is `unifiedpush` when the connector is ready
  (`…/setup`); `ntfyUrl` is the machine's host on port 8443 unless set per
  machine (`push/push_relay_settings.dart`). The machine's setup QR code
  (`deploy/setup.sh`: `botbotbot://hermes?u=…&relay=…&ntfy=…&hermes_relay=…`)
  sets them: Add a Hermes machine keeps them for that machine once signed in
  (`PushRelaySettings.fromLink`); a pasted link works too.
  `chatTransport` reads `chat_stream`; chat itself goes over `/api/ws`
  (`HermesChatGateway`).
- Bots: Hermes installs a new profile's plugins from the network; the app
  copies them from the main bot instead. When the main bot lacks one, the
  bot shows as not ready on Your Hermes, with the command to install it.
  A copy does not take the connector's phone pairing.
- Models: Hermes cannot switch back to an inline `provider: custom` model
  (deploy's `MODEL_BASE_URL`) by name once a bot moved off it; the config
  editor (or a revision) puts it back.
- Scheduler off pauses every running task and records which in the main
  bot's `ui_meta.botbotbot.schedulerPaused`; on resumes those only.
- The health check runs `hermes doctor`; it is read back when the machine
  is next shown.
- Your Hermes: there is no API server check (the app does not use it) and
  no permissions (`consents` is empty). The `api_server` fix answers 409
  `not_needed`. Signing in with a token, a password or the browser from
  this screen stays unmoved (501): a signed-out phone goes back to the
  app's own sign-in screen. The permission switches are 501 too (none).

## Chat

On a Hermes machine `gatewayProvider` is `HermesChatGateway`
(`lib/hermes/chat/`): the chat goes over the machine's socket, everything
else through the handlers above.

- A message is `prompt.submit`. Its outbox key is the `submission_id`, so a
  retry is not sent twice. Its reply streams from the session's events
  (`message.delta`, `reasoning.*`, `tool.start` / `tool.complete`, up to
  `message.complete`) for that admission. Photos go first with
  `image.attach_bytes` and are named in the message.
- A message that starts with one of Hermes's own commands
  (`commands.catalog`) runs it with `slash.exec`: its output is the reply
  (a skill sends the message it makes).
- Stop is `prompt.cancel`, steer is `session.steer`.
- After the socket comes back, the sessions with a reply on the way catch
  up with `session.events.since` from the last event seen, then attach
  again. A reply whose events Hermes no longer has (it restarted, or more
  than its 512 events per session went by) ends with an error, and the app
  finishes it from the transcript.
- `events()` says `inbox.changed` when a prompt comes or goes, and
  `message.created` / `inbox.changed` when Hermes says the sessions changed
  or the socket came back.

What the chat calls leave out for now:

- `POST .../chat/stream`, `GET .../v1/runs/{rid}/events`, `GET /events`:
  streams, not answered as HTTP (the gateway reads the socket). 501.
- `GET /inbox` lists open prompts only: Hermes keeps no history of answered
  ones. `expiresAt` is known only for a prompt seen as it was asked.
  `retry` works for prompts this app run saw go away.
- `GET /messages` reads Hermes's inbox: only jobs that deliver to it.
- Chat settings: a chat on the bot's model reads as using the bot's.
- `hermesGetCapabilities`, `hermesListModels`, `hermesAddSessionMessage`,
  `hermesAnswerRun*` / `hermesAnswerSession*`, `hermes*Job*`: the app does
  not call them. 501.

### Integrations, messaging, the Library

- `GET /mcp-servers/{name}/oauth-callback` stays 501: the browser comes back
  to Hermes's own page (`/api/mcp/oauth/callback/<name>`, no sign-in needed),
  whose address Hermes builds from the address the phone used, or from
  `dashboard.public_url`. Starting a sign-in clears a return address the
  companion once wrote into the server's config.
- Pairing: Hermes has no per-request deny. A denial is kept in the profile's
  `ui_meta` under `botbotbot-pairing` (`{denied: [{platform, requestId,
  at}]}`, dropped after 3 hours), so every phone sees it. `firstSeenAt` is
  to the minute (Hermes gives the age in minutes).
- Telegram and WhatsApp setups: Hermes keeps them in its memory for a few
  minutes. Which bot started one is kept on the phone for the app's life.
- Webhooks: the address outside services use is Hermes's listener
  (`platforms.webhook.extra.host` and `port`, `http://localhost:8644` by
  default). A loopback or any-address listener gives no `url`; publishing
  the port is up to the machine. Only the main bot's routes.
- A bot switched off a tool is Hermes's own toggle for its `cli` surface,
  which `/api/ws` chats use.
- `POST /actions/{token}`: not moved. A Hermes push has no action token; its
  buttons answer on the socket (`push/prompt_answer.dart`: `session.resume`,
  then `approval.respond` or `clarify.respond`).
- `GET /devices`, `DELETE /devices/{id}`, `POST /devices/self/rotate`,
  `POST /pair`: not moved. Hermes keeps no list of phones; on Hermes the
  devices screen shows this phone's sign-in, with sign-out.
- Tasks: a delivery push names no task, so its tap opens Activity.

## Per-bot settings in Hermes

A bot is a Hermes profile. `default` is the main bot. The app keeps its own
settings in the profile's `ui_meta`, under the key `botbotbot` (write it with
`profiles.configure {name, ui_meta: {botbotbot: {...}}}`):

```json
{"color": "#7FB2F0", "role": "Research analyst", "hidden": false,
 "avatarSeed": "scout", "background": {"kind": "none"}, "chats": []}
```

The bot's name is `displayName` there (Hermes's API cannot set another
profile's `display_name`), also written as the desktop app's bot title
(`ui_meta.hermes-bots.title`); Hermes's `display_name` is read when ours is
missing. Its picture is the profile avatar (`profiles.set_asset`). The
picture's `imageId` is the first 32 hex digits of its SHA-256, so a new
picture gets a new id. A write sends the key's revision
(`ui_meta_expected_revisions`) and reads again on a conflict.

## Errors

A handler's failure becomes the contract's problem document
(`application/problem+json`, `type urn:botbotbot:problem:<code>`, with
`correlationId` and `x-correlation-id`):

| Failure | Answer |
| --- | --- |
| no handler for the route | 501 `not_moved_yet` |
| unknown path / wrong method | 404 `not_found` / 405 `method_not_allowed` |
| `HermesProblem(status, code)` | as given |
| `HermesUnreachable` (no answer) | no answer: a connection error, so the app shows "offline" |
| `HermesSignedOut` (Hermes ended the sign-in) | 401 `hermes_signed_out` (the app goes back to sign-in) |
| `HermesTimeout` | 504 `hermes_timeout` |
| `HermesSocketClosed` | 503 `hermes_unavailable` |
| `HermesHttpError` 400 or 422 | 400 `validation_failed` |
| `HermesHttpError` 403 / 404 / 409 / 413 | `hermes_forbidden` / `not_found` / `conflict` / `too_large` |
| `HermesHttpError` 429 | 429 `rate_limited`, with `Retry-After` |
| `HermesHttpError` 503 | 503 `hermes_unavailable` |
| other `HermesHttpError`, `HermesRpcError` | 502 `hermes_error` |
| anything else | 500 `internal_error` |

The detail is Hermes's own `detail`, when it gave one.

## Signing in

`HermesSignIn` signs in the way Hermes's desktop app does (the native
RFC 8252 flow):

- Username and password: `/auth/native/authorize` with `public_host_hop=1`,
  then `/auth/password-login` (its JSON `next` carries the code), then
  `/auth/native/token`. The password is used once and never stored.
- A login provider (OIDC, a Nous account): the same flow in the system
  browser, back to a `LoopbackRedirect` on `127.0.0.1`. Hermes only accepts a
  loopback redirect.
- An access token: Hermes's deployment token (`HERMES_DASHBOARD_SESSION_TOKEN`),
  checked with `/api/auth/me`. It is never renewed or revoked from the phone.

Tokens rotate on renewal (`/auth/native/refresh`), a minute before they
expire or after a 401. Signing out calls `/auth/logout`, which reads the
session cookies (not the bearer), so the tokens go as those cookies.

The socket signs in with `?token=<access token>`. A refused token is a 403 at
the upgrade.

## Trying it against a real Hermes

```sh
HERMES_URL=http://127.0.0.1:9119 HERMES_USER=admin HERMES_PASSWORD=… \
HERMES_TOKEN=… flutter test tool/hermes_live/hermes_live_test.dart
```

It signs in each way, calls the moved handlers through the generated client,
uses the socket, renews and signs out.
