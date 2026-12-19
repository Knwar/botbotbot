# Deploy

The stack you run at home. The app talks to Hermes directly; this folder adds
what Hermes does not have: a push relay, ntfy (where phones pick up
notifications) and an HTTPS front.

- **Bundled**: everything, Hermes included (`compose.yaml`). Start here if
  you do not run Hermes yet. First time: [CHECKLIST.md](CHECKLIST.md).
- **Existing Hermes**: you already run Hermes; this adds the relay, ntfy and
  the front next to it (`compose.existing.yaml`). See
  [Use your existing Hermes](#use-your-existing-hermes).

## Start (bundled)

```sh
cd deploy
./setup.sh
```

The first run copies `.env.example` to `.env`, makes the passwords it needs
and stops so you can fill in the model (`MODEL_BASE_URL`, `MODEL_NAME`) and
the Tailscale lines (`TS_AUTHKEY`, `TS_HOSTNAME`, `TS_TAILNET`). Run it again:
it builds Hermes with the two plugins, sets the Web Access sign-in (it prints
the user name and password once), starts everything and prints a QR code.
In the app: Add a Hermes machine, scan the code, sign in.

Later:

```sh
docker compose up -d --wait   # start (after a reboot it starts by itself)
./setup.sh qr                 # the QR code again
./setup.sh password           # a new sign-in password; every phone signs in again
```

`./setup.sh password` is also how to lock out a lost phone: changing the
password ends every sign-in.

## What runs

| Service | What it does |
|---|---|
| `hermes` | Hermes 1.0.3 with Web Access (sign-in required) on port 9120, every bot served by one gateway (`gateway.multiplex_profiles`), and two plugins on the main bot: Nous's mobile connector 2.0.3 (push) and `botbotbot` (`../hermes-plugin/botbotbot`) |
| `hermes-init` | runs before Hermes on every start: seeds `data/hermes/config.yaml`, installs the plugins, fixes folder permissions, then exits |
| `relay` | the push relay (`../relay`): takes the connector's pushes and posts them, still sealed, to each phone's ntfy topic. Hermes shares its network, so the connector reaches it at `http://127.0.0.1:8088` |
| `ntfy`, `ntfy-init` | UnifiedPush server, deny-all; `ntfy-init` makes the relay's write-only account |
| `tailscale` | the front, on your tailnet only: `:443` Web Access, `:8443` ntfy, `:8444` the relay |
| `caddy` | the fallback front (below), off unless you choose it |

No service publishes a port on this computer (except the Caddy fallback).

Hermes's data is in `data/hermes` (bots, chats, keys, `config.yaml`). It is
yours: back it up, never delete it to "reset".

### What hermes-init does to `data/hermes`

On the first start it copies `hermes/config.yaml` and writes the model from
`.env` into it, and writes `MODEL_API_KEY` and an API server key into
`data/hermes/.env`. After that the model is changed in the app (Models), not
in `.env`. On every start it makes sure that:

- Web Access is on, port 9120, and every bot is served (`multiplex_profiles`);
- the two plugins are on in the main bot, unless you put one in
  `plugins.disabled`;
- the plugin copies it installed (they hold a `BOTBOTBOT_MANAGED` file) match
  the image, in every bot; a plugin you installed yourself is left alone;
- `data/hermes` and each bot's folder are writable by the Hermes user only.
  Hermes refuses a home others may write to, and then a room's second bot
  fails every turn (`runtime_draining`).

Nothing else in your `config.yaml` is touched, and comments are kept.

## Phones and notifications

The app sets push up by itself after sign-in: it pairs Hermes's connector
with the relay and registers the phone's ntfy topic. The phone's ntfy app
(the UnifiedPush distributor) needs an account to read:

```sh
./ntfy-add-phone.sh pixel      # prints the server, a user name and a new password
./ntfy-remove-phone.sh pixel   # that phone no longer gets notifications
```

Accounts: `relay` (made on every start from `NTFY_RELAY_PASSWORD`, may only
send) and one `phone-<name>` per phone (may only read). Nobody else can do
either.

## Webhooks (optional)

Hermes can start a bot when another service calls a webhook. Its listener
(port 8644) is not reachable from outside unless you turn it on:

```sh
docker compose -f compose.yaml -f compose.webhooks.yaml up -d --wait
```

With Tailscale this serves the listener on `:10000` with Funnel, so it is
reachable from the internet (Funnel must be allowed for this node in your
tailnet's policy). With Caddy set `WEBHOOK_DOMAIN`; only `/webhooks/*` is
passed on. Each webhook has its own secret (shown once in the app) and Hermes
refuses unsigned calls. Use the same `-f` options for every later
`docker compose` command, or put
`COMPOSE_FILE=compose.yaml:compose.webhooks.yaml` in `.env`.

## Caddy fallback (no Tailscale)

Set `COMPOSE_PROFILES=caddy` in `.env` and three names that point at this
computer: `CADDY_DOMAIN` (Web Access), `NTFY_DOMAIN`, `RELAY_DOMAIN`. Set
`PUBLIC_URL=https://<CADDY_DOMAIN>` so sign-in and the QR code use it. Caddy
gets certificates and publishes ports 80 and 443. Tailscale is the supported
front; Caddy is what CI tests.

## Use your existing Hermes

You run Hermes already (installed, or in Docker): keep it, and run only the
relay, ntfy and the front next to it. The steps (turn on Web Access, install
the plugins on every bot, point the connector at the relay) are in
[docs/design/existing-hermes.md](../docs/design/existing-hermes.md). In short:

```sh
cd deploy
cp .env.existing.example .env.existing   # HERMES_WEB_URL, TS_*, NTFY_RELAY_PASSWORD
./setup.sh --existing                    # starts the relay, ntfy and the front; prints the QR code
```

## Tests

| Script | What it checks |
|---|---|
| `test/config-check.sh` | the compose files before anything starts: pinned images, no published ports, healthchecks and limits, the front's ports |
| `test/smoke.sh` | from a clean state with the fake model: `setup.sh` sets the sign-in, every service healthy within 180 s, both plugins on, the home not writable by others, a reply |
| `test/ntfy-access.sh` | who may read and write on ntfy |
| `test/front.sh` | a phone's calls through the front (Caddy, plain HTTP): status, sign-in, the socket streaming as it happens, the relay, ntfy |
| `test/e2e.sh` | all of the above, then a second bot and every live smoke of the app (`app/tool/hermes_live/`) against the stack, with a pass/fail line each |

The test stack (`compose.test.yaml`) uses the scripted fake model in
`../tools/fake-model/` and its own data folder (`data/test/`). `test/e2e.sh` uses
a scratch folder outside `deploy/data`, names its containers `dp-e2e-*` and
listens on `127.0.0.1:48120` (Web Access), `:48088` (relay) and `:48080`
(ntfy). It needs docker, node and flutter. Where containers cannot fetch from
GitHub, set `CONNECTOR_SOURCE` to a local copy of
`hermes-official-plugins/hermes-mobile-app-connector` at the pinned commit.

## Image pins

Every image is pinned as `repo:tag@sha256:<digest>`, never `latest`, in
`compose*.yaml`, `hermes/Dockerfile` and `../relay/Dockerfile`; the connector
is pinned by commit. `node scripts/pin-images.mjs --check` fails on a bare tag,
a digest the registry does not have, or one that is not multi-arch (amd64 and
arm64, so a Raspberry Pi works). `--write` bumps them.

## Eval profile

`hermes/profiles/eval/config.yaml` is the template for the read-only profile
the eval harness uses. Render it with
`cd evals && node run.ts --write-profile ../deploy/data/hermes/profiles/eval`;
on the next start `hermes-init` gives it its own API server key. See
`evals/README.md`.

## Secrets

Secrets live only in `.env` files and `data/` (both ignored by git). Never
commit them.
