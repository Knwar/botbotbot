#!/bin/sh
# Tests through the front (card "Compose v1 and deploy checklist"):
#   - the companion's event stream is delivered unbuffered;
#   - X-Forwarded-For reaches the companion (and a forged one is not believed).
#
# The Tailscale front needs a real auth key, so this tests the Caddy front, the
# documented fallback, on plain HTTP with the same Caddyfile. It needs the test
# stack to be up (deploy/test/smoke.sh --keep). The Tailscale front itself is
# checked at the live boot, step 10 of deploy/CHECKLIST.md (the address opens on a phone).
set -eu

cd "$(dirname "$0")/.."
compose() { docker compose --env-file test/test.env -f compose.yaml -f compose.test.yaml --profile caddy --profile front "$@"; }
fail() { echo "FAIL: $*"; exit 1; }

echo "== start the front (Caddy, plain HTTP, no host ports)"
compose up -d --wait caddy
# The companion looks up the front's address when it starts and then every
# 30 s; restart it so it knows the front now, instead of waiting.
compose restart companion >/dev/null
compose up -d --wait companion

echo "== a one-time pairing code for the test client"
code=$(compose exec -T companion companion pair --url https://front.test --name front-test | sed -n 's/^ *Code: *//p' | head -n 1 | tr -d '\r')
[ -n "$code" ] || fail "could not make a pairing code"

echo "== client on the backend network, through the front"
out=$(compose run --rm -T -e PAIRING_CODE="$code" front-test) || { echo "$out"; fail "front client"; }
echo "$out"
my_ip=$(printf '%s\n' "$out" | sed -n 's/^MY_IP=//p' | head -n 1)
[ -n "$my_ip" ] || fail "client did not report its address"

echo "== what the companion recorded as the client address"
# node:sqlite is built into Node 24, which the companion image runs.
rows=$(compose exec -T companion node --no-warnings -e '
  const { DatabaseSync } = require("node:sqlite");
  const db = new DatabaseSync("/var/lib/companion/companion.db", { readOnly: true });
  for (const r of db.prepare("SELECT detail FROM audit_log WHERE action = ? ORDER BY id DESC LIMIT 2").all("pair.failed"))
    console.log(JSON.parse(r.detail).client);
')
# Newest first: the straight-to-companion attempt, then the one through the front.
direct_client=$(printf '%s\n' "$rows" | sed -n 1p | tr -d '\r')
front_client=$(printf '%s\n' "$rows" | sed -n 2p | tr -d '\r')
echo "client address of the test container: $my_ip"
echo "recorded through the front:           $front_client"
echo "recorded straight to the companion:   $direct_client"
[ "$front_client" = "$my_ip" ] || fail "through the front the companion saw '$front_client', not the client $my_ip (X-Forwarded-For did not arrive, or the front's address was used)"
echo "X-Forwarded-For reaches the companion: it saw the client, not the front"
[ "$direct_client" = "$my_ip" ] || fail "straight to the companion it recorded '$direct_client' (a forged X-Forwarded-For was believed?)"
echo "a forged X-Forwarded-For from an untrusted sender is ignored"

compose stop caddy >/dev/null
echo "PASS"
