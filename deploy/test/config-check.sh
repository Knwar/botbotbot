#!/bin/sh
# Static checks of the home stack as the user runs it (deploy/compose.yaml +
# deploy/.env.example, every profile on), before anything boots:
#   - it renders (no missing required value in .env.example);
#   - no service publishes a host port except the optional Caddy fallback;
#   - every long-running service has a healthcheck and CPU/memory limits;
#   - the companion runs as 10000:10000 with a read-only root;
#   - the relay runs as 10000:10000 with a read-only root, in Hermes's network;
#   - the Tailscale front serves only :443 (companion), :8443 (ntfy) and :8444 (relay), no Funnel.
set -eu

cd "$(dirname "$0")/.."
cfg=$(COMPOSE_PROFILES=tailscale,caddy docker compose --env-file .env.example config --format json)

printf '%s' "$cfg" | node -e '
let s = ""; process.stdin.on("data", (d) => (s += d)).on("end", () => {
  const c = JSON.parse(s);
  const bad = [];
  const oneShot = new Set(["hermes-init", "ntfy-init"]);
  for (const [name, svc] of Object.entries(c.services)) {
    if (name !== "caddy" && (svc.ports ?? []).length > 0) bad.push(`${name} publishes a host port`);
    if (oneShot.has(name)) continue;
    if (!svc.healthcheck || svc.healthcheck.disable) bad.push(`${name} has no healthcheck`);
    const l = svc.deploy?.resources?.limits ?? {};
    if (!l.memory || !l.cpus) bad.push(`${name} has no cpu/memory limit`);
    if (!/@sha256:[0-9a-f]{64}$/.test(svc.image) && name !== "companion" && name !== "relay") bad.push(`${name}: image ${svc.image} is not pinned by digest`);
  }
  const co = c.services.companion;
  if (co.user !== "10000:10000" || co.read_only !== true) bad.push("companion must run as 10000:10000 with read_only");
  const re = c.services.relay;
  if (re?.user !== "10000:10000" || re.read_only !== true) bad.push("relay must run as 10000:10000 with read_only");
  if (re?.network_mode !== "service:hermes") bad.push("relay must share the hermes network (the connector takes http only to localhost)");
  const ntfyDeps = c.services.ntfy.depends_on ?? {};
  if (ntfyDeps["ntfy-init"]?.condition !== "service_completed_successfully") bad.push("ntfy must wait for ntfy-init");
  for (const n of ["hermes", "companion", "relay", "ntfy", "tailscale"]) if (!c.services[n]) bad.push(`service ${n} is missing`);
  if (bad.length > 0) { console.log("FAIL:\n  " + bad.join("\n  ")); process.exit(1); }
  console.log("services: " + Object.keys(c.services).join(", "));
});
'

# The Tailscale front: only :443 -> companion, :8443 -> ntfy and :8444 -> relay, no Funnel.
node -e '
const j = JSON.parse(require("fs").readFileSync("tailscale/serve.json", "utf8"));
const webs = Object.entries(j.Web);
const want = { 443: "http://companion:8080", 8443: "http://ntfy:80", 8444: "http://relay:8088" };
const got = Object.fromEntries(webs.map(([k, v]) => [k.split(":").pop(), v.Handlers["/"].Proxy]));
if (JSON.stringify(got) !== JSON.stringify(want) || Object.keys(j.Web).length !== 3) { console.log("FAIL: serve.json serves", JSON.stringify(got)); process.exit(1); }
if (Object.values(j.AllowFunnel ?? {}).some(Boolean)) { console.log("FAIL: serve.json turns Funnel on"); process.exit(1); }
console.log("serve.json: 443 -> companion, 8443 -> ntfy, 8444 -> relay, Funnel off");
'
echo "PASS"
