#!/bin/sh
# One-shot seeding of Hermes's data directory (the hermes-init service).
# Runs as root in the Hermes image before the gateway starts. It never
# overwrites what is already there, so it is safe on every `docker compose up`.
set -eu

DATA=/opt/data
UIDGID=10000:10000
mkdir -p "$DATA"

if [ ! -f "$DATA/config.yaml" ]; then
  cp /seed/config.yaml "$DATA/config.yaml"
  chown "$UIDGID" "$DATA/config.yaml"
  echo "hermes-init: seeded config.yaml from deploy/hermes/config.yaml"
fi

# The API server key is generated here and lives only in data/hermes/.env,
# where the companion reads it (ADR-6). It never passes through deploy/.env.
if [ ! -f "$DATA/.env" ]; then
  umask 077
  key=$(head -c 32 /dev/urandom | od -An -tx1 | tr -d ' \n')
  {
    echo "API_SERVER_ENABLED=true"
    echo "API_SERVER_HOST=0.0.0.0"
    echo "API_SERVER_PORT=8642"
    echo "API_SERVER_KEY=$key"
  } > "$DATA/.env"
  chown "$UIDGID" "$DATA/.env"
  chmod 600 "$DATA/.env"
  echo "hermes-init: generated data/hermes/.env with a new API server key"
fi

# Profiles placed under data/hermes/profiles/<name>/ (for example the eval
# profile rendered by `evals/run.ts --write-profile`) get their own API server
# key, served at /p/<name>/ under gateway.multiplex_profiles.
for dir in "$DATA"/profiles/*/; do
  [ -f "$dir/config.yaml" ] || continue
  [ -f "$dir/.env" ] && continue
  umask 077
  key=$(head -c 32 /dev/urandom | od -An -tx1 | tr -d ' \n')
  echo "API_SERVER_KEY=$key" > "$dir/.env"
  chown "$UIDGID" "$dir/.env"
  chmod 600 "$dir/.env"
  echo "hermes-init: generated an API server key for profile $(basename "$dir")"
done

# Hermes's own stage2 hook chowns the rest of /opt/data to the hermes user.
chown "$UIDGID" "$DATA"
