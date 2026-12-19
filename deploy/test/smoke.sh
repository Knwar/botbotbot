#!/bin/sh
# Smoke test of the test stack (cards "Compose v0 stack", "Compose v0 booted in CI"):
#   1. the merged config points Hermes at the fake model and nowhere else;
#   2. from a clean state, `up --wait` gets every service healthy, timed
#      (budget: 120 s);
#   3. a chat completion sent to Hermes is answered by the fake model, and the
#      fake model recorded Hermes's request, made with the fake model's id.
# Usage: deploy/test/smoke.sh [--keep]   (--keep leaves the stack running, for
# the spikes that run against it: deploy/test/run-spikes.sh)
set -eu

cd "$(dirname "$0")/.."
compose() { docker compose --env-file test/test.env -f compose.yaml -f compose.test.yaml "$@"; }
fail() { echo "FAIL: $*"; exit 1; }

# data/test is written by the containers (root, UID 10000); a CI runner's user
# may not delete it, so fall back to sudo when it is there without a password.
wipe_data() {
  rm -rf ./data/test 2>/dev/null || sudo -n rm -rf ./data/test 2>/dev/null || true
  [ ! -e ./data/test ] || fail "cannot remove deploy/data/test; delete it and retry"
}

echo "== Hermes is configured for the fake model"
cfg=$(compose config --format json)
model_env=$(printf '%s' "$cfg" | node -e '
  let s = ""; process.stdin.on("data", (d) => (s += d)).on("end", () => {
    const e = JSON.parse(s).services.hermes.environment;
    console.log([e.MODEL_BASE_URL, e.MODEL_NAME].join(" "));
  });')
[ "$model_env" = "http://fake-model:8080/v1 fake-model" ] || fail "hermes model is '$model_env'"
echo "hermes: MODEL_BASE_URL MODEL_NAME = $model_env"

echo "== clean state"
compose down -v --remove-orphans >/dev/null 2>&1 || true
wipe_data

echo "== pull and build (not timed)"
compose pull --quiet --ignore-buildable
compose build --quiet

echo "== up --wait"
start=$(date +%s)
compose up -d --wait --wait-timeout 120
elapsed=$(( $(date +%s) - start ))
compose ps --format 'table {{.Service}}\t{{.Status}}'
echo "all services healthy in ${elapsed}s (budget 120 s)"
[ "$elapsed" -le 120 ] || fail "over budget"

# Every long-running service of the test stack must be up and healthy, not
# merely started: a service without a healthcheck would pass `--wait` silently.
for svc in hermes companion relay ntfy fake-model; do
  state=$(docker inspect -f '{{.State.Health.Status}}' "$(compose ps -q "$svc")" 2>/dev/null || echo missing)
  [ "$state" = healthy ] || fail "$svc is $state"
  echo "$svc: healthy"
done

echo "== Hermes answers through the fake model"
key=$(compose exec -T hermes sh -c 'grep "^API_SERVER_KEY=" /opt/data/.env | cut -d= -f2-')
# Called from the companion container: the same path the real companion uses.
reply=$(compose exec -T -e KEY="$key" companion node -e '
  fetch("http://hermes:8642/v1/chat/completions", {
    method: "POST",
    headers: { "content-type": "application/json", authorization: "Bearer " + process.env.KEY },
    body: JSON.stringify({ model: "hermes-agent", messages: [{ role: "user", content: "ping from smoke test" }] }),
  }).then(async (r) => { const t = await r.text(); if (!r.ok) { console.error(r.status, t); process.exit(1); } console.log(t); },
          (e) => { console.error(e); process.exit(1); });
')
echo "$reply" | grep -q 'fake-model: .*ping from smoke test' || fail "unexpected reply: $reply"
echo "reply carries the fake model's scripted text"

# The requests Hermes made, as the fake model recorded them: how many, and
# which model ids they asked for (must all be the fake model's).
seen=$(compose exec -T fake-model node -e '
  fetch("http://127.0.0.1:8080/_fake/requests").then((r) => r.json()).then((j) => {
    const models = [...new Set(j.requests.map((q) => q.model))];
    console.log(j.count, models.join(","));
  });
')
count=${seen%% *}
models=${seen#* }
[ "$count" -ge 1 ] || fail "fake model saw no request"
[ "$models" = fake-model ] || fail "Hermes asked for model(s) '$models', expected fake-model"
echo "fake model recorded $count request(s) from Hermes, all for model fake-model"

if [ "${1:-}" != "--keep" ]; then
  compose down -v --remove-orphans >/dev/null
  wipe_data
fi
echo "PASS"
