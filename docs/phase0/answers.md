# Phase 0 answers

A record of the companion-server phases. The companion was removed since; see
[migration-from-companion.md](../migration-from-companion.md).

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
| S1 | Approvals and clarify over the run API | CI job (`stack`), fake-model scenarios `approval-terminal`, `clarify`; (a) on a pre-fix tag: CI job `spikes-prefix` | written; **pending the first CI run** (below) |
| S2 | Hooks | CI job (`stack`) | to write |
| S3 | Shell-less profiles | CI job (`stack`) | to write |
| S4 | Attachments | CI job (`stack`) | to write |
| S5 | WebSocket gateway | CI job (`stack`) | to write |
| S8 | Chat-stream routes, run API facts (incl. session id) | CI job (`stack`), scenarios `multi-step`, `slow-short`, `slow` | written; **pending the first CI run** (below) |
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

## S1 and S8: approvals, clarify, chat-stream routes, run API facts

*Recorded by the card "Spikes S1 + S8", 2026-12-14. Scripts written and
unit-tested against a stub Hermes; **no answer below is confirmed yet**: they
need the first CI run, which waits for the first push.*

### How they run

- Scripts: `companion/spikes/s1/` and `companion/spikes/s8/` (`run.ts` entry,
  `spike.ts` logic, shared `lib/`), run by `deploy/test/run-spikes.sh` in the
  `spike-runner` container. Before them, run-spikes.sh rewrites the test
  Hermes config with `approvals.timeout` and `agent.clarify_timeout` = 20 s
  (so S1 can watch a timeout) and restarts Hermes. S8 asks for a second
  restart halfway (`needs-restart`) for resolve-unknown.
- Pre-#98728 check: `deploy/test/s1-prefix.sh` (CI job `spikes-prefix`) boots
  the stack on each image of `deploy/test/prefix-images.txt` and runs S1 with
  `S1_EXPECT=bug` until one reproduces the bug.
- Fake-model scenarios: `approval-terminal` (`rm -rf /tmp/s1-probe && echo
  s1-probe-$((40+2))`: `s1-probe-42` in the tool result proves the command
  ran), `clarify`, `multi-step`, `slow-short` (6 s), `slow` (45 s). The fake
  model now records each request's last tool result, which is how S1 tells a
  run command from a blocked one.
- Output: `deploy/data/spikes-out/<id>/results.md|json` and `fixtures/*.sse`,
  uploaded as artifacts `spikes-<sha>` and `spikes-prefix-<sha>`; the tables
  also go on the run's summary page. **To commit them** after a run:
  `deploy/test/collect-spike-results.sh <run id>` copies the fixtures to
  `companion/test/fixtures/hermes/<tag>/<spike>/` and the findings to
  `docs/phase0/spikes/<spike>-<tag>.md|json`; then commit. The test
  `events-mapping.test.ts` then fails if a fixture carries an event name that
  `companion/src/events/mapping.ts` does not list.
- Pass rules: S1 (fixed mode) exits 0 only if an approval surfaces, resumes on
  `POST .../approval` and is denied at the timeout; clarify and S1(b) are
  recorded either way. S1 bug mode exits 0 only if the bug shows. S8 exits 0
  when every question has a yes/no (no "unknown").
- Local evidence so far: `pnpm test` in `companion/` (39 tests, incl.
  `test/unit/spikes.test.ts`): each spike gives the right answers against a
  stub Hermes in a "fixed" mode and in a "buggy" (pre-fix, none of the S8
  extras) mode, so every check is shown to tell the two apart.

### What each question needs from the run

What the source says comes from hermes-agent **0.19.0** (PyPI sdist,
`gateway/platforms/api_server.py`, `tools/approval.py`): the newest Hermes
source reachable from the dev sandbox (GitHub and the Docker Hub blob store
are blocked). We pin **v1.0.3**, so every line is "to confirm in CI".

| # | Question | The run records | 0.19.0 source says (to confirm) | Status |
| --- | --- | --- | --- | --- |
| S1(a) | `approval.request` on the run stream; `POST v1/runs/{id}/approval` resumes; timeout denies | a1–a3: event name, fields, `GET v1/runs/{id}` while pending; answer status; whether `s1-probe-42` reached the model; terminal event | `approval.request` with `command, description, pattern_key(s), allow_permanent, choices`; answer body `{choice: once\|session\|always\|deny}`; 409 when none pending; timeout = `approvals.timeout` → "BLOCKED: … timed out" | pending CI |
| S1(a) | same for clarify | a4–a5: event name and fields; which of `{response}`, `{answer}`, `{choice}` `POST v1/runs/{id}/clarify` takes; timeout at `agent.clarify_timeout` | no clarify on the run API in 0.19.0 (gateway-only `tools/clarify_gateway.py`, timeout `agent.clarify_timeout`, default 3600 s) | pending CI |
| S1(a) pre-fix | the test catches #98728 | `a-bug` on the first of v0.21.6, v1.0.1 that reproduces it | — | pending CI |
| S1(b) 1 | real run ID on chat/stream, which event and field | first `run_id`-like field; `GET v1/runs/{id}` → 200? | `run.started` carries `run_id`, but it is minted per turn and **not registered** in /v1/runs | pending CI |
| S1(b) 2 | how approval/clarify appear in the stream | event names, fields, `prompt_id`, `execution_generation` | 0.19.0 chat/stream emits no approval or clarify events | pending CI |
| S1(b) 3 | which route answers them | tries `v1/runs/{rid}/approval\|clarify`, then session routes from `/v1/capabilities` and the spec's guesses | no route in 0.19.0 | pending CI |
| S1(b) 4 | `GET v1/runs/{rid}` shows `pending_controls` | keys matching `pending` | 0.19.0 run status has no `pending_controls` | pending CI |
| → | **chatApprovals** | `run` \| `session` (+ path) \| `none` | 0.19.0 would give `none` | pending CI |
| S8 q1 | where the version is reported | every `version` field in `/health`, `/health/detailed`, `/v1/capabilities` | `GET /health` → `version` (no auth) | pending CI |
| S8 q2 | `Idempotency-Key` de-duplicates `v1/runs` | two POSTs, same key: same run ID? model calls | only on chat completions and responses, **not** v1/runs | pending CI |
| S8 q3 | v1/runs honours `X-Hermes-Session-Id` (#84406) | run's message in `GET api/sessions/{id}/messages`; body `session_id` for comparison | header ignored on v1/runs; body `session_id` used | pending CI |
| → | **runsHonourSessionId** | yes/no from q3 | 0.19.0 would give `false` | pending CI |
| S8 q4 | `Last-Event-ID` resumes | `id:` lines; reconnect with the last ID | no `id:` lines; the stream is dropped when its subscriber disconnects | pending CI |
| S8 q5 | several subscribers per run | two subscriptions, same events? | one shared queue: subscribers split the events | pending CI |
| S8 q6 | chat/stream keeps running after a disconnect | session messages 14 s after disconnecting | the turn is **cancelled** on disconnect | pending CI |
| S8 q7 | 429 at `max_concurrent_runs` (4) | accepted count, `Retry-After`, body | 429 `rate_limit_exceeded`, `Retry-After: 1` | pending CI |
| S8 q8 | which tag carries the #98728 fix | S1(a) on the pinned v1.0.3 + the pre-fix run | (GitHub compare, earlier card: v1.0.2 and v1.0.3 contain f6cd479) | pending CI |
| S8 q9 | `resolve-unknown` after a gateway restart | `GET v1/runs/{id}` after restart; `POST .../resolve-unknown` status and body; a never-existed ID | route not in 0.19.0 | pending CI |

If v1.0.3 behaves like 0.19.0 on S1(b) and q3, the outcome is
`chatApprovals: none` with `runsHonourSessionId: false`, i.e. fallback B
(§5): chat approvals shown as unanswerable, which the PM must tell the user.
The spec expects v1.0.3 to differ (`run`); the first CI run decides.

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

Update: resolved. `COMPOSE_PROFILES=tailscale` is now set by default in
`deploy/.env.example`, so the front is on by default as ADR-5 says; the
profile remains so it can be turned off (remove or change that line).

### D3. Companion liveness route is `/healthz`

The card text says `/health`; the contract (`companion/openapi/companion.v1.yaml`)
defines `GET /healthz`. The placeholder companion and its healthcheck follow
the contract. The real companion (card C1) keeps `GET /healthz` → `{status: ok}`
as a liveness check; the richer §4 body (`companionVersion`, `hermesReachable`,
`hermesVersionChecked`) is not served yet and needs a decision when C3 adds the
Hermes checks (a separate `/health`, or fields on `/capabilities`).

**Decided (PM, card C3):** both routes exist, so no spec change is needed.
- `GET /healthz` → `{status: ok}` stays the **liveness** check that Compose and
  the image `HEALTHCHECK` poll. It never depends on Hermes, so a Hermes outage
  does not restart the companion.
- `GET /health` serves the spec §4 body `{status: ok|degraded,
  companionVersion, hermesReachable, hermesVersionChecked}`. It is `degraded`
  while Hermes is unreachable, its version has not passed the check, or a
  profile key cannot be read (ADR-6: a UID change shows up here). Always 200.

## Hermes version gate: provisional `tested.json`

*Recorded by card C3.* `companion/src/hermes/tested.json` holds **documented
defaults** with `"provisional": true` until P0-8 writes the measured values
and sets it to `false`:

| Field | Provisional value | Why / measured by |
| --- | --- | --- |
| `min`, `max` | `1.0.3`, `1.0.3` | the pinned image tag; P0-8 sets the final pin (§9) |
| `chatApprovals` | `run` | what the Hermes docs describe; S1(b) |
| `runsHonourSessionId` | `false` | issue #84406 assumed open; S8 |

While provisional, the companion logs a warning at boot, `doctor` prints a
WARN line, and `/capabilities` reports `hermes.testedRange.provisional: true`.

**For P0-3/P0-8 to confirm:** where Hermes reports its version. The gate reads
`GET /health` first, then `GET /v1/capabilities` (with the default key), and
takes the first of `version`, `hermes_version`, `server_version` (top level or
under `server`/`hermes`/`gateway`). If neither route reports one, the companion
stays up with `/health` degraded and `/capabilities` 503 (it never exits for
that). If the version it reads is **outside** `min`–`max`, it exits with code 3
by design — so if v1.0.3 reports a different string than its tag, the CI
`stack` job will show the companion restarting; fix `tested.json` (or set
`COMPANION_ALLOW_UNTESTED_HERMES=1` in `compose.test.yaml` until P0-8).
