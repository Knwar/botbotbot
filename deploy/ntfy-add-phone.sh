#!/bin/sh
# Gives one phone its own ntfy login (spec §7).
#
#   ./ntfy-add-phone.sh <phone-name>        e.g. ./ntfy-add-phone.sh pixel
#
# The phone's user is called phone-<name> and may only READ the up* topics
# (where the companion's pushes for that phone arrive). It cannot send
# anything, and it sees nothing else: ntfy runs deny-all. Only the companion
# can write. Run it from the deploy folder, with the stack running.
#
# Prints the server address, the user name and a new random password. Type
# them once into the ntfy app (Settings > Manage users). The password is not
# stored anywhere else: if you lose it, remove the phone and add it again.
set -eu

cd "$(dirname "$0")"
# The tests set COMPOSE to point at the test stack.
COMPOSE=${COMPOSE:-docker compose}

name=${1:-}
case "$name" in
  '' | -h | --help)
    echo "usage: $0 <phone-name>   (letters, digits, - and _, up to 30, e.g. pixel)" >&2
    [ -n "$name" ] && exit 0
    exit 2 ;;
  *[!A-Za-z0-9_-]*) echo "The phone name may only contain letters, digits, - and _." >&2; exit 2 ;;
esac
if [ "${#name}" -gt 30 ]; then echo "The phone name is too long (30 characters at most)." >&2; exit 2; fi
user="phone-$name"

# 24 random letters and digits.
password=$(LC_ALL=C tr -dc 'A-Za-z0-9' </dev/urandom | head -c 24)
[ "${#password}" -eq 24 ] || { echo "Could not make a password." >&2; exit 1; }

if ! $COMPOSE exec -T -e NTFY_PASSWORD="$password" ntfy ntfy user add --role=user "$user" >/dev/null; then
  echo "Could not add $user. If it already exists, remove it first: ./ntfy-remove-phone.sh $name" >&2
  exit 1
fi
# Read only: the phone listens, the companion speaks.
$COMPOSE exec -T ntfy ntfy access "$user" 'up*' read-only >/dev/null

url=$($COMPOSE exec -T ntfy printenv NTFY_BASE_URL | tr -d '\r')

echo "Phone added. Type these into the ntfy app (Settings > Manage users > Add):"
echo
echo "  Server:    $url"
echo "  User name: $user"
echo "  Password:  $password"
echo
echo "This password is shown only now. To take the phone off again:"
echo "  ./ntfy-remove-phone.sh $name"
