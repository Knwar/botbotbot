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
| `GET /bots/{id}/images/{imageId}` | `getBotImage` | `profiles.get_asset` (the profile avatar). |
| `GET /machine` | `getMachine` | `/api/status`, `/api/cron/jobs`, `/api/profiles`. |
| `PUT /push/registration` | `putPushRegistration` | Pairs each bot with the mobile connector (`GET`/`POST /api/plugins/hermes-mobile-app-connector/pair?profile=`, the relay as Hermes reaches it), then `POST /register` on the push relay. `none`: `POST /unregister`. Never unpairs. |
| `POST /push/test` | `sendTestPush` | A test sealed with the bot's keys, sent by the app to the relay's `/notify`. |
| `POST /push/ack` | `ackPush` | Nothing to tell (204). |
| `GET /tasks`, `POST /bots/{id}/tasks`, `GET\|PATCH\|DELETE /bots/{id}/tasks/{jid}` | `tasks/tasks_handlers.dart` | `/api/cron/jobs` (`profile=all` for the list); `PUT {updates}`, `pause`, `resume`. Notify is the job's `deliver` (`push`, `local`) plus a `[SILENT]` line for "only on changes"; report to chat adds `bot-chat`; the follow-up chat is in `ui_meta.botbotbot.taskChats`. |
| `POST /bots/{id}/tasks/{jid}/run`, `…/stop`, `…/runs` | same | `trigger` (waits 8 s), `cancel`, `runs`; a run's answer is the last assistant message of its session. |
| `GET /activity` | `getActivity` | The jobs' live, next and latest runs; webhook runs from `/api/sessions?source=webhook`. |
| `GET\|POST /rooms`, `DELETE /rooms/{rid}`, `GET\|POST /rooms/{rid}/messages` | `rooms/rooms_handlers.dart` | `groups.list`, `groups.create`, `groups.disband`, `groups.log`, `groups.send`. The room screen reads again on `groups.changed`. |

What these leave out for now:

- `GET /capabilities`: `push` is `unifiedpush` when the connector is ready
  (`…/setup`); `ntfyUrl` is the machine's host on port 8443 unless set per
  machine (`push/push_relay_settings.dart`).
  `chatTransport` reads `chat_stream` until chat moves to `/api/ws`.
- `POST /actions/{token}`: not moved. A Hermes push has no action token; its
  buttons answer on the socket (`push/prompt_answer.dart`: `session.resume`,
  then `approval.respond` or `clarify.respond`).
- `GET /devices`, `DELETE /devices/{id}`, `POST /devices/self/rotate`,
  `POST /pair`: not moved. Hermes keeps no list of phones; on Hermes the
  devices screen shows this phone's sign-in, with sign-out.
- Tasks: a delivery push names no task, so its tap opens Activity.
- `GET /machine`: the health check reads "not run". The scheduler always
  reads on.
- `GET /bots/{id}/images/{imageId}`: only the bot's picture. Photo
  backgrounds are not stored on Hermes yet (404).

## Per-bot settings in Hermes

A bot is a Hermes profile. `default` is the main bot. The app keeps its own
settings in the profile's `ui_meta`, under the key `botbotbot` (write it with
`profiles.configure {name, ui_meta: {botbotbot: {...}}}`):

```json
{"color": "#7FB2F0", "role": "Research analyst", "hidden": false,
 "avatarSeed": "scout", "background": {"kind": "none"}, "chats": []}
```

The bot's name is Hermes's `display_name`. Its picture is the profile avatar
(`profiles.set_asset`). The picture's `imageId` is the first 32 hex digits of
its SHA-256, so a new picture gets a new id.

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
