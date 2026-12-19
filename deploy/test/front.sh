#!/bin/sh
# Tests through the front: a phone's calls reach Web Access (sign-in, the
# dashboard API, the socket, streamed), ntfy and the push relay, and the
# socket's events are not held back.
#
# The Tailscale front needs a real auth key, so this tests the Caddy front, the
# documented fallback, on plain HTTP with the same Caddyfile. It needs the test
# stack to be up (deploy/test/smoke.sh --keep). The Tailscale front itself is
# checked at the live boot (deploy/CHECKLIST.md, the address opens on a phone).
set -eu

cd "$(dirname "$0")/.."
COMPOSE=${COMPOSE:-docker compose --env-file test/test.env -f compose.yaml -f compose.test.yaml}
compose() { $COMPOSE --profile caddy --profile front "$@"; }
fail() { echo "FAIL: $*"; exit 1; }

echo "== start the front (Caddy, plain HTTP, no host ports)"
compose up -d --wait caddy

echo "== a phone's calls, from a client on the backend network, through the front"
compose run --rm -T front-test || fail "front client"

compose rm -sf caddy >/dev/null 2>&1
echo "PASS"
