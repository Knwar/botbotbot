# Push relay

Hermes's official mobile connector (`hermes-mobile-app-connector`) sends a push for every approval,
question, finished reply and task result to "a push relay": `POST {relay}/notify`. Nous's relay
passes those on to Apple and Google. This one passes them on to the phone's UnifiedPush topic on
your own ntfy, so phones without Google services get them too.

The preview inside each push is encrypted by Hermes with a key only Hermes and the phone have. The
relay never opens it. It keeps one small file: for each install key (stored as its SHA-256, never
the key itself), the phones' ntfy topics.

The full contract with the connector, with source references, is in [CONTRACT.md](CONTRACT.md).
It was checked against connector 2.0.3; the relay logs a warning when another version calls it.

## How a phone gets pushes

1. The app pairs a bot with the relay through Hermes:
   `POST /api/plugins/hermes-mobile-app-connector/pair?profile=<bot>` with
   `{"relay_url": "http://127.0.0.1:8088"}` (the relay as Hermes reaches it). Hermes answers with
   the bot's `install_key` and the `preview_key`.
2. The app registers its UnifiedPush endpoint with the relay (the relay as the phone reaches it):
   `POST /register` with `{"install_key": "…", "endpoint": "https://<ntfy>/up…?up=1"}`.
3. Hermes posts each push to `/notify` with the install key; the relay posts it to every topic
   registered for that key. `/unregister` (same body) removes a topic.

Hermes accepts plain `http://` only to a relay on `localhost`; anywhere else it must be `https://`.
In the home stack the relay runs in Hermes's network for that reason.

## What reaches the phone

The connector's JSON as it came, plus `"relay": {"v": 1, "install_id": "…", "fit": "full"}`.
`install_id` (the SHA-256 of the install key, as Hermes reports it) tells the app which bot's
pairing opens the preview.

ntfy keeps at most 4096 bytes of a UnifiedPush message (`?up=1`) and cuts off the rest without an
error (checked with ntfy 2.38.4; without `?up=1` it refuses with 400). Connector 2.0.3's pushes are at
most about 3.4 KB with the relay's field (0.9 to 1.8 KB seen), so they go whole. If one is ever too big, the relay sends less:

- `fit: "sealed"`: only `kind`, `thread_id` and `hermes` (with the sealed preview). Only the
  clear-text title and body, which are always the generic "New activity", are dropped.
- `fit: "minimal"`: only `kind` and the session and event ids. The app shows "open the app" and
  fetches the rest from Hermes.

## Answers to Hermes

As Nous's relay answers: 200 `{"status": "sent", "sent": 1, "failed": 0, "pruned": 0, "filtered": 0}`;
200 with `"status": "failed"` when no phone got it; 404 when no phone is registered for the key.
A topic ntfy answers 404 or 410 for is forgotten. `/activity` (iOS Live Activities) is answered and
dropped; `/devices/…/wake` answers 404.

## Who may register

By default anyone who reaches the relay may register a topic. That is safe enough for the home
stack, where only devices on your tailnet reach it: a registration only sends pushes to a topic on
your own ntfy, the topics are long random names, and the relay takes no other endpoint (so it
cannot be used to post elsewhere). Set `REGISTER_TOKEN` if the relay is reachable by others; the
app then sends `Authorization: Bearer <token>` to `/register` and `/unregister`.

## Run

```
pnpm install
NTFY_PUBLIC_URL=https://ntfy.example DATA_DIR=./data pnpm start
pnpm -s typecheck && pnpm -s lint && pnpm -s test
```

In the home stack it is the `relay` service of `deploy/compose.yaml`, and Hermes runs in its
network (so the connector reaches it at `http://127.0.0.1:8088`); phones reach it at
`https://<host>.<tailnet>.ts.net:8444`, or at `RELAY_DOMAIN` with the Caddy fallback front. With a
Hermes you already run it is in `deploy/compose.existing.yaml` (how Hermes reaches it there:
`docs/design/existing-hermes.md`). The live check against a real Hermes and ntfy is
`relay/live/run.sh` (see its header); `deploy/test/e2e.sh` runs the app's push smoke against the
whole stack.

## Settings (environment)

| Name | Default | What |
|---|---|---|
| `NTFY_PUBLIC_URL` | required | ntfy as phones reach it. Only `/up…` topics on this address can be registered. |
| `NTFY_URL` | `NTFY_PUBLIC_URL` | ntfy as the relay reaches it (the home stack: `http://ntfy:80`). |
| `NTFY_USER`, `NTFY_PASSWORD` | none | ntfy login for posting (the home stack: the write-only `relay` user). Both or neither. |
| `REGISTER_TOKEN` | none | When set, needed to register. |
| `PORT`, `HOST` | `8088`, `0.0.0.0` | Where it listens. |
| `DATA_DIR` | `/var/lib/relay` | Holds `installs.json` (mode 0600). |
| `MAX_MESSAGE_BYTES` | `4096` | Largest message sent to ntfy. |
| `MAX_INSTALLS`, `MAX_ENDPOINTS_PER_INSTALL` | `10000`, `16` | Limits; past the second, a new topic replaces the oldest. |
| `FORWARD_TIMEOUT_MS` | `10000` | How long one post to ntfy may take. |

Logs are JSON lines: what happened, the first 12 characters of the install id, the kind, the size,
and counts. Never a key, a payload or a topic. On SIGTERM the relay finishes the requests in flight
and exits.

## Not covered

- iPhones: no Apple push. Use Nous's relay there, or add APNs here later.
- Web Push encryption (RFC 8291) of the UnifiedPush message: the preview inside is already sealed,
  and the routing fields (kind, session id) are what Nous's relay sees too.
- A real phone was not part of the checks: the live check ends at the ntfy topic.
