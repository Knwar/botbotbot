#!/usr/bin/env bash
# Live check of the push relay against the real pinned Hermes and a real ntfy:
#
#   Hermes 1.0.3 + hermes-mobile-app-connector 2.0.3 + the scripted fake model,
#   the relay (this directory's image) in Hermes's network namespace, so the
#   connector reaches it at http://127.0.0.1:8088 (plain http is allowed only
#   to localhost), and ntfy with deny-all access: the relay may only write to
#   up*, the "phone" may only read.
#
# Steps: sign in, pair the connector with the relay (POST .../pair), register
# the phone's topic with the relay, start an app chat that waits on an
# approval and drop the socket, answer it from a fresh socket, then read the
# phone's topic and open each sealed preview with the preview key.
#
#   relay/live/run.sh          # up, check, down
#   KEEP=1 relay/live/run.sh   # leave it running;  relay/live/run.sh down
#
# Needs: docker, python3 with cryptography, the connector source in
# CONNECTOR_SRC (a checkout of hermes-official-plugins/hermes-mobile-app-connector
# at the SHA Hermes's catalog pins). Names start with PREFIX (default pr-),
# host ports with PORT_BASE (default 41000).
set -euo pipefail
here="$(cd "$(dirname "$0")" && pwd)"; relay="$(dirname "$here")"; repo="$(dirname "$relay")"
P="${PREFIX:-pr-}"; B="${PORT_BASE:-41000}"
work="${WORK:-$here/.work}"
hermes_image="nousresearch/hermes-agent@sha256:a573bcc2879965f535d2f4be4dae7165df041f162872afde5ad5d87064682761"
ntfy_image="binwiederhier/ntfy:v2.38.4@sha256:921f9adcb8687d2e72904519b572f7dafdcba51fc37984d0df5466c88ec15559"
node_image="node@sha256:0b019592717d952c939500c73f855a8441f7b6d0b9ad4b4cdcaf086c7de477c4"
net="${P}net"; topic="upRelayLive$RANDOM$RANDOM"
hermes_port=$((B + 120)); relay_port=$((B + 88)); ntfy_port=$((B + 80))
user=admin; password=live-password-123
relay_ntfy_pw=relay-pw-0123456789; phone_pw=phone-pw-0123456789

down() { docker rm -f "${P}fake" "${P}ntfy" "${P}hermes" "${P}relay" >/dev/null 2>&1 || true; docker network rm "$net" >/dev/null 2>&1 || true; }
if [[ "${1:-}" == down ]]; then down; exit 0; fi
[[ -f "${CONNECTOR_SRC:-}/plugin.yaml" ]] || { echo "set CONNECTOR_SRC to the hermes-mobile-app-connector source" >&2; exit 2; }
down; [[ "${KEEP:-}" == 1 ]] || trap down EXIT

echo "== image and data"
docker build -q -t botbotbot/relay:live "$relay" >/dev/null
rm -rf "$work"; mkdir -p "$work/data/plugins"
cp "$here/config.yaml" "$work/data/config.yaml"
printf 'MODEL_API_KEY=fake\n' > "$work/data/.env"
cp -r "$CONNECTOR_SRC" "$work/data/plugins/hermes-mobile-app-connector"
cp "$here"/*.py "$work/"
chmod -R a+rwX "$work"
# Hermes refuses a home others may write to (its private control socket, which a room
# uses to reach a second bot, answers runtime_draining then): keep the homes go-w.
chmod go-w "$work/data"

echo "== containers ($P*)"
docker network create "$net" >/dev/null
docker run -d --name "${P}fake" --network "$net" --network-alias fake-model -e PORT=8080 -e FAKE_MODEL_SCENARIOS=/scen/ \
  -v "$repo/deploy/test/fake-model:/fake-model:ro" -v "$repo/deploy/test/fake-model/scenarios:/scen:ro" \
  "$node_image" node /fake-model/main.ts >/dev/null
docker run -d --name "${P}ntfy" --network "$net" --network-alias ntfy -p "127.0.0.1:$ntfy_port:80" \
  -e NTFY_AUTH_FILE=/tmp/user.db -e NTFY_AUTH_DEFAULT_ACCESS=deny-all -e NTFY_ENABLE_LOGIN=true \
  "$ntfy_image" serve >/dev/null
docker run -d --name "${P}hermes" --network "$net" -e HERMES_UID=10000 -e HERMES_GID=10000 \
  -e HERMES_DASHBOARD_BASIC_AUTH_USERNAME=$user -e HERMES_DASHBOARD_BASIC_AUTH_PASSWORD=$password \
  -e HERMES_DASHBOARD_BASIC_AUTH_SECRET="$(head -c 32 /dev/urandom | base64 | tr -d '=+/')" \
  -p "127.0.0.1:$hermes_port:9120" -p "127.0.0.1:$relay_port:8088" \
  -v "$work/data:/opt/data" "$hermes_image" gateway run >/dev/null
docker run -d --name "${P}relay" --network "container:${P}hermes" --read-only --tmpfs /var/lib/relay:uid=10000,gid=10000 \
  -e NTFY_PUBLIC_URL="http://127.0.0.1:$ntfy_port" -e NTFY_URL=http://ntfy:80 -e NTFY_USER=relay -e NTFY_PASSWORD=$relay_ntfy_pw \
  botbotbot/relay:live >/dev/null

for i in $(seq 1 30); do docker exec "${P}ntfy" ntfy user list >/dev/null 2>&1 && break; sleep 1; done
docker exec -e NTFY_PASSWORD=$relay_ntfy_pw "${P}ntfy" ntfy user add relay >/dev/null
docker exec -e NTFY_PASSWORD=$phone_pw "${P}ntfy" ntfy user add phone >/dev/null
docker exec "${P}ntfy" ntfy access relay 'up*' write-only >/dev/null
docker exec "${P}ntfy" ntfy access phone 'up*' read-only >/dev/null

echo "== waiting for Hermes"
for i in $(seq 1 90); do curl -sf "http://127.0.0.1:$hermes_port/api/status" >/dev/null 2>&1 && break; sleep 2; done
curl -sf "http://127.0.0.1:$relay_port/healthz" >/dev/null || { echo "relay not healthy"; docker logs "${P}relay"; exit 1; }

echo "== pin test against the installed connector"
(cd "$relay" && CONNECTOR_DIR="$work/data/plugins/hermes-mobile-app-connector" pnpm -s vitest run test/contract/connector-pin.test.ts >/dev/null) && echo "connector is 2.0.3, unchanged"

echo "== sign in, pair, register"
python3 "$work/signin.py" 127.0.0.1 "$hermes_port" $user $password > "$work/token.txt"
api="http://127.0.0.1:$hermes_port/api/plugins/hermes-mobile-app-connector"
curl -sf -X POST -H "Authorization: Bearer $(cat "$work/token.txt")" -H 'content-type: application/json' \
  "$api/pair" -d '{"relay_url":"http://127.0.0.1:8088"}' > "$work/pair.json"
python3 -c 'import json,sys; p=json.load(open(sys.argv[1])); print("paired:", {k: p[k] for k in ("install_id","relay_url","source","notifications_ready")})' "$work/pair.json"
python3 - "$work/pair.json" "http://127.0.0.1:$ntfy_port/$topic?up=1" > "$work/register.json" <<'EOF'
import json, sys; print(json.dumps({"install_key": json.load(open(sys.argv[1]))["install_key"], "endpoint": sys.argv[2]}))
EOF
curl -sf -X POST -H 'content-type: application/json' "http://127.0.0.1:$relay_port/register" -d @"$work/register.json"; echo

echo "== approval in an app chat, socket dropped"
hermes_py() { docker run --rm --network "$net" -v "$work:/w" --entrypoint /opt/hermes/.venv/bin/python3 "$hermes_image" "$@"; }
sid=$(hermes_py /w/ws_approval.py "ws://${P}hermes:9120/api/ws" /w/token.txt | tail -1)
echo "session $sid"
for i in $(seq 1 30); do python3 "$work/phone.py" "http://127.0.0.1:$ntfy_port" "$topic" "phone:$phone_pw" "$work/pair.json" | grep -q '"approval"' && break; sleep 1; done
request=$(python3 "$work/phone.py" "http://127.0.0.1:$ntfy_port" "$topic" "phone:$phone_pw" "$work/pair.json" \
  | python3 -c 'import json,sys; print(next(json.loads(l)["opened"]["hermes"]["request_id"] for l in sys.stdin if json.loads(l)["kind"] == "approval"))')
echo "approval request $request (from the push)"

echo "== answered from a fresh socket"
hermes_py /w/ws_answer.py "ws://${P}hermes:9120/api/ws" /w/token.txt "$sid" "$request" once
for i in $(seq 1 30); do python3 "$work/phone.py" "http://127.0.0.1:$ntfy_port" "$topic" "phone:$phone_pw" "$work/pair.json" | grep -q '"reply"' && break; sleep 1; done

echo "== what the phone got"
python3 "$work/phone.py" "http://127.0.0.1:$ntfy_port" "$topic" "phone:$phone_pw" "$work/pair.json" | tee "$work/phone.jsonl"
echo "== relay log"
docker logs "${P}relay" 2>&1 | tee "$work/relay.log"

python3 - "$work/phone.jsonl" <<'EOF'
import json, sys
rows = [json.loads(l) for l in open(sys.argv[1])]
kinds = {r["kind"] for r in rows}
assert {"approval", "reply"} <= kinds, f"missing pushes: {kinds}"
assert all(r["install_id_ok"] and r["opened"] and r["bytes"] <= 4096 for r in rows), rows
print("PASS: approval and reply reached ntfy, sealed, under 4096 bytes, and opened with the preview key")
EOF
