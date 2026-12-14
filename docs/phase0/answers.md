# Phase 0 answers

Assumption table and the Brief fallbacks taken. Filled in by the card
"Phase 0 answers, Hermes pin and tested.json".

## Where each spike runs

*Recorded by the card "Compose v0 booted in CI", on the PM's change of
approach: Docker is not available on the development Mac, and the user's real
Hermes runs on a separate device they deploy to themselves.*

Spikes that only need a Hermes run in GitHub Actions, against the test stack
(`compose.yaml` + `compose.test.yaml`: the pinned Hermes on the scripted fake
model). The `stack` job in `.github/workflows/ci.yml` boots it
(`deploy/test/smoke.sh --keep`), then `deploy/test/run-spikes.sh` runs every
`companion/spikes/<id>/run.ts` inside the `spike-runner` container on the
`backend` network (env: `HERMES_URL`, `HERMES_ENV_FILE`, `FAKE_MODEL_URL`,
`NTFY_URL`). A spike passes when its script exits 0; its findings are written
here by its card.

| Spike | Question | Runs | Status |
| --- | --- | --- | --- |
| S1 | Approvals and clarify over the run API | CI job (`stack`), fake-model scenarios `approval-terminal`, `clarify` | to write |
| S2 | Hooks | CI job (`stack`) | to write |
| S3 | Shell-less profiles | CI job (`stack`) | to write |
| S4 | Attachments | CI job (`stack`) | to write |
| S5 | WebSocket gateway | CI job (`stack`) | to write |
| S8 | Chat-stream routes, run API facts (incl. session id) | CI job (`stack`) | to write |
| S6 | Eval harness | CI (`evals` job, stub Hermes) | done; first real run parked (below) |
| S7 | Push latency on the user's phone | user's server + phone | **parked** until the user's server is reachable |
| First eval run | Eval tasks on the local model (Mac Studio, oMLX) | user's server | **parked** until the user's server is reachable |

What CI cannot answer, because the fake model stands in for a real one: model
quality, latency of a real model, and anything about the user's network,
Tailscale or phone. Those wait for the parked items and the card "Live boot on
the user's Hermes device".

## Image pins and platforms (arm64 for the user's server)

*Recorded by the card "Compose v0 booted in CI", 2026-12-14.* The user's
server is a Linux device, probably a Raspberry Pi (arm64). Every image is
pinned to its **multi-arch index** digest (not a single-platform manifest), so
the same pin pulls the amd64 image on CI runners and the arm64 one on the Pi.
`node deploy/scripts/pin-images.mjs --check` (CI job `images`) fails if a pin
is not an index or lacks `linux/amd64` or `linux/arm64`.

| Image | Pinned index digest | linux/amd64 | linux/arm64 | Other platforms |
| --- | --- | --- | --- | --- |
| `nousresearch/hermes-agent:v1.0.3` | `sha256:a573bcc2879965f535d2f4be4dae7165df041f162872afde5ad5d87064682761` | yes | yes | none |
| `binwiederhier/ntfy:v2.38.4` | `sha256:921f9adcb8687d2e72904519b572f7dafdcba51fc37984d0df5466c88ec15559` | yes | yes | arm/v6, arm/v7 |
| `tailscale/tailscale:v1.106.5` | `sha256:9119cc18a8d35d208f30dab95072c4311516c05f2419bc58b6f380008d10b387` | yes | yes | arm/v7, 386 |
| `caddy:2.11.9` | `sha256:ba5419d52b77fc3e52d78418342ed27f009d9d36dbae790d12a5dfbbde1b4ab7` | yes | yes (arm64/v8) | arm/v6, arm/v7, ppc64le, riscv64, s390x, windows/amd64 |
| `node:24-alpine` (companion base, fake model, spike runner) | `sha256:0b019592717d952c939500c73f855a8441f7b6d0b9ad4b4cdcaf086c7de477c4` | yes | yes (arm64/v8) | s390x |

**Consequence for the deploy:** Hermes and Node publish no 32-bit ARM
(`arm/v7`) image, so the Pi must run a **64-bit** OS (Raspberry Pi OS 64-bit
or another arm64 distribution). The companion image is built from the pinned
Node index, so it builds natively on the Pi. Whether Hermes *runs* well on the
Pi (memory, start time within the 120 s budget) is checked by the card "Live
boot on the user's Hermes device"; CI proves the amd64 side only.

## Departures recorded for P0-8's spec revision

### D1. Hermes terminal backend: `local` inside the Hermes container, not `docker`

*Recorded by the card "Compose v0 stack"; accepted by the PM for phase 0.*

- **Spec says** (§2 Deploy): `deploy/hermes/config.yaml` uses the Docker
  terminal backend with `terminal.docker_network: false`.
- **What we ship:** `terminal.backend: local` (`deploy/hermes/config.yaml`).
  Agent commands run inside the Hermes container itself.
  `terminal.docker_network: false` is kept, so it still applies if the backend
  is ever switched back.
- **Why:** on the `docker` backend, Hermes skips its dangerous-command checks
  ("Container bypass", hermes-agent v1.0.3 `user-guide/security.md`: the
  container is treated as the security boundary). With that backend no
  approval request is ever raised, so S1 cannot test approvals, and the
  product's core loop (answer approvals from the phone) would not exist. The
  `docker` backend would also need the host's Docker socket mounted into
  Hermes, which gives root on the host.
- **The safety boundary that replaces it:** the Hermes container itself.
  - Commands run as the unprivileged `hermes` user (UID/GID 10000, via the
    image's s6 `s6-setuidgid` drop). Only the image's init (s6-overlay) starts
    as root, to fix ownership of `/opt/data`.
  - No host Docker socket is mounted, so a command cannot control the host's
    containers.
  - Limited mounts: only `./data/hermes` at `/opt/data`. The rest of the
    host's filesystem is not visible.
  - `no-new-privileges`, CPU and memory limits (`deploy/compose.yaml`).
  - Network: only the Compose `backend` network, with no published host port.
    Egress to the internet remains (the model provider and web tools need it).
  - Approvals: `approvals.mode: manual`, `cron_mode: deny`,
    `unattended_mode: deny`, plus an `approvals.deny` list. These hold now that
    the checks actually run.
- **To confirm in P0-8:** that commands really run as UID 10000 on the pinned
  tag (`docker compose exec hermes id` during a run), and that S1 sees
  `approval.request` with this backend.

### D2. Tailscale front behind a Compose profile

*Recorded by the card "Compose v0 stack"; accepted by the PM.*

ADR-5 ships the tailscale service by default. It sits behind the profile
`tailscale` instead (`COMPOSE_PROFILES=tailscale` in `deploy/.env`, set
together with `TS_AUTHKEY`), so the stack boots and is testable before the
user adds an auth key. Until then nothing is reachable from outside. The
exposure rules (only the companion on 443 and ntfy on 8443) are checked by
`companion/test/unit/deploy-front.test.ts`, and will be checked live once the
key is added.

### D3. Companion liveness route is `/healthz`

The card text says `/health`; the contract (`companion/openapi/companion.v1.yaml`)
defines `GET /healthz`. The placeholder companion and its healthcheck follow
the contract. The real companion (card C1) keeps `GET /healthz` → `{status: ok}`
as a liveness check; the richer §4 body (`companionVersion`, `hermesReachable`,
`hermesVersionChecked`) is not served yet and needs a decision when C3 adds the
Hermes checks (a separate `/health`, or fields on `/capabilities`).
