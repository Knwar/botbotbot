#!/bin/sh
# Makes an ntfy user for one phone (spec §7). Run it on the server, in deploy/:
#   ./ntfy-add-phone.sh <phone-name>
#
# The phone only SUBSCRIBES to its UnifiedPush topic, so it gets read-only
# access on up*; only the `companion` user can write. A phone with write access
# could post spoofed notifications into another phone's topic.
set -eu

name="${1:-}"
case "$name" in
  '' | *[!A-Za-z0-9_-]*)
    echo "usage: $0 <phone-name>   (letters, digits, - and _ only)" >&2
    exit 2
    ;;
esac
user="phone-$name"

# 24 random characters from an unambiguous alphabet.
password="$(LC_ALL=C tr -dc 'A-HJ-NP-Za-km-z2-9' </dev/urandom | head -c 24)"

docker compose exec -e NTFY_PASSWORD="$password" ntfy ntfy user add "$user"
docker compose exec ntfy ntfy access "$user" 'up*' ro

. ./.env 2>/dev/null || true
echo
echo "Type these into the ntfy app (Settings > Manage users):"
echo "  Server:   https://${TS_HOSTNAME:-<host>}.${TS_TAILNET:-<tailnet>}:8443"
echo "  Username: $user"
echo "  Password: $password"
