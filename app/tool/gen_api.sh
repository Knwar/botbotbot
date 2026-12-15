#!/usr/bin/env bash
# Regenerates app/packages/companion_api from companion/openapi/companion.v1.yaml
# (spec §8, ADR-1): swagger_parser (retrofit + freezed), then build_runner.
# The package's lib/ is generated output only; never edit it by hand.
#
# Usage (from anywhere in the repo):
#   app/tool/gen_api.sh           # regenerate lib/ in place
#   app/tool/gen_api.sh --check   # regenerate, then fail (exit 1) if lib/
#                                 # differs from what is committed (CI gate)
set -euo pipefail

check=false
case "${1:-}" in
  --check) check=true ;;
  "") ;;
  *) echo "usage: $0 [--check]" >&2; exit 2 ;;
esac

pkg="$(cd "$(dirname "$0")/../packages/companion_api" && pwd)"
cd "$pkg"

# Start from an empty lib/ so files for removed schemas or paths disappear
# (and show up as deletions in --check).
#
# lib/ is first copied aside: if generation fails, or --check finds drift, the
# working tree gets the previous lib/ back (never an empty or half-written one).
backup="$pkg/.gen_api_backup"
rm -rf "$backup"
mkdir "$backup"
cp -R lib "$backup/lib"
restore=true
cleanup() {
  if $restore; then
    rm -rf lib
    cp -R "$backup/lib" lib
    echo "gen_api.sh: kept the previous lib/ (generation or check failed)." >&2
  fi
  rm -rf "$backup"
}
trap cleanup EXIT

rm -rf lib
dart pub get >/dev/null
dart run swagger_parser
dart run build_runner build --delete-conflicting-outputs
dart format lib >/dev/null
restore=false

if $check; then
  # Tracked changes, deletions and new untracked files all count as drift.
  if ! git diff --quiet -- lib || [[ -n "$(git ls-files --others --exclude-standard -- lib)" ]]; then
    echo >&2
    echo "companion_api is out of date with companion/openapi/companion.v1.yaml." >&2
    echo "Run app/tool/gen_api.sh and commit the result (never edit lib/ by hand)." >&2
    git status --short -- lib >&2
    git --no-pager diff --stat -- lib >&2
    restore=true # put back what was there, not the drifted regeneration
    exit 1
  fi
  echo "companion_api is up to date with companion.v1.yaml."
fi
