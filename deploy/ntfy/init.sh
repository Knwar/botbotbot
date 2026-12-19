#!/bin/sh
# One-shot set-up of the ntfy accounts (the ntfy-init service; spec §7).
# Runs in the ntfy image, on the same auth database as the server, before the
# server starts. Safe on every `docker compose up`.
#
# Creates the `relay` user from NTFY_RELAY_PASSWORD and gives it write-only
# access on up* (the UnifiedPush topics of every phone): the push relay posts
# as this user. Nothing else is readable or writable without an account:
# server.yml says deny-all. Phones get their own read-only users from
# deploy/ntfy-add-phone.sh. The `companion` user of older stacks is removed.
set -eu

if [ -z "${NTFY_RELAY_PASSWORD:-}" ]; then
  echo "ntfy-init: NTFY_RELAY_PASSWORD is empty; no relay user made, so no push reaches a phone." >&2
  echo "ntfy-init: set it in deploy/.env (deploy/setup.sh makes one) and run 'docker compose up -d' again." >&2
  exit 0
fi

# On a fresh ntfy-auth volume the auth database does not exist yet, and the
# `ntfy user` commands refuse to create it ("please start the server at least
# once"). Start the server briefly on loopback so it creates the file.
AUTH_FILE=/var/lib/ntfy/user.db
if [ ! -f "$AUTH_FILE" ]; then
  NTFY_CACHE_FILE= NTFY_LISTEN_HTTP=127.0.0.1:2586 ntfy serve >/dev/null 2>&1 &
  pid=$!
  i=0
  while [ ! -f "$AUTH_FILE" ] && [ "$i" -lt 50 ]; do sleep 0.2; i=$((i + 1)); done
  kill "$pid" 2>/dev/null || true
  wait "$pid" 2>/dev/null || true
  if [ ! -f "$AUTH_FILE" ]; then
    echo "ntfy-init: could not create $AUTH_FILE" >&2
    exit 1
  fi
  echo "ntfy-init: created the auth database"
fi

export NTFY_PASSWORD="$NTFY_RELAY_PASSWORD"
if ntfy user add --role=user relay >/dev/null 2>&1; then
  echo "ntfy-init: user relay created"
else
  # Already there (an earlier start, or a changed password in .env).
  ntfy user change-pass relay >/dev/null
  echo "ntfy-init: user relay already existed; password set from .env"
fi
unset NTFY_PASSWORD

ntfy access relay 'up*' write-only >/dev/null
echo "ntfy-init: relay may write to up*, nothing else"

# Stacks from before the relay rename had a `companion` user with the same
# rights. Nothing uses it now.
if ntfy user del companion >/dev/null 2>&1; then
  echo "ntfy-init: removed the old companion user"
fi
