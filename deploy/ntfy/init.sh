#!/bin/sh
# One-shot set-up of the ntfy accounts (the ntfy-init service; spec §7).
# Runs in the ntfy image, on the same auth database as the server, before the
# server starts. Safe on every `docker compose up`.
#
# Creates the `companion` user from NTFY_COMPANION_PASSWORD and gives it
# write-only access on up* (the UnifiedPush topics of every phone). Nothing
# else is readable or writable without an account: server.yml says deny-all.
# Phones get their own read-only users from deploy/ntfy-add-phone.sh.
set -eu

if [ -z "${NTFY_COMPANION_PASSWORD:-}" ]; then
  echo "ntfy-init: NTFY_COMPANION_PASSWORD is empty; no companion user made, so the companion cannot send pushes." >&2
  echo "ntfy-init: set it in deploy/.env (see deploy/CHECKLIST.md) and run 'docker compose up -d' again." >&2
  exit 0
fi

export NTFY_PASSWORD="$NTFY_COMPANION_PASSWORD"
if ntfy user add --role=user companion >/dev/null 2>&1; then
  echo "ntfy-init: user companion created"
else
  # Already there (an earlier start, or a changed password in .env).
  ntfy user change-pass companion >/dev/null
  echo "ntfy-init: user companion already existed; password set from .env"
fi
unset NTFY_PASSWORD

ntfy access companion 'up*' write-only >/dev/null
echo "ntfy-init: companion may write to up*, nothing else"
