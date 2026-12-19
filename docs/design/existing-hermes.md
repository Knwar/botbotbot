# Use botbotbot with a Hermes you already run

Status: accepted, 2026-12-19. Applies to `deploy/` (`compose.existing.yaml`)
and the app. Replaces the companion-based design of 2026-12-18: the app now
talks to Hermes directly, so nothing of ours sits between them.

## What you run

| Part | Where |
|---|---|
| Hermes 1.0.3 or later, with Web Access, the mobile connector and the `botbotbot` plugin on every bot | yours, unchanged except for the steps below |
| the push relay (`relay/`) | `deploy/compose.existing.yaml` |
| ntfy (phones pick up notifications there) | `deploy/compose.existing.yaml` |
| the front: Tailscale, which gives the phone `https://` for Web Access (:443), ntfy (:8443) and the relay (:8444) | `deploy/compose.existing.yaml` |

The phone signs in to Hermes's own Web Access; we never hold Hermes's keys.
The relay only forwards pushes that are already sealed for the phone.

## 1. Turn on Web Access

Hermes's home is `~/.hermes` for an install (`HERMES_HOME` if set) and
`/opt/data` in Hermes's Docker image. In its `config.yaml`:

```yaml
webapp:
  enabled: true
  host: 0.0.0.0      # so the front's container can reach it
  port: 9120
gateway:
  multiplex_profiles: true   # every bot (profile) served to the app, not only the main one
```

Then set a sign-in. Username and password (what the app's sign-in form uses):

```sh
hermes webapp password --username admin    # asks for the password
```

Changing it later signs every phone out (that is how to lock out a lost
phone). A login provider (your own OIDC, or Nous) works too, as Hermes's docs
describe; the app opens it in the phone's browser. Restart Hermes.

Check: `curl http://127.0.0.1:9120/api/status` answers with Hermes's version.

## 2. Install the connector and the plugin on every bot

Each bot is a profile with its own plugins. For the main bot, then for each
other bot (`hermes profile list`):

```sh
hermes plugins install hermes-mobile-app-connector --enable --yes-deps
hermes plugins install Knwar/botbotbot/hermes-plugin/botbotbot --enable

hermes -p <bot> plugins install hermes-mobile-app-connector --enable --yes-deps
hermes -p <bot> plugins install Knwar/botbotbot/hermes-plugin/botbotbot --enable
```

The connector comes from Hermes's plugin catalog, at the commit the catalog
pins (2.0.3 on Hermes 1.0.3, which is what we test). A bot you add later from
the app gets both plugins from the app.

Hermes in Docker: run these inside its container as its user, for example
`docker exec -u hermes <container> hermes plugins install ...`.

## 3. Start the relay, ntfy and the front

```sh
cd deploy
./setup.sh --existing     # first run makes .env.existing; fill it in, run again
```

`.env.existing` needs:

- `HERMES_WEB_URL`: Web Access as the front's container reaches it
  (`http://host.docker.internal:9120` for an install on the same computer);
- `TS_AUTHKEY`, `TS_HOSTNAME`, `TS_TAILNET`: the front;
- `HERMES_RELAY_URL`: the relay as Hermes reaches it (below).

The second run starts everything and prints a QR code. In the app: Add a
Hermes machine, scan it, sign in. The app then pairs each bot's connector
with the relay and registers the phone with ntfy. Give the phone's ntfy app an
account with `./ntfy-add-phone.sh <name>`.

## 4. Make the relay reachable from Hermes

The connector sends pushes only to `https://`, or to plain `http://` on
localhost. So:

| Hermes runs | How | `HERMES_RELAY_URL` |
|---|---|---|
| installed on the same computer | the relay listens on `127.0.0.1:8088` of this computer (the only port `compose.existing.yaml` publishes) | `http://127.0.0.1:8088` |
| in Docker on the same computer | add `compose.existing.docker.yaml`: the relay runs inside your Hermes container's network, as in the bundled stack. Set `HERMES_CONTAINER`, then put Hermes on this stack's network: `docker network connect --alias relay --alias hermes botbotbot-existing_backend <container>` and `HERMES_WEB_URL=http://hermes:9120` | `http://127.0.0.1:8088` |
| on another computer | that computer joins your tailnet and reaches the relay through the front, over https | `https://<TS_HOSTNAME>.<TS_TAILNET>:8444` |

`HERMES_RELAY_URL` goes into the QR code; the app gives it to the connector
when it pairs.

With `compose.existing.docker.yaml`, the relay lives in your Hermes
container's network: after you restart or recreate that container, run the
`docker network connect` line again (after a recreate) and restart the relay
(`docker compose -f compose.existing.yaml -f compose.existing.docker.yaml
--env-file .env.existing restart relay`). Until then pushes stop.

## What differs from the bundled stack

- Nothing changes your Hermes's settings by itself: the steps above are yours.
  The bundled stack's `hermes-init` does them on every start instead.
- Webhooks: your Hermes's listener (8644) is yours to publish; the front does
  not serve it.
- A Hermes newer than 1.0.3 works; what it no longer offers is hidden in the
  app.

## Not verified

- Hermes installed on Windows or in WSL; another computer reaching the relay
  over the tailnet; a login provider other than username and password. The
  bundled stack's end-to-end test (`deploy/test/e2e.sh`) covers the Docker
  case's relay-in-Hermes's-network layout and the username and password
  sign-in.
