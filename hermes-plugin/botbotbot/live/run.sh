#!/usr/bin/env bash
# Live check of the botbotbot plugin against the pinned Hermes 1.0.3 image.
# Hermes runs two bots (default, scout) in multi-bot mode, each with the official
# hermes-mobile-app-connector (pinned 2.0.3) and this plugin; a stand-in push relay logs what the
# connector posts; the repo's scripted fake model answers.
#   hermes-plugin/botbotbot/live/run.sh up      start, sign in, pair both bots with the relay stub
#   hermes-plugin/botbotbot/live/run.sh check   failed reply, pairing request, failed scheduled task
#   hermes-plugin/botbotbot/live/run.sh down
# Env: HP_DIR (work dir, default live/.work), HOP_REPO (a clone of hermes-official-plugins; cloned
# when missing). Host ports on 127.0.0.1: 42642 api_server, 42120 Web Access, 42080 ntfy.
set -euo pipefail
here="$(cd "$(dirname "$0")" && pwd)"; repo="$(cd "$here/../../.." && pwd)"; nc="$repo/hermes-plugin/native-check"
work="${HP_DIR:-$here/.work}"; hop="${HOP_REPO:-$work/hop}"
image="nousresearch/hermes-agent@sha256:a573bcc2879965f535d2f4be4dae7165df041f162872afde5ad5d87064682761"
node="node@sha256:0b019592717d952c939500c73f855a8441f7b6d0b9ad4b4cdcaf086c7de477c4"
connector_sha=49283ed8d9b2e96918cc732e631fa49234dfacbb  # hermes-mobile-app-connector 2.0.3, as Hermes 1.0.3's catalog pins
web=http://127.0.0.1:42120
py() { docker exec -u hermes -e HERMES_HOME=/opt/data hp-hermes /opt/hermes/.venv/bin/python "$@"; }

case "${1:-}" in
down)
  docker rm -f hp-fake hp-ntfy hp-hermes hp-relay >/dev/null 2>&1 || true; docker network rm hpnet >/dev/null 2>&1 || true; exit 0 ;;
up)
  rm -rf "$work/data"; mkdir -p "$work/data/profiles/scout"
  if [[ ! -d "$hop/.git" ]]; then
    git clone -q --filter=blob:none --no-checkout https://github.com/NousResearch/hermes-official-plugins.git "$hop"
  fi
  for home in "$work/data" "$work/data/profiles/scout"; do
    mkdir -p "$home/plugins"
    git -C "$hop" archive "$connector_sha" hermes-mobile-app-connector | tar -x -C "$home/plugins"
    mkdir -p "$home/plugins/botbotbot"; cp "$repo"/hermes-plugin/botbotbot/{plugin.yaml,*.py} "$home/plugins/botbotbot/"
  done
  cp "$here/config.yaml" "$work/data/config.yaml"; sed -n '1,/^database:/{/^database:/d;p}' "$here/config.yaml" > "$work/data/profiles/scout/config.yaml"
  printf 'plugins:\n  enabled: [hermes-mobile-app-connector, botbotbot]\n' >> "$work/data/profiles/scout/config.yaml"
  printf 'MODEL_API_KEY=fake\nNTFY_SERVER_URL=http://ntfy:8080\nNTFY_TOPIC=hermes-in\nNTFY_PUBLISH_TOPIC=hermes-out\nNTFY_ALLOWED_USERS=hermes-in\nNTFY_HOME_CHANNEL=hermes-out\nAPI_SERVER_ENABLED=true\nAPI_SERVER_HOST=0.0.0.0\nAPI_SERVER_PORT=8642\nAPI_SERVER_KEY=hp-api-key-default-0123456789abcdef01\n' > "$work/data/.env"
  printf 'MODEL_API_KEY=fake\nAPI_SERVER_KEY=hp-api-key-scout-0123456789abcdef0123\n' > "$work/data/profiles/scout/.env"
  chmod -R a+rwX "$work/data"
  # Hermes refuses a home others may write to (see deploy/hermes/seed.sh).
  chmod go-w "$work/data" "$work/data/profiles" "$work/data/profiles/scout"
  docker network create hpnet >/dev/null 2>&1 || true
  fm="$repo/deploy/test/fake-model"
  docker run -d --name hp-fake --network hpnet --network-alias fake-model -e PORT=8080 -e FAKE_MODEL_SCENARIOS=/scen/ \
    -v "$fm:/fake-model:ro" -v "$fm/scenarios:/scen:ro" "$node" node /fake-model/main.ts >/dev/null
  docker run -d --name hp-ntfy --network hpnet --network-alias ntfy -p 127.0.0.1:42080:8080 -v "$nc:/c:ro" "$node" node /c/ntfy-mini.mjs >/dev/null
  docker run -d --name hp-hermes --network hpnet -e HERMES_UID=10000 -e HERMES_GID=10000 \
    -e HERMES_DASHBOARD_BASIC_AUTH_USERNAME=admin -e HERMES_DASHBOARD_BASIC_AUTH_PASSWORD=native-password-123 \
    -e HERMES_DASHBOARD_BASIC_AUTH_SECRET=aHAtc2VjcmV0LWhwLXNlY3JldC1ocC1zZWNyZXQtaHAtMTIzNDU2Nzg5MA== \
    -p 127.0.0.1:42642:8642 -p 127.0.0.1:42120:9120 \
    -v "$work/data:/opt/data" -v "$here:/live:ro" "$image" gateway run >/dev/null
  docker run -d --name hp-relay --network container:hp-hermes -v "$nc:/c:ro" "$node" node /c/relay-stub.mjs >/dev/null
  wait_up() { for _ in $(seq 1 90); do curl -sf "$web/api/status" >/dev/null 2>&1 && return 0; sleep 2; done; return 1; }
  echo "waiting for Hermes..."; wait_up
  sed -e 's/39120/42120/' "$nc/signin.py" | python3 -I - > "$work/token.txt"
  for bot in default scout; do
    curl -sf -XPOST -H "Authorization: Bearer $(cat "$work/token.txt")" -H 'content-type: application/json' \
      "$web/api/plugins/hermes-mobile-app-connector/pair?profile=$bot" -d '{"relay_url":"http://127.0.0.1:7777"}' > "$work/pair-$bot.json"
  done
  # Pairing starts the connector's push platform in the running gateway (a platform reconcile), no restart.
  echo "ready: paired default and scout; token in $work/token.txt" ;;
check)
  HP_WORK="$work" python3 -I "$here/check.py" ;;
*) echo "usage: $0 up | check | down" >&2; exit 2 ;;
esac
