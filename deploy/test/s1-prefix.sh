#!/bin/sh
# S1(a) on a Hermes from before the #98728 fix (spec §9 S1: "run (a) on one tag
# before the #98728 fix, to prove the test catches that bug").
#
# For each image in deploy/test/prefix-images.txt, in order: boot the test
# stack on it (smoke.sh --keep, HERMES_IMAGE overridden), run S1 with
# S1_EXPECT=bug, tear down. Stops at the first image on which the bug shows
# (no approval.request on the run stream; the run ends without one) and exits 0.
# Exits 1 if no listed image reproduces it.
#
# Results per image: deploy/data/spikes-out-prefix/<tag>/s1/ (results.md,
# results.json, fixtures/run-approval-prefix.sse).
set -eu

cd "$(dirname "$0")/.."
compose() { docker compose --env-file test/test.env -f compose.yaml -f compose.test.yaml "$@"; }

found=""
for image in $(grep -v '^#' test/prefix-images.txt | grep -v '^$'); do
  tag=$(printf '%s' "$image" | sed 's|.*:\(v[^@]*\)@.*|\1|')
  out="$PWD/data/spikes-out-prefix/$tag"
  echo "=== pre-fix candidate $tag"
  export HERMES_IMAGE="$image"
  if ! test/smoke.sh --keep; then
    echo "-- $tag: the test stack did not boot on this image; next"
    compose down -v --remove-orphans >/dev/null 2>&1 || true
    continue
  fi
  if SPIKES_OUT_DIR="$out" S1_EXPECT=bug test/run-spikes.sh s1; then
    found="$tag"
  else
    echo "-- $tag: bug not reproduced"
  fi
  compose down -v --remove-orphans >/dev/null 2>&1 || true
  [ -n "$found" ] && break
done
unset HERMES_IMAGE

if [ -n "$found" ]; then
  echo "PASS: S1(a) catches the #98728 bug on $found"
  [ -n "${GITHUB_STEP_SUMMARY:-}" ] && echo "S1(a) bug mode: reproduced on \`$found\`" >> "$GITHUB_STEP_SUMMARY"
  exit 0
fi
echo "FAIL: no image in test/prefix-images.txt reproduced the bug"
exit 1
