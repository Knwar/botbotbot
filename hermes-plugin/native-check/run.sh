#!/usr/bin/env bash
# Research harness for docs/design/hermes-native.md: what Hermes 1.0.3 does on its own.
# Starts the pinned Hermes image with
#   - its own ntfy platform (NTFY_TOPIC=hermes-in, replies to hermes-out) on a minimal ntfy server,
#   - the official hermes-mobile-app-connector at the SHA Hermes 1.0.3's catalog pins,
#   - a stand-in push relay inside Hermes's network namespace (http://127.0.0.1:7777, as the app would pair),
#   - the repo's scripted fake model.
#   hermes-plugin/native-check/run.sh up | down
# Ports on 127.0.0.1: 38642 api_server, 39120 Web Access, 38080 ntfy (GET /_log lists every publish).
# Relay log: docker logs nh-relay.  Scripts (ws_*.py, decrypt.py) run in the Hermes image, see the doc.
set -euo pipefail
here="$(cd "$(dirname "$0")" && pwd)"; repo="$(cd "$here/../.." && pwd)"; work="${NATIVE_DIR:-$here/.work}"
image="nousresearch/hermes-agent@sha256:a573bcc2879965f535d2f4be4dae7165df041f162872afde5ad5d87064682761"
node="node@sha256:0b019592717d952c939500c73f855a8441f7b6d0b9ad4b4cdcaf086c7de477c4"
connector_sha=49283ed8d9b2e96918cc732e631fa49234dfacbb  # plugin-catalog/hermes-mobile-app-connector.yaml in 1.0.3
if [[ "${1:-}" == down ]]; then docker rm -f nh-fake nh-ntfy nh-hermes nh-relay; docker network rm nhnet; exit 0; fi
rm -rf "$work/data"; mkdir -p "$work/data/plugins"
if [[ ! -d "$work/hop" ]]; then
  git clone -q --filter=blob:none --no-checkout https://github.com/NousResearch/hermes-official-plugins.git "$work/hop"
fi
git -C "$work/hop" archive "$connector_sha" hermes-mobile-app-connector | tar -x -C "$work/data/plugins"
cp "$here/config.yaml" "$work/data/config.yaml"
printf 'MODEL_API_KEY=fake\nNTFY_SERVER_URL=http://ntfy:8080\nNTFY_TOPIC=hermes-in\nNTFY_PUBLISH_TOPIC=hermes-out\nNTFY_ALLOWED_USERS=hermes-in\nNTFY_HOME_CHANNEL=hermes-out\nAPI_SERVER_ENABLED=true\nAPI_SERVER_HOST=0.0.0.0\nAPI_SERVER_PORT=8642\nAPI_SERVER_KEY=native-api-key-0123456789abcdef0123\n' > "$work/data/.env"
chmod -R a+rwX "$work"
docker network create nhnet >/dev/null 2>&1 || true
fm="$repo/companion/test/contract/fake-model"
docker run -d --name nh-fake --network nhnet --network-alias fake-model -e PORT=8080 -e FAKE_MODEL_SCENARIOS=/scen/ \
  -v "$fm:/fake-model:ro" -v "$fm/scenarios:/scen:ro" "$node" node /fake-model/main.ts
docker run -d --name nh-ntfy --network nhnet --network-alias ntfy -p 127.0.0.1:38080:8080 -v "$here:/c:ro" "$node" node /c/ntfy-mini.mjs
docker run -d --name nh-hermes --network nhnet -e HERMES_UID=10000 -e HERMES_GID=10000 \
  -e HERMES_DASHBOARD_BASIC_AUTH_USERNAME=admin -e HERMES_DASHBOARD_BASIC_AUTH_PASSWORD=native-password-123 \
  -e HERMES_DASHBOARD_BASIC_AUTH_SECRET=bmF0aXZlLXNlY3JldC1uYXRpdmUtc2VjcmV0LW5hdGl2ZS0xMjM0 \
  -p 127.0.0.1:38642:8642 -p 127.0.0.1:39120:9120 \
  -v "$work/data:/opt/data" "$image" gateway run
docker run -d --name nh-relay --network container:nh-hermes -v "$here:/c:ro" "$node" node /c/relay-stub.mjs
echo "waiting for Hermes..."; for _ in $(seq 1 90); do curl -sf http://127.0.0.1:39120/api/status >/dev/null 2>&1 && break; sleep 2; done
python3 -I "$here/signin.py" > "$work/token.txt"; echo "ready; Web Access token in $work/token.txt"
