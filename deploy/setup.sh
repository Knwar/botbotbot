#!/bin/sh
# Sets up botbotbot on this computer and prints the QR code the app scans.
#
#   ./setup.sh                 the bundled stack (Hermes included): makes .env,
#                              builds, sets the Web Access sign-in, starts
#                              everything and prints the QR code
#   ./setup.sh password        sets a new Web Access username and password
#                              (this signs every phone out)
#   ./setup.sh qr              prints the QR code again
#   ./setup.sh --existing      a Hermes you already run: makes .env.existing,
#                              starts the relay, ntfy and the front, prints the QR code
#   ./setup.sh --existing qr   prints that QR code again
#
# Options for scripts: --password-stdin (read the password from the first line
# of standard input), WEB_USER=<name> (default admin). Run it from anywhere;
# it works in the deploy folder. Tests set COMPOSE and ENV_FILE.
set -eu

cd "$(dirname "$0")"
mode=bundled
action=all
from_stdin=false
for arg in "$@"; do
  case "$arg" in
    --existing) mode=existing ;;
    --password-stdin) from_stdin=true ;;
    password | qr) action=$arg ;;
    -h | --help) sed -n '2,17p' "$0" | sed 's/^# \{0,1\}//'; exit 0 ;;
    *) echo "Unknown option: $arg (see ./setup.sh --help)" >&2; exit 2 ;;
  esac
done

again=./setup.sh
if [ "$mode" = existing ]; then
  again="./setup.sh --existing"
  ENV_FILE=${ENV_FILE:-.env.existing}
  example=.env.existing.example
  COMPOSE=${COMPOSE:-docker compose -f compose.existing.yaml --env-file $ENV_FILE}
  [ "$action" = password ] && { echo "With your own Hermes, set its sign-in there: hermes webapp password" >&2; exit 2; }
else
  ENV_FILE=${ENV_FILE:-.env}
  example=.env.example
  COMPOSE=${COMPOSE:-docker compose --env-file $ENV_FILE}
fi

say() { printf '%s\n' "$*"; }
die() { printf 'setup: %s\n' "$*" >&2; exit 1; }
# The last value of NAME in the env file (no quotes, no expansion).
val() { sed -n "s/^$1=//p" "$ENV_FILE" 2>/dev/null | tail -n 1 | sed "s/^[\"']//; s/[\"']\$//"; }
random() { LC_ALL=C tr -dc 'A-Za-z0-9' </dev/urandom | head -c "$1"; }
# Sets NAME=VALUE in the env file (replaces an empty or existing line, else appends).
set_val() {
  if grep -q "^$1=" "$ENV_FILE"; then
    tmp="$ENV_FILE.tmp.$$"
    sed "s|^$1=.*|$1=$2|" "$ENV_FILE" > "$tmp" && cat "$tmp" > "$ENV_FILE" && rm -f "$tmp"
  else
    printf '%s=%s\n' "$1" "$2" >> "$ENV_FILE"
  fi
}

# --- the env file ------------------------------------------------------------
ensure_env() {
  if [ ! -f "$ENV_FILE" ]; then
    umask 077
    cp "$example" "$ENV_FILE"
    set_val NTFY_RELAY_PASSWORD "$(random 32)"
    say "Made $ENV_FILE with a new password for the relay's ntfy user."
    if [ "$mode" = existing ]; then
      say "Now fill in HERMES_WEB_URL, HERMES_RELAY_URL and the TS_* lines in $ENV_FILE,"
    else
      say "Now fill in MODEL_BASE_URL, MODEL_NAME and the TS_* lines in $ENV_FILE,"
    fi
    say "then run this again: $again"
    exit 0
  fi
  if [ -z "$(val NTFY_RELAY_PASSWORD)" ]; then
    set_val NTFY_RELAY_PASSWORD "$(random 32)"
    say "Set a new password for the relay's ntfy user in $ENV_FILE."
  fi
  case "$(val COMPOSE_PROFILES)" in
    *tailscale*) [ -n "$(val TS_AUTHKEY)" ] || die "TS_AUTHKEY is empty in $ENV_FILE (the Tailscale front needs it; see the comments there)" ;;
  esac
}

# --- Web Access sign-in (bundled only) -----------------------------------------
# One-off commands run in the hermes-init service: Hermes's image and home,
# no network, so they work before the stack is up.
hermes_py() { $COMPOSE run --rm --no-deps -T --entrypoint /opt/hermes/.venv/bin/python hermes-init "$@" </dev/null; }

signin_is_set() {
  hermes_py -c '
import sys
from ruamel.yaml import YAML
cfg = YAML(typ="safe").load(open("/opt/data/config.yaml")) or {}
b = ((cfg.get("dashboard") or {}).get("basic_auth") or {})
sys.exit(0 if b.get("username") and (b.get("password_hash") or b.get("password")) else 1)'
}

set_password() {
  user=${WEB_USER:-admin}
  shown=false
  if $from_stdin; then
    pw=$stdin_pw
  elif [ -t 0 ]; then
    printf 'Web Access username [%s]: ' "$user"
    read -r answer; [ -n "$answer" ] && user=$answer
    printf 'Password (empty: make one for me): '
    stty -echo; IFS= read -r pw; stty echo; echo
    if [ -n "$pw" ]; then
      printf 'Again: '; stty -echo; IFS= read -r again; stty echo; echo
      [ "$pw" = "$again" ] || die "the two passwords differ; nothing was changed"
    fi
  else
    pw=
  fi
  if [ -z "$pw" ]; then pw=$(random 20); shown=true; fi
  [ "${#pw}" -ge 8 ] || die "the password must have 8 characters or more"
  log=$(mktemp)
  if ! printf '%s\n' "$pw" | $COMPOSE run --rm --no-deps -T --user 10000:10000 \
    --entrypoint /opt/hermes/bin/hermes hermes-init webapp password --username "$user" --password-stdin >"$log" 2>&1; then
    cat "$log" >&2; rm -f "$log"
    die "Hermes did not take the new sign-in"
  fi
  rm -f "$log"
  say "Web Access sign-in set: user name $user."
  if $shown; then
    say "Password: $pw"
    say "(shown only now; type it into the app when it asks)"
  fi
  if [ -n "$($COMPOSE ps -q hermes 2>/dev/null)" ]; then
    $COMPOSE restart hermes </dev/null >/dev/null
    $COMPOSE up -d --wait </dev/null >/dev/null
    say "Hermes restarted: every phone signs in again."
  fi
}

# --- the QR code -------------------------------------------------------------
urlencode() { # bytes outside A-Za-z0-9._~- as %XX
  printf '%s' "$1" | od -An -tx1 -v | tr -s ' \n' '  ' | {
    out=
    for h in $(cat); do
      case "$h" in
        3[0-9] | 4[1-9a-f] | 5[0-9a] | 6[1-9a-f] | 7[0-9a] | 2d | 2e | 5f | 7e) out="$out$(printf "\\$(printf '%03o' "0x$h")")" ;;
        *) out="$out%$(printf '%s' "$h" | tr a-f A-F)" ;;
      esac
    done
    printf '%s' "$out"
  }
}

machine_link() { # sets web and link
  host="$(val TS_HOSTNAME).$(val TS_TAILNET)"
  web="https://$host"; relay="https://$host:8444"; ntfy="https://$host:8443"
  hermes_relay=http://127.0.0.1:8088
  case "$(val COMPOSE_PROFILES)" in
    *caddy*)
      [ -n "$(val CADDY_DOMAIN)" ] && web="https://$(val CADDY_DOMAIN)"
      [ -n "$(val RELAY_DOMAIN)" ] && relay="https://$(val RELAY_DOMAIN)"
      [ -n "$(val NTFY_DOMAIN)" ] && ntfy="https://$(val NTFY_DOMAIN)" ;;
  esac
  [ -n "$(val PUBLIC_URL)" ] && web=$(val PUBLIC_URL)
  if [ "$mode" = existing ]; then
    [ -n "$(val HERMES_RELAY_URL)" ] && hermes_relay=$(val HERMES_RELAY_URL)
  fi
  link="botbotbot://hermes?u=$(urlencode "$web")&relay=$(urlencode "$relay")&ntfy=$(urlencode "$ntfy")&hermes_relay=$(urlencode "$hermes_relay")"
  token=$(val RELAY_REGISTER_TOKEN)
  [ -n "$token" ] && link="$link&relay_token=$(urlencode "$token")"
  return 0
}

print_qr() {
  machine_link
  say
  say "In the app: Add a Hermes machine > Scan the QR code (or paste this link):"
  say
  say "  $link"
  say
  qr='import sys, qrcode
q = qrcode.QRCode(border=2)
q.add_data(sys.argv[1])
q.print_ascii(invert=True)'
  if command -v qrencode >/dev/null 2>&1; then
    qrencode -t ansiutf8 "$link"
  elif [ "$mode" = bundled ] && hermes_py -c "$qr" "$link" 2>/dev/null; then
    :
  elif command -v python3 >/dev/null 2>&1 && python3 -c "$qr" "$link" 2>/dev/null; then
    :
  else
    say "(No QR printer here: install qrencode, or paste the link into the app.)"
  fi
  say
  say "Web Access (the machine's address in the app): $web"
}

# --- run -----------------------------------------------------------------------
if [ "$action" = qr ]; then
  [ -f "$ENV_FILE" ] || die "$ENV_FILE is missing: run $again first"
  print_qr
  exit 0
fi

# Read before any docker command: those read standard input too.
stdin_pw=
if $from_stdin; then IFS= read -r stdin_pw || true; fi

ensure_env
if [ "$mode" = existing ]; then
  $COMPOSE up -d --build --wait </dev/null
  say "Relay, ntfy and the front are running."
  say "Your Hermes still needs Web Access, the connector and the botbotbot plugin on every bot:"
  say "see docs/design/existing-hermes.md."
  print_qr
  exit 0
fi

$COMPOSE build </dev/null
$COMPOSE run --rm -T hermes-init </dev/null
if [ "$action" = password ] || ! signin_is_set; then
  set_password
fi
[ "$action" = password ] && exit 0
$COMPOSE up -d --wait </dev/null
say "botbotbot is running."
print_qr
