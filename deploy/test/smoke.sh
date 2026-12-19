#!/bin/sh
# Smoke test of the test stack:
#   1. the merged config points Hermes at the fake model and nowhere else;
#   2. from a clean state, ./setup.sh sets the Web Access sign-in, then
#      `up --wait` gets every service healthy, timed (budget: 180 s);
#   3. both plugins are in the main bot and switched on, the model is written
#      into config.yaml, and Hermes's home is writable by the hermes user only;
#   4. a chat completion sent to Hermes is answered by the fake model, and the
#      fake model recorded Hermes's request, made with the fake model's id.
# Usage: deploy/test/smoke.sh [--keep]   (--keep leaves the stack running, for
# deploy/test/ntfy-access.sh and deploy/test/front.sh)
#
# COMPOSE and HERMES_DATA_DIR may be set (deploy/test/e2e.sh does): the
# defaults are the test project and deploy/data/test/hermes.
set -eu

cd "$(dirname "$0")/.."
COMPOSE=${COMPOSE:-docker compose --env-file test/test.env -f compose.yaml -f compose.test.yaml}
export COMPOSE
compose() { $COMPOSE "$@"; }
fail() { echo "FAIL: $*"; exit 1; }
data=${HERMES_DATA_DIR:-$(sed -n 's/^HERMES_DATA_DIR=//p' test/test.env)}
password=$(sed -n 's/^WEB_PASSWORD=//p' test/test.env)

# The data folder is written by the containers (root, UID 10000); a CI
# runner's user may not delete it, so fall back to sudo when it is there
# without a password.
wipe_data() {
  case "$data" in ./data/test/* | /*) ;; *) fail "refusing to delete $data" ;; esac
  rm -rf "$data" 2>/dev/null || sudo -n rm -rf "$data" 2>/dev/null || true
  [ ! -e "$data" ] || fail "cannot remove $data; delete it and retry"
}

echo "== Hermes is configured for the fake model"
cfg=$(compose config --format json)
model_env=$(printf '%s' "$cfg" | node -e '
  let s = ""; process.stdin.on("data", (d) => (s += d)).on("end", () => {
    const e = JSON.parse(s).services["hermes-init"].environment;
    console.log([e.MODEL_BASE_URL, e.MODEL_NAME].join(" "));
  });')
[ "$model_env" = "http://fake-model:8080/v1 fake-model" ] || fail "hermes model is '$model_env'"
echo "hermes-init: MODEL_BASE_URL MODEL_NAME = $model_env"

echo "== clean state"
compose --profile "*" down -v --remove-orphans >/dev/null 2>&1 || true
wipe_data

echo "== pull, build and sign-in set-up (not timed)"
compose pull --quiet --ignore-buildable
printf '%s\n' "$password" | ENV_FILE=test/test.env ./setup.sh password --password-stdin

echo "== up --wait"
start=$(date +%s)
compose up -d --wait --wait-timeout 180
elapsed=$(( $(date +%s) - start ))
compose ps --format 'table {{.Service}}\t{{.Status}}'
echo "all services healthy in ${elapsed}s (budget 180 s)"
[ "$elapsed" -le 180 ] || fail "over budget"

# Every long-running service of the test stack must be up and healthy, not
# merely started: a service without a healthcheck would pass `--wait` silently.
for svc in hermes relay ntfy fake-model; do
  state=$(docker inspect -f '{{.State.Health.Status}}' "$(compose ps -q "$svc")" 2>/dev/null || echo missing)
  [ "$state" = healthy ] || fail "$svc is $state"
  echo "$svc: healthy"
done

echo "== the plugins and the home"
compose exec -T hermes sh -c '
  set -e
  for p in hermes-mobile-app-connector botbotbot; do
    test -f /opt/data/plugins/$p/plugin.yaml && test -f /opt/data/plugins/$p/BOTBOTBOT_MANAGED
    echo "$p: $(sed -n "s/^version: *//p" /opt/data/plugins/$p/plugin.yaml)"
  done
  /opt/hermes/.venv/bin/python -c "
from ruamel.yaml import YAML
c = YAML(typ=\"safe\").load(open(\"/opt/data/config.yaml\"))
assert {\"hermes-mobile-app-connector\", \"botbotbot\"} <= set(c[\"plugins\"][\"enabled\"]), c[\"plugins\"]
assert c[\"webapp\"][\"enabled\"] and c[\"gateway\"][\"multiplex_profiles\"]
assert (c[\"model\"][\"default\"], c[\"model\"][\"base_url\"]) == (\"fake-model\", \"http://fake-model:8080/v1\"), c[\"model\"]
assert c[\"dashboard\"][\"basic_auth\"][\"password_hash\"].startswith(\"scrypt\$\")
print(\"config.yaml: the model written out, both plugins on, Web Access on with a password hash, multiplex_profiles on\")
"
  mode=$(stat -c %a /opt/data)
  case "$mode" in *[2367]?|*?[2367]) echo "/opt/data is $mode: others may write to it"; exit 1 ;; esac
  echo "/opt/data: $mode"
' || fail "plugins or home"

echo "== Hermes answers through the fake model"
reply=$(compose exec -T hermes /opt/hermes/.venv/bin/python -c '
import json, urllib.request
key = next(l.split("=", 1)[1].strip() for l in open("/opt/data/.env") if l.startswith("API_SERVER_KEY="))
req = urllib.request.Request("http://127.0.0.1:8642/v1/chat/completions", method="POST",
    data=json.dumps({"model": "hermes-agent", "messages": [{"role": "user", "content": "ping from smoke test"}]}).encode(),
    headers={"content-type": "application/json", "authorization": "Bearer " + key})
print(urllib.request.urlopen(req, timeout=60).read().decode())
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
  compose --profile "*" down -v --remove-orphans >/dev/null
  wipe_data
fi
echo "PASS"
