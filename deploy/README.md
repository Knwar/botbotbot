# Deploy

The Docker Compose stack you run at home: companion, Hermes, ntfy and a
Tailscale HTTPS front (Caddy as an optional profile). First deploy:
[CHECKLIST.md](CHECKLIST.md).

## Start

```sh
cd deploy
cp .env.example .env      # set MODEL_BASE_URL, MODEL_NAME and the TS_* lines
docker compose up -d --wait
```

`.env.example` turns the Tailscale front on (`COMPOSE_PROFILES=tailscale`), so
`TS_AUTHKEY`, `TS_HOSTNAME` and `TS_TAILNET` must be set too, or `--wait` fails
(see "Tailscale front" below). To boot without a front, remove or change the
`COMPOSE_PROFILES` line.

On first start `hermes-init` seeds `data/hermes/config.yaml` from
`hermes/config.yaml` and generates the Hermes API server key into
`data/hermes/.env`, where the companion reads it. It never overwrites either
file. To re-apply the baseline config, stop the stack and delete
`data/hermes/config.yaml`.

No service publishes a host port. Hermes (8642) is reachable only by the
companion, on the `backend` network.

## Managing Hermes from the app

Set `HERMES_DASHBOARD_TOKEN` in `.env` to let the app make bots, schedule
tasks, switch models, save keys, edit `config.yaml` and open rooms. Hermes then
runs its management API (port 9119) next to the gateway, on the `backend`
network only, and the companion calls it with that token. Leave it empty and
those screens show "not set up"; chat, approvals and push still work.

What to know:

- New bots copy `MODEL_BASE_URL`, `MODEL_NAME` and `MODEL_API_KEY` from the
  companion's environment into their own `.env`, because a Hermes profile
  reads `${VAR}`s only from its own `.env`.
- Task results reach the app through the companion's run collector (every
  30 s), whatever Hermes's own delivery did.
- Saving `config.yaml` from the app goes through Hermes, which writes the file
  back from parsed YAML: comments and formatting are not kept. The companion
  keeps the last 30 saves (secrets masked) as history.
- The app never sees a key's value, only whether it is set.
- Models > Local model servers adds an OpenAI-compatible server (oMLX, Ollama,
  LM Studio, llama.cpp, vLLM, ...) to every bot, new bots included. Hermes
  runs in a container, so `localhost` there is Hermes itself: for a server on
  the same computer use `http://host.docker.internal:<port>/v1` (the `hermes`
  service maps that name on Linux too), otherwise the computer's LAN or
  Tailscale address. The server must listen on `0.0.0.0`, not `127.0.0.1`.

## Tailscale front (how your phone reaches the server)

1. Create an auth key at <https://login.tailscale.com/admin/settings/keys>.
2. In `.env`, set `TS_AUTHKEY`, `TS_HOSTNAME`, `TS_TAILNET`. `COMPOSE_PROFILES=tailscale` is already set
   in the template, so the front is on by default.
3. `docker compose up -d --wait`.

The phone then reaches the companion at `https://<TS_HOSTNAME>.<TS_TAILNET>/`
and ntfy at `https://<TS_HOSTNAME>.<TS_TAILNET>:8443/`, on your tailnet only
(`tailscale/serve.json`, Funnel off). Nothing else is served.

## Phones and notifications (ntfy)

ntfy runs deny-all: nobody reads or writes without an account. Two kinds exist:

- `companion`: made on every start by the `ntfy-init` service from
  `NTFY_COMPANION_PASSWORD` in `.env`. **Write-only** on `up*`: the only
  account that can send a notification.
- one `phone-<name>` per phone, made by you. **Read-only** on `up*`.

```sh
./ntfy-add-phone.sh pixel      # prints server address, user name and a new password; type them into the ntfy app
./ntfy-remove-phone.sh pixel   # after revoking a lost phone with `companion revoke`
```

`test/ntfy-access.sh` (CI) proves each rule against the test stack.

## Deploying for the first time

Follow [CHECKLIST.md](CHECKLIST.md): it is written for someone who is not an
engineer and ends with the address and access to hand back.

## Caddy fallback (without Tailscale; unsupported)

CI tests the front through Caddy as a stand-in for Tailscale, but Tailscale
remains the only supported front.

Set `CADDY_DOMAIN` and `NTFY_DOMAIN` in `.env`, point both at this host, and
run `docker compose --profile caddy up -d` (or set `COMPOSE_PROFILES=caddy` in
`.env` in place of `tailscale`). This profile publishes ports 80
and 443 on the host. Set `PUBLIC_URL=https://<CADDY_DOMAIN>` in `.env` too, so
pairing QR codes point at it.

## Pairing a phone and managing devices

```sh
docker compose exec companion companion pair        # QR code + one-time code (10 min, single use)
docker compose exec companion companion devices     # paired devices
docker compose exec companion companion revoke <id> # its token stops working, its streams close
```

`pair` takes `--scopes chat,approve,admin` (default: all three), `--ttl 10m`,
`--name <label>` and `--url <https url>` (default `PUBLIC_URL`). Scan the QR
code with the app, or paste the URL and code. Every pairing, failed attempt,
rotation and revoke is recorded in the companion's audit log.

`POST /pair` allows 5 attempts a minute per client. The companion tells
clients apart by the `X-Forwarded-For` the front adds, and believes it only
from the front itself (`TRUST_PROXY: tailscale,caddy`). If the front does not
send the header, all clients share one bucket: acceptable on a private
tailnet.

## Test stack (fake model)

`test/smoke.sh` boots `compose.yaml` + `compose.test.yaml` from a clean state.
That stack uses its own project (`botbotbot-test`) and data directory
(`data/test/`), and leaves Tailscale out. The script times how long it takes
for every service to report healthy, then checks that Hermes answers through
the scripted fake model (`companion/test/contract/fake-model/`).

CI (`.github/workflows/ci.yml`, job `stack`) first runs `test/config-check.sh`
(no host ports, healthchecks and limits on every service, Tailscale
`serve.json`), then the same script on every
push and pull request, then `test/ntfy-access.sh` (who may read and write on
ntfy) and `test/front.sh`: it starts the Caddy front (plain HTTP, same
Caddyfile) and a client on `backend` checks that a run's event stream arrives
as it happens (not buffered) and that the companion records the client's real
address from `X-Forwarded-For` (a forged one from an untrusted sender is
ignored). The Tailscale front cannot be tested in CI (it needs a real auth
key); the live boot covers it. A separate job builds the companion image for
`linux/arm64`. Then the phase-0 spikes against that Hermes with
`test/run-spikes.sh` (see `docs/phase0/answers.md`).

## Image pins

Every third-party image is pinned as `repo:tag@sha256:<digest>` (spec §9), in
`compose.yaml`, `compose.test.yaml` and `../companion/Dockerfile`. CI job
`images` runs `node scripts/pin-images.mjs --check`: it fails on a bare tag,
`latest`, a placeholder, a digest the registry does not have, or a pin that is
not a multi-arch index serving both `linux/amd64` and `linux/arm64` (the
server can be a 64-bit Raspberry Pi), and reports a tag that has moved. To pin or bump, run `node scripts/pin-images.mjs --write`
and commit the result on its own.

## Eval profile

`hermes/profiles/eval/config.yaml` is the template for the read-only Hermes
profile the eval harness uses (read-only web tools, eval model routes, private
URLs allowed in that profile only). Render it with
`cd evals && node run.ts --write-profile ../deploy/data/hermes/profiles/eval`.
`data/hermes` is mounted at `/opt/data`, so it appears as
`<HERMES_HOME>/profiles/eval/config.yaml`. On the next start `hermes-init`
generates its `API_SERVER_KEY` in `profiles/eval/.env`. See `evals/README.md`
for the values and what is still unverified.

## Secrets

Secrets live only in `.env` files (ignored by git); copy `.env.example` to
start. `deploy/data/` holds runtime data and is ignored by git.
