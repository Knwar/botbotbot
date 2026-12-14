#!/bin/sh
# Runs the phase-0 spikes against the running test stack (a Hermes on the fake
# model, started by `deploy/test/smoke.sh --keep`).
#
# A spike is a directory companion/spikes/<id>/ with a run.ts: it runs inside
# the spike-runner container (compose.test.yaml, profile "spikes") on the
# `backend` network, reads HERMES_URL, HERMES_ENV_FILE, HERMES_CONFIG,
# FAKE_MODEL_URL and NTFY_URL, exits 0 when its question is answered, and
# writes its findings and .sse fixtures to $SPIKES_OUT_DIR/<id>/ (results.md,
# results.json, fixtures/). Spikes that need the user's server (S7 push latency
# on the phone, the first eval run on the local model) are not run here.
#
# Before the spikes, Hermes gets the spike config: the baseline
# deploy/hermes/config.yaml with approvals.timeout and agent.clarify_timeout
# cut to $SPIKE_TIMEOUT_S (default 20 s), so S1 can watch a request time out.
#
# A spike that needs a gateway restart (S8's resolve-unknown) writes
# $SPIKES_OUT_DIR/<id>/needs-restart; Hermes is then restarted and
# `run.ts after` runs.
#
# Usage: deploy/test/run-spikes.sh [id ...]   (default: every spike present)
# Env:   SPIKES_OUT_DIR (default deploy/data/spikes-out), S1_EXPECT=bug for the
#        pre-#98728 check (deploy/test/s1-prefix.sh), SPIKE_TIMEOUT_S.
set -eu

cd "$(dirname "$0")/.."
compose() { docker compose --env-file test/test.env -f compose.yaml -f compose.test.yaml --profile spikes "$@"; }
fail() { echo "FAIL: $*"; exit 1; }

SPIKES_OUT_DIR=${SPIKES_OUT_DIR:-$PWD/data/spikes-out}
SPIKE_TIMEOUT_S=${SPIKE_TIMEOUT_S:-20}
export SPIKES_OUT_DIR S1_EXPECT="${S1_EXPECT:-fixed}"
mkdir -p "$SPIKES_OUT_DIR"
# The spike runner runs as UID 10000; the runner's user owns this folder.
chmod 0777 "$SPIKES_OUT_DIR"

if [ "$#" -gt 0 ]; then ids="$*"; else
  ids=$(find ../companion/spikes -mindepth 2 -maxdepth 2 -name run.ts | sed 's|.*/spikes/\([^/]*\)/run.ts|\1|' | sort)
fi
if [ -z "$ids" ]; then
  echo "no spikes yet (companion/spikes/<id>/run.ts); nothing to run"
  exit 0
fi

# The image under test, for the record (results.json "image").
HERMES_IMAGE_REF=$(compose config --format json | node -e '
  let s = ""; process.stdin.on("data", (d) => (s += d)).on("end", () => console.log(JSON.parse(s).services.hermes.image));')
export HERMES_IMAGE_REF
echo "Hermes under test: $HERMES_IMAGE_REF"

wait_healthy() {
  i=0
  while [ "$i" -lt 60 ]; do
    state=$(docker inspect -f '{{.State.Health.Status}}' "$(compose ps -q hermes)" 2>/dev/null || echo missing)
    [ "$state" = healthy ] && return 0
    i=$((i + 1)); sleep 2
  done
  fail "hermes is $state after 120 s"
}

restart_hermes() {
  compose restart hermes >/dev/null
  wait_healthy
  echo "hermes restarted and healthy"
}

echo "== spike config: approvals.timeout and agent.clarify_timeout = ${SPIKE_TIMEOUT_S} s"
grep -q '^  timeout: 900$' hermes/config.yaml || fail "deploy/hermes/config.yaml no longer has 'timeout: 900' under approvals; update run-spikes.sh"
grep -q '^agent:' hermes/config.yaml && fail "deploy/hermes/config.yaml now has an agent: block; merge clarify_timeout into it here"
{
  sed "s/^  timeout: 900\$/  timeout: ${SPIKE_TIMEOUT_S}/" hermes/config.yaml
  printf '\n# Added by deploy/test/run-spikes.sh (spike config)\nagent:\n  clarify_timeout: %s\n' "$SPIKE_TIMEOUT_S"
} | compose run --rm --no-deps -T --entrypoint sh hermes-init -c \
  'cat > /opt/data/config.yaml && chown 10000:10000 /opt/data/config.yaml && grep -nE "^  timeout:|clarify_timeout" /opt/data/config.yaml'
restart_hermes

failed=""
for id in $ids; do
  [ -f "../companion/spikes/$id/run.ts" ] || { echo "== $id: no run.ts"; failed="$failed $id"; continue; }
  echo "== spike $id"
  rm -f "$SPIKES_OUT_DIR/$id/needs-restart" 2>/dev/null || true
  ok=1
  compose run --rm --no-deps spike-runner node "/spikes/$id/run.ts" || ok=0
  if [ -f "$SPIKES_OUT_DIR/$id/needs-restart" ]; then
    echo "-- $id asks for a gateway restart"
    restart_hermes
    compose run --rm --no-deps spike-runner node "/spikes/$id/run.ts" after || ok=0
  fi
  if [ "$ok" = 1 ]; then echo "-- $id: PASS"; else echo "-- $id: FAIL"; failed="$failed $id"; fi
  [ -f "$SPIKES_OUT_DIR/$id/results.md" ] && cat "$SPIKES_OUT_DIR/$id/results.md"
  # In GitHub Actions, show each spike's table on the run's summary page.
  if [ -n "${GITHUB_STEP_SUMMARY:-}" ] && [ -f "$SPIKES_OUT_DIR/$id/results.md" ]; then
    cat "$SPIKES_OUT_DIR/$id/results.md" >> "$GITHUB_STEP_SUMMARY"
  fi
done
[ -z "$failed" ] || { echo "FAIL:$failed"; exit 1; }
echo "PASS"
