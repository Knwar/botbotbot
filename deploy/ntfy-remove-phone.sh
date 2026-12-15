#!/bin/sh
# Removes a phone's ntfy user (spec §7). Run it after revoking a lost phone in
# the companion: that stops all pushes to it, and this also cuts its read access.
#   ./ntfy-remove-phone.sh <phone-name>
set -eu

name="${1:-}"
case "$name" in
  '' | *[!A-Za-z0-9_-]*)
    echo "usage: $0 <phone-name>" >&2
    exit 2
    ;;
esac

docker compose exec ntfy ntfy user del "phone-$name"
