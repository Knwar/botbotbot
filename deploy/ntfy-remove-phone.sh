#!/bin/sh
# Removes a phone's ntfy login (spec §7). Run it after revoking a lost phone
# with `docker compose exec companion companion revoke <id>`: revoking stops
# all pushes to that phone, and this also cuts its read access.
#
#   ./ntfy-remove-phone.sh <phone-name>     e.g. ./ntfy-remove-phone.sh pixel
set -eu

cd "$(dirname "$0")"
COMPOSE=${COMPOSE:-docker compose}

name=${1:-}
case "$name" in
  '' | -h | --help)
    echo "usage: $0 <phone-name>   (the name you gave ntfy-add-phone.sh)" >&2
    [ -n "$name" ] && exit 0
    exit 2 ;;
  *[!A-Za-z0-9_-]*) echo "The phone name may only contain letters, digits, - and _." >&2; exit 2 ;;
esac
user="phone-$name"

if ! $COMPOSE exec -T ntfy ntfy user del "$user" >/dev/null; then
  echo "Could not remove $user. Is the name right? Phones set up so far:" >&2
  $COMPOSE exec -T ntfy ntfy user list 2>/dev/null | grep '^user phone-' >&2 || echo "  (none)" >&2
  exit 1
fi
echo "Removed $user. That phone can no longer read its notifications from your server."
