# The relay contract of hermes-mobile-app-connector 2.0.3

What Hermes's official mobile connector expects from a push relay, read from its source at
`NousResearch/hermes-official-plugins` `49283ed8` (the SHA Hermes 1.0.3's catalog pins,
`plugin-catalog/hermes-mobile-app-connector.yaml:3`), directory `hermes-mobile-app-connector`.
Paths below are relative to that directory. This is the connector's own behaviour, not a published
API: its `openapi.yaml` covers only its dashboard routes. `test/contract/connector-pin.test.ts`
fails when the connector is not byte for byte this version.

## 1. Requests the connector sends

Every request is a `POST` with `Authorization: Bearer <install key>`, `Content-Type:
application/json` and `User-Agent: hermes-mobile-app-connector/2.0.3`.

| Route | When | Body | Timeout | Code |
|---|---|---|---|---|
| `{relay}/notify` | finished turn (`reply`), waits on the user (`approval`, `clarify`, `sudo`, `secret`, `input`), cron and webhook results (`delivery`), gateway restarts (`system`) | sealed notification, below | 15 s | `push/adapter.py:44,140-151` |
| `{relay}/activity` | Live Activity snapshot (iOS): on every change, detail at most every 15 s, heartbeat every 120 s while a turn runs | `{v, source, profile_key, seq, ttl_seconds, agents[]}`, counts and HMAC ids only | 10 s | `push/activity.py:1-28,62-67,421-431` |
| `{relay}/devices/{id}/wake` | a device tool waits on the phone (iOS background refresh) | `{}` | 4 s | `device/__init__.py:86-104` |

Nothing is sent to the relay at pairing. The connector never registers itself with the relay.

### The `/notify` body

Built by `privacy.protect` (`push/privacy.py:93-165`), always, before every post
(`push/adapter.py:130-137`):

```json
{"title": "Hermes Agent", "body": "New activity. Open Hermes Agent to view.", "kind": "approval",
 "hermes": {"session_id": "…", "source": "cli", "is_subagent": true, "desktop_active": false,
            "sealed": {"v": 1, "data": "<base64: 12-byte nonce | ciphertext | 16-byte tag>"},
            "event_id": "<hmac hex>"},
 "thread_id": "<hmac hex>"}
```

- `kind` is one of `reply approval clarify input sudo secret turn_error credits delivery system`
  (`push/privacy.py:103-105`). The clear-text title and body are always the generic ones above.
- `session_id` (at most 256 characters), `source` (a short label from a fixed list),
  `is_subagent`, `desktop_active` (desktop replies only) and `thread_id` are optional.
- `sealed`: AES-256-GCM under the install's preview key, additional data
  `"hermes-preview-v1:" + sha256_hex(install_key)` (`push/privacy.py:151-154`). The plaintext is
  JSON `{title, subtitle, body, thread_id, hermes: {profile, session_id, kind, request_id,
  question_id, answer_mode, platform, source, …}, issued_at}`, shortened to at most 2000 bytes
  (`push/privacy.py:138-150`).
- Without the key or `cryptography`, `sealed` and `event_id` are missing and
  `hermes.private_preview_unavailable` is `true`; nothing readable is ever sent
  (`push/privacy.py:161-165`, `push/adapter.py:130-137`).
- Size: the largest 2.0.3 body is about 3.3 KB (sealed data at most 2704 base64 characters).
  The recorded bodies are 0.9 to 1.8 KB.

## 2. How the connector reads the answer

`_notify_failure` (`push/adapter.py:154-165`):

- **Delivered:** status 200, and the body is not JSON, or JSON whose `status` is anything but
  `"failed"`. Nous's relay answers `{"status": "sent"|"muted"|"filtered"|"skipped", "sent", "failed",
  "pruned", "filtered"}`; all but `failed` count as delivered (`tests/test_push_delivery.py:145-176`).
- **Failed:** any other status, or 200 with `{"status": "failed", …}`. For a `deliver: push` cron
  job or webhook route the send reports failure (`push/adapter.py:713-740`, `784-812`).
- **404 means "no device paired with this install"**: a hook's push is dropped with one info line
  (`push/adapter.py:1632-1636`, `tests/test_push_delivery.py:186-199`).
- Hook pushes (approvals, replies) go through one background queue of 64; failures are logged and
  dropped, never retried (`push/adapter.py:1620-1668`).
- `/activity`: 404 or 405 means "not supported", 400, 401, 409 or 413 "refused"; both make the
  connector wait an hour. 429, 5xx or no answer: retry in 15 s (`push/activity.py:24-28,62-67,365-393`).
- `/devices/{id}/wake`: any failure only changes the tool's message (`device/__init__.py:100-104`).

## 3. URL rules and redirects

- The relay URL must be `https://`, or `http://` to `127.0.0.1`, `localhost` or `::1` only, since
  the install key rides in every request (`push/pairing.py:45-48,139-145`). Otherwise push is off.
- At pairing the URL must also have no user name or password, no query or fragment, a port from 1
  to 65535 and no spaces or control characters (`push/pairing.py:156-182`). A trailing `/` is
  dropped; the connector appends `/notify` etc. to the URL as given, so a path prefix works.
- Redirects: inside Hermes, `hermes_cli.urllib_security.open_credentialed_url` never sends the key
  to another origin; outside Hermes no redirect is followed (`push/pairing.py:83-102`,
  `tests/test_relay_redirects.py:1-20,110-150`). Our relay never redirects.

## 4. Pairing: where the URL and the install key come from

The app, signed in to Hermes Web Access, calls the connector's dashboard route
(`dashboard/pair_api.py:193-232`, `README.md:66-80`, `openapi.yaml:22-120,324-370`):

```
POST /api/plugins/hermes-mobile-app-connector/pair?profile=<bot>
Content-Type: application/json
{"relay_url": "http://127.0.0.1:8088", "install_key": null}
-> {"install_key", "install_id", "preview_key", "relay_url", "source", "notifications_ready"}
```

- **Who makes the install key:** the connector, with `secrets.token_urlsafe(32)` (43 characters),
  unless the app sends one (32 to 256 URL-safe characters) and the bot has none yet. A bot that
  already has a key keeps it; a different key answers 409 (`push/pairing.py:54-58,450-551`).
- `install_id` is `sha256_hex(install_key)` (`push/pairing.py:199-201`).
- `preview_key` (base64, 32 bytes) is one key for the whole Hermes install, shared by every bot
  (`push/privacy.py:59-86`).
- Pairing is **per bot** (profile): `<profile>/plugin-data/hermes-mobile-push/pairing.json`. All
  phones of one bot share its install key, so the relay sends each push to every phone registered
  under it.
- An operator can set `HERMES_MOBILE_PUSH_RELAY_URL` and `HERMES_MOBILE_PUSH_INSTALL_KEY` (env,
  profile secrets or `platforms.push` in `config.yaml`) instead; they win over `/pair`
  (`push/pairing.py:1-11,327-364`, `plugin.yaml:37-45`).
- `GET …/pair` reports the state without secrets; `DELETE …/pair` unpairs. A running gateway
  follows a re-pair or unpair on its next send (`push/adapter.py:677-680`).

## 5. What our relay does with it

| Route | Who calls | Answer |
|---|---|---|
| `POST /notify` | connector, bearer install key | 401 if the key is missing or not 32–256 URL-safe characters. 404 if no phone is registered for the key. Otherwise posts to every registered endpoint and answers 200 `{"status": "sent"|"failed", "sent", "failed", "pruned", "filtered": 0}`, Nous's shape. An endpoint ntfy answers 404 or 410 for is removed (`pruned`). |
| `POST /activity` | connector | 200 `{"status": "skipped"}`; dropped. Live Activities are iOS only. |
| `POST /devices/{id}/wake` | connector | 404 (iOS background refresh; the connector carries on). |
| `POST /register` | the app | `{"install_key", "endpoint"}` → 200 `{"install_id", "endpoints"}`. |
| `POST /unregister` | the app | same body → 200 `{"install_id", "endpoints"}`. |
| `GET /healthz` | Docker | 200 `{"ok": true}`. |

What the phone receives on its UnifiedPush topic, as JSON: the connector's body unchanged plus
`"relay": {"v": 1, "install_id": "<sha256 of the key>", "fit": "full"}`. `install_id` tells the app
which bot's pairing (and so which additional data) opens `sealed`. The relay never decrypts. See
README.md for the size rule (`fit`).

**The app's pairing steps**, per bot:

1. `POST …/pair?profile=<bot>` with the relay URL **as Hermes reaches it** (bundled stack:
   `http://127.0.0.1:8088`), without `install_key`. Keep `install_key`, `install_id`, `preview_key`.
2. `POST <relay as the phone reaches it>/register` (bundled stack:
   `https://<host>.<tailnet>.ts.net:8444/register`) with that `install_key` and the phone's
   UnifiedPush endpoint (`https://<host>.<tailnet>.ts.net:8443/up…?up=1`), plus
   `Authorization: Bearer <REGISTER_TOKEN>` if the relay has one.
3. On a new endpoint, register again; on unpairing a phone, `/unregister`. Do not `DELETE …/pair`
   while other phones use the bot: that turns push off for all of them.
