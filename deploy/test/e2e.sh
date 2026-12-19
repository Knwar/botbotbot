#!/usr/bin/env bash
# End-to-end test of the bundled stack, from a clean state, with the app's own
# code: brings the stack up with the fake model and real ntfy, then runs
#
#   1. test/smoke.sh          setup.sh sign-in, every service healthy, plugins, a reply
#   2. test/ntfy-access.sh    phone users read only their topics, the relay only writes
#   3. test/front.sh          a phone's calls through the front (Caddy, plain HTTP)
#   4. a second bot, scout    (`hermes profile create --clone`, with the two plugins)
#   5. every live smoke in app/tool/hermes_live/, in one go:
#        hermes_live (sign-in), hermes_chat (chat, with scout), bots_models,
#        integrations (seeded by test/e2e/seed.py), push_tasks (push, tasks, rooms)
#
# and prints a pass/fail line per step. Containers are named dp-e2e-*, host
# ports are 127.0.0.1:48120 (Web Access), :48088 (relay), :48080 (ntfy).
# Hermes's home is a scratch folder (never deploy/data).
#
#   deploy/test/e2e.sh          # run, then tear down
#   deploy/test/e2e.sh --keep   # leave it running;  deploy/test/e2e.sh down
#
# Needs: docker, node, flutter (app/ with `flutter pub get` done). Where the
# containers cannot fetch from GitHub, set CONNECTOR_SOURCE to a local copy of
# hermes-official-plugins/hermes-mobile-app-connector at the pinned commit.
# E2E_PROJECT, E2E_DATA_DIR and E2E_WEB_PORT / E2E_RELAY_PORT / E2E_NTFY_PORT
# change the names, the folder and the ports.
set -uo pipefail

here="$(cd "$(dirname "$0")" && pwd)"; deploy="$(dirname "$here")"; repo="$(dirname "$deploy")"
project=${E2E_PROJECT:-dp-e2e}
export E2E_WEB_PORT=${E2E_WEB_PORT:-48120} E2E_RELAY_PORT=${E2E_RELAY_PORT:-48088} E2E_NTFY_PORT=${E2E_NTFY_PORT:-48080}
export HERMES_DATA_DIR=${E2E_DATA_DIR:-${TMPDIR:-/tmp}/botbotbot-e2e/hermes}
export E2E_TOKEN=${E2E_TOKEN:-$(head -c 24 /dev/urandom | od -An -tx1 | tr -d ' \n')}
export COMPOSE="docker compose -p $project --env-file test/test.env -f compose.yaml -f compose.test.yaml -f test/compose.e2e.yaml"
web="http://127.0.0.1:$E2E_WEB_PORT"
user=$(sed -n 's/^WEB_USER=//p' "$here/test.env")
password=$(sed -n 's/^WEB_PASSWORD=//p' "$here/test.env")
bot2=scout

case "$HERMES_DATA_DIR" in "$deploy"/data | "$deploy"/data/*) echo "E2E_DATA_DIR must not be under deploy/data" >&2; exit 2 ;; /*) ;; *) echo "E2E_DATA_DIR must be absolute" >&2; exit 2 ;; esac

cd "$deploy"
compose() { $COMPOSE "$@"; }
down() {
  compose --profile "*" down -v --remove-orphans >/dev/null 2>&1 || true
  rm -rf "$HERMES_DATA_DIR" 2>/dev/null || sudo -n rm -rf "$HERMES_DATA_DIR" 2>/dev/null || true
}
if [ "${1:-}" = down ]; then down; exit 0; fi
[ "${1:-}" = --keep ] || trap down EXIT
command -v flutter >/dev/null || { echo "flutter is not on PATH" >&2; exit 2; }

results=()
failed=0
step() { # step <name> <command...>: runs it, records pass or fail
  local name=$1; shift
  echo
  echo "======== $name"
  if "$@"; then results+=("pass  $name"); else results+=("FAIL  $name"); failed=1; fi
}
report() {
  echo
  echo "======== e2e results"
  printf '%s\n' "${results[@]}"
  [ "$failed" = 0 ] && echo "PASS" || echo "FAIL"
}

mkdir -p "$(dirname "$HERMES_DATA_DIR")"

# 1-3: the stack itself. smoke.sh starts from a clean state (down -v, a new
# home) and leaves the stack running.
step "smoke (setup.sh, health, plugins, a reply)" sh test/smoke.sh --keep
if [ "$failed" = 1 ]; then report; exit 1; fi
step "ntfy access" sh test/ntfy-access.sh
step "front" sh test/front.sh

# Hermes's gateway is up (some smokes restart it: a plugin switched, webhooks
# turned on).
# A restart a smoke asked for can begin a moment after its call returned, so
# the gateway must read running three times in a row (about 6 seconds).
wait_ready() {
  local i ok=0
  for i in $(seq 1 90); do
    if curl -sf -m 3 "$web/api/status" 2>/dev/null | grep -q '"gateway_state": *"running"'; then
      ok=$((ok + 1)); [ "$ok" -ge 3 ] && return 0
    else
      ok=0
    fi
    sleep 2
  done
  echo "Hermes's gateway is not running after 3 minutes" >&2
  return 1
}

# 4: a second bot: a clone of the main bot (config, .env, skills) with the
# two plugins (managed copies, so hermes-init keeps them up to date), then a
# restart so the gateway serves it.
add_bot() {
  compose exec -T -u 10000 hermes sh -ec "
    /opt/hermes/bin/hermes profile create $bot2 --clone --no-alias >/dev/null
    p=/opt/data/profiles/$bot2
    mkdir -p \$p/plugins
    cp -r /opt/botbotbot/plugins/hermes-mobile-app-connector /opt/botbotbot/plugins/botbotbot \$p/plugins/
    chmod go-w /opt/data/profiles \$p" || return 1
  compose restart hermes >/dev/null
  compose up -d --wait --wait-timeout 180 >/dev/null
  wait_ready && echo "$bot2 added; Hermes is back"
}
step "second bot ($bot2)" add_bot

# 5: the app's live smokes.
seed() {
  compose exec -T -u 10000 hermes /opt/hermes/.venv/bin/python /e2e/seed.py "$bot2"
}
step "seed the integrations smoke" seed

phone=$(COMPOSE="$COMPOSE" ./ntfy-add-phone.sh e2e-phone 2>/dev/null)
ntfy_user=$(printf '%s\n' "$phone" | sed -n 's/^ *User name: *//p')
ntfy_pw=$(printf '%s\n' "$phone" | sed -n 's/^ *Password: *//p')
[ -n "$ntfy_user" ] && [ -n "$ntfy_pw" ] || { echo "ntfy-add-phone.sh gave no user" >&2; failed=1; }

hermes_container=$(docker inspect -f '{{.Name}}' "$(compose ps -q hermes)" | sed 's|^/||')
live() { # live <file> [VAR=value ...]
  local file=$1; shift
  wait_ready || return 1
  (cd "$repo/app" && env HERMES_URL="$web" HERMES_USER="$user" HERMES_PASSWORD="$password" "$@" \
    flutter test --reporter expanded "tool/hermes_live/$file")
}
step "app: sign-in (hermes_live)" live hermes_live_test.dart HERMES_TOKEN="$E2E_TOKEN"
step "app: chat (hermes_chat, with $bot2)" live hermes_chat_live_test.dart HERMES_BOT2="$bot2"
step "app: bots and models (bots_models)" live bots_models_live_test.dart SMOKE_MODEL_URL=http://fake-model:8080/v1
step "app: integrations, library, webhooks (integrations)" live integrations_live_test.dart \
  HERMES_SECOND_BOT="$bot2" HERMES_MCP_COMMAND=/opt/hermes/.venv/bin/python HERMES_MCP_ARGS=/e2e/echo_mcp.py \
  HERMES_LIBRARY_FILE=/opt/data/cache/images/e2e-live.png HERMES_LIBRARY_REPLY=/opt/data/cache/documents/e2e-report.pdf \
  HERMES_CONTAINER="$hermes_container" HERMES_DELIVER=/e2e/deliver.py
step "app: push, tasks, rooms (push_tasks)" live push_tasks_live_test.dart \
  RELAY_URL="http://127.0.0.1:$E2E_RELAY_PORT" NTFY_URL="http://127.0.0.1:$E2E_NTFY_PORT" NTFY_AUTH="$ntfy_user:$ntfy_pw"

report
[ "$failed" = 0 ]
