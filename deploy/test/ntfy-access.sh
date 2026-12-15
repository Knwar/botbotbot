#!/bin/sh
# Who may do what on ntfy (spec §7): only the companion writes, phones only
# read, nobody without an account does anything. Runs against the test stack
# (deploy/test/smoke.sh --keep) and uses the real ntfy-add-phone.sh and
# ntfy-remove-phone.sh.
set -eu

cd "$(dirname "$0")/.."
export COMPOSE="docker compose --env-file test/test.env -f compose.yaml -f compose.test.yaml"
fail() { echo "FAIL: $*"; exit 1; }

COMPANION_PW=$(grep '^NTFY_COMPANION_PASSWORD=' test/test.env | cut -d= -f2-)
TOPIC="up$(date +%s)"

# http <user:password|-> <GET|POST> <path>  ->  prints "<status> <body>"
# Called from the companion container: the same path the real companion uses.
http() {
  $COMPOSE exec -T -e CRED="$1" -e METHOD="$2" -e URL="http://ntfy:80/$3" companion node -e '
    const h = process.env.CRED === "-" ? {} : { authorization: "Basic " + Buffer.from(process.env.CRED).toString("base64") };
    const post = process.env.METHOD === "POST";
    fetch(process.env.URL, { method: process.env.METHOD, headers: h, body: post ? "hello from the test" : undefined })
      .then(async (r) => console.log(r.status, (await r.text()).replace(/\s+/g, " ")), (e) => { console.log("error", e.message); });
  ' | tr -d '\r'
}
expect() { # expect <200|denied (401 or 403)> <what> <user> <method> <path>
  want=$1; what=$2; shift 2
  got=$(http "$@")
  case "$want:$got" in
    200:200\ * | denied:401\ * | denied:403\ *) echo "ok   $what (${got%% *})" ;;
    *) fail "$what: expected $want, got: $got" ;;
  esac
}

echo "== the companion user (made by ntfy-init from NTFY_COMPANION_PASSWORD)"
expect 200 "companion publishes to $TOPIC" "companion:$COMPANION_PW" POST "$TOPIC"
expect denied "companion cannot read $TOPIC" "companion:$COMPANION_PW" GET "$TOPIC/json?poll=1"
expect denied "companion cannot publish outside up*" "companion:$COMPANION_PW" POST "somethingelse"
expect denied "wrong companion password is refused" "companion:wrong" POST "$TOPIC"
expect denied "no account: cannot publish" - POST "$TOPIC"
expect denied "no account: cannot read" - GET "$TOPIC/json?poll=1"

echo "== a phone, made by ntfy-add-phone.sh"
out=$(./ntfy-add-phone.sh testphone)
echo "$out"
phone_pw=$(printf '%s\n' "$out" | sed -n 's/^ *Password: *//p' | tr -d '\r')
[ "${#phone_pw}" -eq 24 ] || fail "ntfy-add-phone.sh did not print a 24-character password"
printf '%s\n' "$out" | grep -q 'User name: phone-testphone' || fail "ntfy-add-phone.sh did not print the user name"
printf '%s\n' "$out" | grep -q 'Server:    https://' || fail "ntfy-add-phone.sh did not print an https server address"

phone="phone-testphone:$phone_pw"
got=$(http "$phone" GET "$TOPIC/json?poll=1")
case "$got" in 200*"hello from the test"*) echo "ok   phone reads what the companion sent (200)" ;; *) fail "phone could not read the companion's message: $got" ;; esac
expect denied "phone cannot publish to its own topic" "$phone" POST "$TOPIC"
expect denied "phone cannot publish elsewhere" "$phone" POST "somethingelse"
expect denied "phone cannot read outside up*" "$phone" GET "somethingelse/json?poll=1"

echo "== removing the phone, with ntfy-remove-phone.sh"
./ntfy-remove-phone.sh testphone
expect denied "the removed phone is refused" "$phone" GET "$TOPIC/json?poll=1"
expect 200 "the companion is unaffected" "companion:$COMPANION_PW" POST "$TOPIC"

echo "PASS"
