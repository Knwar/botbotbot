#!/bin/sh
# Sets up Hermes's data folder before the gateway starts (the hermes-init
# service). Runs as root in the stack's Hermes image (deploy/hermes/Dockerfile),
# with no network. Safe on every `docker compose up`: it never overwrites what
# you changed, except the plugin copies it manages (below).
set -eu

DATA=/opt/data
UIDGID=10000:10000
PY=/opt/hermes/.venv/bin/python
SHIPPED=/opt/botbotbot/plugins
mkdir -p "$DATA"

# --- config.yaml -----------------------------------------------------------
if [ ! -f "$DATA/config.yaml" ]; then
  cp /seed/config.yaml "$DATA/config.yaml"
  echo "hermes-init: seeded config.yaml from deploy/hermes/config.yaml"
fi
# Writes the model from deploy/.env into a new config; on an older or
# hand-made one, adds Web Access, multi-bot mode and the two plugins if they
# are missing. Nothing else is touched (ensure_config.py).
"$PY" /seed/ensure_config.py "$DATA/config.yaml"
chown "$UIDGID" "$DATA/config.yaml"

# --- .env: the API server key ----------------------------------------------
# The app does not use the API server (it talks to Web Access). It stays on,
# on the internal network only, for the eval harness (evals/README.md).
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

# The model key from deploy/.env, in the main bot's .env: a bot made as a
# copy of the main bot gets it with the rest of its .env (each bot reads its
# keys from its own .env). Written once; change it later in the app.
add_model_key() { # add_model_key <.env>
  case "${MODEL_API_KEY:-}" in "" | none) return ;; esac
  grep -q '^MODEL_API_KEY=' "$1" 2>/dev/null && return
  printf 'MODEL_API_KEY=%s\n' "$MODEL_API_KEY" >> "$1"
  echo "hermes-init: MODEL_API_KEY from deploy/.env added to $1"
}
add_model_key "$DATA/.env"

# Profiles placed under data/hermes/profiles/<name>/ by hand (for example the
# eval profile) get their own API server key.
for dir in "$DATA"/profiles/*/; do
  [ -f "$dir/config.yaml" ] || continue
  [ -f "$dir/.env" ] && continue
  umask 077
  key=$(head -c 32 /dev/urandom | od -An -tx1 | tr -d ' \n')
  echo "API_SERVER_KEY=$key" > "$dir/.env"
  add_model_key "$dir/.env" >/dev/null
  chown "$UIDGID" "$dir/.env"
  chmod 600 "$dir/.env"
  echo "hermes-init: generated an API server key for profile $(basename "$dir")"
done

# --- plugins ---------------------------------------------------------------
# The connector and the botbotbot plugin, from the image. A copy this stack
# made (it holds a BOTBOTBOT_MANAGED file) is replaced, so an upgraded stack
# brings its tested plugin versions. A plugin you installed yourself (no such
# file) is left alone. The main bot gets them when missing; the other bots only
# get managed copies refreshed (the app copies them in when it makes a bot).
install_plugin() { # install_plugin <bot home> <name> <only-if-managed>
  src="$SHIPPED/$2"; dst="$1/plugins/$2"
  if [ -d "$dst" ] && [ ! -f "$dst/BOTBOTBOT_MANAGED" ]; then
    echo "hermes-init: $dst was installed by hand; left as it is"
    return
  fi
  [ -d "$dst" ] || [ "$3" = no ] || return 0
  if [ -f "$dst/BOTBOTBOT_MANAGED" ] && diff -r -q "$src" "$dst" -x __pycache__ >/dev/null 2>&1; then
    return
  fi
  mkdir -p "$1/plugins"
  rm -rf "$dst.new"
  cp -R "$src" "$dst.new"
  rm -rf "$dst"
  mv "$dst.new" "$dst"
  chown -R "$UIDGID" "$1/plugins"
  echo "hermes-init: installed $2 ($(sed -n 's/^version: *//p' "$src/plugin.yaml" | tr -d '"')) in $dst"
}
for name in hermes-mobile-app-connector botbotbot; do
  install_plugin "$DATA" "$name" no
  for dir in "$DATA"/profiles/*/; do
    [ -d "$dir" ] && install_plugin "${dir%/}" "$name" yes
  done
done

# --- ownership and permissions ---------------------------------------------
# Hermes's own stage2 hook chowns the rest of /opt/data to the hermes user.
# Hermes refuses a home that another user may write to: its private control
# socket then answers nothing, and a room's second bot ends every turn with
# `runtime_draining`. Keep every bot's home writable by the hermes user only.
chown "$UIDGID" "$DATA"
chmod go-w "$DATA"
if [ -d "$DATA/profiles" ]; then
  chmod go-w "$DATA/profiles"
  for dir in "$DATA"/profiles/*/; do
    [ -d "$dir" ] && chmod go-w "$dir"
  done
fi
exit 0
