#!/bin/sh
# The contract test (spec §Testing "Contract", card C8): boots the test stack
# from a clean state (smoke.sh --keep: pinned Hermes + fake model + companion),
# pairs a device, and runs companion/test/contract/run.ts through the companion
# in the contract-runner container (compose.test.yaml, profile "contract").
#
# Results and fixtures: $CONTRACT_OUT_DIR (default deploy/data/contract-out):
#   contract-results.{md,json}
#   fixtures/hermes/<tag>/*.sse     (copy into companion/test/fixtures/hermes/)
#
# Needs `pnpm install` in companion/ first (the runner mounts node_modules).
# Env: HERMES_IMAGE (default: the pin in compose.yaml; the nightly job sets
#      nousresearch/hermes-agent:latest), COMPANION_ALLOW_UNTESTED_HERMES=1
#      (nightly: a Hermes newer than tested.json's max), CONTRACT_OUT_DIR,
#      CONTRACT_WAIT_MS (per wait for a request or a turn's end, default 60000).
set -eu

cd "$(dirname "$0")/.."
compose() { docker compose --env-file test/test.env -f compose.yaml -f compose.test.yaml --profile contract "$@"; }
fail() { echo "FAIL: $*"; exit 1; }

[ -d ../companion/node_modules ] || fail "companion/node_modules is missing; run pnpm install in companion/ first"

CONTRACT_OUT_DIR=${CONTRACT_OUT_DIR:-$PWD/data/contract-out}
export CONTRACT_OUT_DIR
rm -rf "$CONTRACT_OUT_DIR" 2>/dev/null || sudo -n rm -rf "$CONTRACT_OUT_DIR" 2>/dev/null || true
mkdir -p "$CONTRACT_OUT_DIR"
# The runner is UID 10000; the CI user owns this folder.
chmod 0777 "$CONTRACT_OUT_DIR"

echo "== boot the test stack"
test/smoke.sh --keep

HERMES_IMAGE_REF=$(compose config --format json | node -e '
  let s = ""; process.stdin.on("data", (d) => (s += d)).on("end", () => console.log(JSON.parse(s).services.hermes.image));')
export HERMES_IMAGE_REF
echo "Hermes under test: $HERMES_IMAGE_REF"

echo "== pair a device"
PAIRING_CODE=$(compose exec -T companion companion pair --scopes chat,approve,admin --ttl 10m | sed -n 's/^ *Code: *//p' | head -1)
[ -n "$PAIRING_CODE" ] || fail "no pairing code from 'companion pair'"
export PAIRING_CODE

echo "== contract test"
ok=1
compose run --rm --no-deps -e PAIRING_CODE -e CONTRACT_WAIT_MS="${CONTRACT_WAIT_MS:-60000}" contract-runner || ok=0
[ -f "$CONTRACT_OUT_DIR/contract-results.md" ] && cat "$CONTRACT_OUT_DIR/contract-results.md"
if [ -n "${GITHUB_STEP_SUMMARY:-}" ] && [ -f "$CONTRACT_OUT_DIR/contract-results.md" ]; then
  cat "$CONTRACT_OUT_DIR/contract-results.md" >> "$GITHUB_STEP_SUMMARY"
fi
ls "$CONTRACT_OUT_DIR"/fixtures/hermes/*/ 2>/dev/null || echo "no fixtures written"
[ "$ok" = 1 ] || fail "contract test"
echo "PASS"
