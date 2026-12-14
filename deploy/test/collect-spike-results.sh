#!/bin/sh
# Copies a CI run's spike results into the repo, ready to commit (spec §9:
# "results and fixtures are committed").
#
#   deploy/test/collect-spike-results.sh <GitHub Actions run id>
#   git add companion/test/fixtures/hermes docs/phase0/spikes && git commit
#
# Downloads the run's artifacts spikes-<sha> (job stack) and
# spikes-prefix-<sha> (job spikes-prefix) with the gh CLI, then for each
# spike result found (<id>/results.json):
#   companion/test/fixtures/hermes/<hermes tag>/<id>/*.sse   SSE fixtures
#   docs/phase0/spikes/<id>-<hermes tag>.md and .json         findings
# where <hermes tag> is the image's tag (v1.0.3, v0.21.6, ...). Existing files
# for the same tag and spike are replaced.
set -eu

[ "$#" -eq 1 ] || { echo "usage: $0 <run id>"; exit 2; }
root=$(cd "$(dirname "$0")/../.." && pwd)
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT

gh run download "$1" --pattern 'spikes-*' --dir "$tmp"

found=0
for results in $(find "$tmp" -name results.json | sort); do
  dir=$(dirname "$results")
  id=$(basename "$dir")
  tag=$(node -e '
    const r = JSON.parse(require("fs").readFileSync(process.argv[1], "utf8"));
    const m = /:([^:@]+)(@|$)/.exec(String(r.image ?? ""));
    console.log(m ? m[1] : "unknown");' "$results")
  fixtures="$root/companion/test/fixtures/hermes/$tag/$id"
  rm -rf "$fixtures"
  mkdir -p "$fixtures" "$root/docs/phase0/spikes"
  [ -d "$dir/fixtures" ] && cp "$dir"/fixtures/*.sse "$fixtures/" 2>/dev/null || true
  cp "$dir/results.md" "$root/docs/phase0/spikes/$id-$tag.md"
  cp "$results" "$root/docs/phase0/spikes/$id-$tag.json"
  echo "$id on $tag: $(ls "$fixtures" | wc -l | tr -d ' ') fixture(s), docs/phase0/spikes/$id-$tag.md"
  found=$((found + 1))
done
[ "$found" -gt 0 ] || { echo "no spike results in run $1"; exit 1; }
