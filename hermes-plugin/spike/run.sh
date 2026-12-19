#!/usr/bin/env bash
# SPIKE harness: a real Hermes (the pinned image) with the botbotbot plugin in two profiles
# (default, scout), the scripted fake model re-streamed word by word, and an ntfy stub.
#   hermes-plugin/spike/run.sh up      # then: node phone.mjs http://127.0.0.1:28765 0 '<script>'
#   hermes-plugin/spike/run.sh down
# Ports on 127.0.0.1: 28642 api_server (+ /p/<profile>/), 28765 plugin listener, 29120 Web Access.
set -euo pipefail
here="$(cd "$(dirname "$0")" && pwd)"; repo="$(cd "$here/../.." && pwd)"
work="${SPIKE_DIR:-$here/.work}"
image="nousresearch/hermes-agent@sha256:a573bcc2879965f535d2f4be4dae7165df041f162872afde5ad5d87064682761"
node="node@sha256:0b019592717d952c939500c73f855a8441f7b6d0b9ad4b4cdcaf086c7de477c4"
if [[ "${1:-}" == down ]]; then docker rm -f sp-fake sp-stream sp-ntfy sp-hermes; docker network rm spikenet; exit 0; fi
rm -rf "$work"; mkdir -p "$work/data/profiles/scout" "$work/scenarios"
cp "$repo"/companion/test/contract/fake-model/scenarios/*.json "$here"/scenarios/*.json "$work/scenarios/"
cp "$here/home/config.yaml" "$work/data/config.yaml"; cp "$here/home/scout.config.yaml" "$work/data/profiles/scout/config.yaml"
for home in "$work/data" "$work/data/profiles/scout"; do mkdir -p "$home/plugins"; cp -r "$repo/hermes-plugin/botbotbot" "$home/plugins/"; done
common='MODEL_API_KEY=fake\nBOTBOTBOT_TOKEN=spike-phone-token\nBOTBOTBOT_ALLOWED_USERS=phone\nBOTBOTBOT_NTFY_URL=http://ntfystub:8080\nBOTBOTBOT_NTFY_TOPIC=phone-topic\n'
printf "API_SERVER_ENABLED=true\nAPI_SERVER_HOST=0.0.0.0\nAPI_SERVER_PORT=8642\nAPI_SERVER_KEY=spike-api-key-default-0123456789abcdef\n${common}BOTBOTBOT_HOME_CHANNEL=default~tasks\n" > "$work/data/.env"
printf "API_SERVER_KEY=spike-api-key-scout-0123456789abcdef\n${common}BOTBOTBOT_HOME_CHANNEL=scout~tasks\n" > "$work/data/profiles/scout/.env"
chmod -R a+rwX "$work"
docker network create spikenet >/dev/null 2>&1 || true
docker run -d --name sp-fake --network spikenet --network-alias fake-model -e PORT=8080 -e FAKE_MODEL_SCENARIOS=/scen/ \
  -v "$work/scenarios:/scen:ro" -v "$repo/companion/test/contract/fake-model:/fake-model:ro" "$node" node /fake-model/main.ts
docker run -d --name sp-stream --network spikenet --network-alias stream-model -v "$here:/c:ro" "$node" node /c/stream-proxy.mjs
docker run -d --name sp-ntfy --network spikenet --network-alias ntfystub -v "$here:/c:ro" "$node" node /c/ntfy-stub.mjs
docker run -d --name sp-hermes --network spikenet -e HERMES_UID=10000 -e HERMES_GID=10000 \
  -e HERMES_DASHBOARD_BASIC_AUTH_USERNAME=admin -e HERMES_DASHBOARD_BASIC_AUTH_PASSWORD=spike-password-123 \
  -e HERMES_DASHBOARD_BASIC_AUTH_SECRET=c3Bpa2Utc2VjcmV0LXNwaWtlLXNlY3JldC1zcGlrZS0xMjM0 \
  -p 127.0.0.1:28642:8642 -p 127.0.0.1:28765:8765 -p 127.0.0.1:29120:9120 \
  -v "$work/data:/opt/data" "$image" gateway run
echo "waiting for Hermes..."; until curl -sf http://127.0.0.1:28765/botbotbot/health >/dev/null; do sleep 2; done; echo ready
