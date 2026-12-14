#!/usr/bin/env bash
# Fails if the foss APK's Gradle dependency tree contains a Google library
# (spec §1, CI "foss dependency check"): Firebase, Play services or ML Kit.
#
# Usage (from app/):
#   tool/check_foss_deps.sh            # runs Gradle on android/ (needs a prior
#                                      # `flutter build apk --flavor foss` or
#                                      # `flutter pub get` so plugins are wired)
#   tool/check_foss_deps.sh deps.txt   # checks a saved dependency tree instead
set -euo pipefail

FORBIDDEN='com\.google\.firebase|com\.google\.android\.gms|com\.google\.mlkit'
CONFIG=fossReleaseRuntimeClasspath

if [[ $# -ge 1 ]]; then
  tree=$(cat "$1")
else
  cd "$(dirname "$0")/../android"
  tree=$(./gradlew --quiet :app:dependencies --configuration "$CONFIG")
fi

# An empty or truncated tree would pass vacuously: require the Flutter
# embedding, which every app build depends on.
if ! grep -q 'io\.flutter:flutter_embedding' <<<"$tree"; then
  echo "check_foss_deps: no Flutter embedding in the $CONFIG tree; the tree looks incomplete" >&2
  exit 2
fi

if hits=$(grep -E "$FORBIDDEN" <<<"$tree"); then
  echo "check_foss_deps: the foss build pulls in Google libraries:" >&2
  echo "$hits" >&2
  exit 1
fi

echo "check_foss_deps: OK, no Firebase, Play services or ML Kit in $CONFIG"
