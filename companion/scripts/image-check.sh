#!/bin/sh
# Builds the companion image and checks its hardening (card C1, ADR-6):
#   - the image's user is 10000:10000 and the process runs as UID 10000;
#   - it boots and serves /healthz with a read-only root filesystem,
#     all capabilities dropped and no-new-privileges, like deploy/compose.yaml;
#   - the root filesystem and the app files are not writable, the data
#     volume is, and the database was migrated at boot.
#
#   companion/scripts/image-check.sh [image-tag]
#
# Needs Docker. Runs in CI (job companion-image); leaves nothing behind.
set -eu

here=$(cd "$(dirname "$0")/.." && pwd)
image=${1:-botbotbot/companion:check}
name=companion-image-check-$$
volume=$name-db

fail() { echo "FAIL $*" >&2; exit 1; }
cleanup() {
  status=$?
  if [ "$status" -ne 0 ]; then docker logs "$name" 2>&1 | tail -50 || true; fi
  docker rm -f "$name" >/dev/null 2>&1 || true
  docker volume rm "$volume" >/dev/null 2>&1 || true
  exit "$status"
}
trap cleanup EXIT INT TERM

docker build --pull -t "$image" "$here"

user=$(docker image inspect -f '{{.Config.User}}' "$image")
[ "$user" = "10000:10000" ] || fail "image user is '$user', want 10000:10000"
echo "ok   image user $user"

docker volume create "$volume" >/dev/null
docker run -d --name "$name" \
  --read-only --tmpfs /tmp \
  --cap-drop ALL --security-opt no-new-privileges:true \
  -v "$volume:/var/lib/companion" \
  "$image" >/dev/null

# Wait for the image's own HEALTHCHECK (30 s at most).
i=0
while :; do
  health=$(docker inspect -f '{{.State.Health.Status}}' "$name")
  [ "$health" = healthy ] && break
  [ "$(docker inspect -f '{{.State.Running}}' "$name")" = true ] || fail "container exited"
  i=$((i + 1)); [ "$i" -lt 30 ] || fail "not healthy after 30 s (status: $health)"
  sleep 1
done
echo "ok   healthy with a read-only root filesystem"

body=$(docker exec "$name" node -e "fetch('http://127.0.0.1:8080/healthz').then(r=>r.text()).then(t=>process.stdout.write(t))")
[ "$body" = '{"status":"ok"}' ] || fail "/healthz answered '$body'"
echo "ok   /healthz $body"

uid=$(docker exec "$name" id -u)
[ "$uid" = 10000 ] || fail "runs as uid $uid"
echo "ok   runs as uid $uid"

[ "$(docker inspect -f '{{.HostConfig.ReadonlyRootfs}}' "$name")" = true ] || fail "root filesystem is not read-only"
for path in /app/written /app/src/written /etc/written /written; do
  if docker exec "$name" sh -c "touch $path" 2>/dev/null; then fail "could write $path"; fi
done
echo "ok   root filesystem and app files not writable"
docker exec "$name" sh -c 'touch /var/lib/companion/.probe && rm /var/lib/companion/.probe && touch /tmp/.probe' \
  || fail "data volume or /tmp not writable"
echo "ok   data volume and /tmp writable"

for tool in npm npx corepack; do
  if docker exec "$name" sh -c "command -v $tool" >/dev/null 2>&1; then fail "$tool is in the image"; fi
done
echo "ok   no npm, npx or corepack"

version=$(docker exec "$name" node -e "const D=require('better-sqlite3');const d=new D('/var/lib/companion/companion.db',{readonly:true});process.stdout.write(String(d.pragma('user_version',{simple:true})))")
[ "$version" -ge 1 ] || fail "database schema version is '$version'"
echo "ok   database migrated to schema $version"

docker stop -t 10 "$name" >/dev/null
code=$(docker inspect -f '{{.State.ExitCode}}' "$name")
[ "$code" = 0 ] || fail "exit code $code on SIGTERM"
echo "ok   clean shutdown on SIGTERM"
