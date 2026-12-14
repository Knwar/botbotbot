#!/bin/sh
# Runs the phase-0 spikes against the running test stack (a Hermes on the fake
# model, started by `deploy/test/smoke.sh --keep`).
#
# A spike is a directory companion/spikes/<id>/ with a run.ts: it runs inside
# the spike-runner container (compose.test.yaml, profile "spikes") on the
# `backend` network, reads HERMES_URL, HERMES_ENV_FILE, FAKE_MODEL_URL and
# NTFY_URL, exits 0 when its question is answered, and prints its findings for
# docs/phase0/answers.md. Spikes that need the user's server (S7 push latency
# on the phone, the first eval run on the local model) are not run here.
#
# Usage: deploy/test/run-spikes.sh [id ...]   (default: every spike present)
set -eu

cd "$(dirname "$0")/.."
compose() { docker compose --env-file test/test.env -f compose.yaml -f compose.test.yaml --profile spikes "$@"; }

if [ "$#" -gt 0 ]; then ids="$*"; else
  ids=$(find ../companion/spikes -mindepth 2 -maxdepth 2 -name run.ts | sed 's|.*/spikes/\([^/]*\)/run.ts|\1|' | sort)
fi
if [ -z "$ids" ]; then
  echo "no spikes yet (companion/spikes/<id>/run.ts); nothing to run"
  exit 0
fi

failed=""
for id in $ids; do
  [ -f "../companion/spikes/$id/run.ts" ] || { echo "== $id: no run.ts"; failed="$failed $id"; continue; }
  echo "== spike $id"
  if compose run --rm --no-deps spike-runner node "/spikes/$id/run.ts"; then echo "-- $id: PASS"
  else echo "-- $id: FAIL"; failed="$failed $id"; fi
done
[ -z "$failed" ] || { echo "FAIL:$failed"; exit 1; }
echo "PASS"
