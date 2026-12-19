#!/bin/sh
# Static checks of the stacks as the user runs them, before anything boots:
#   compose.yaml (+ .env.example, every profile on):
#   - it renders (no missing required value in .env.example);
#   - no service publishes a host port except the optional Caddy fallback;
#   - every long-running service has a healthcheck and CPU/memory limits;
#   - Hermes is built from the pinned image, the connector from a pinned commit;
#   - the relay runs as 10000:10000 with a read-only root, and Hermes runs
#     in the relay's network (aliased hermes on backend);
#   - the Tailscale front serves only :443 (Web Access), :8443 (ntfy) and
#     :8444 (relay), no Funnel; with compose.webhooks.yaml also :10000 (the
#     webhook listener), the only port with Funnel;
#   compose.existing.yaml: renders, publishes only the relay, on loopback.
set -eu

cd "$(dirname "$0")/.."
cfg=$(COMPOSE_PROFILES=tailscale,caddy docker compose --env-file .env.example config --format json)

printf '%s' "$cfg" | node -e '
let s = ""; process.stdin.on("data", (d) => (s += d)).on("end", () => {
  const c = JSON.parse(s);
  const bad = [];
  const oneShot = new Set(["hermes-init", "ntfy-init"]);
  const built = new Set(["hermes-init", "hermes", "relay"]);
  for (const [name, svc] of Object.entries(c.services)) {
    if (name !== "caddy" && (svc.ports ?? []).length > 0) bad.push(`${name} publishes a host port`);
    if (!built.has(name) && !/@sha256:[0-9a-f]{64}$/.test(svc.image)) bad.push(`${name}: image ${svc.image} is not pinned by digest`);
    if (oneShot.has(name)) continue;
    if (!svc.healthcheck || svc.healthcheck.disable) bad.push(`${name} has no healthcheck`);
    const l = svc.deploy?.resources?.limits ?? {};
    if (!l.memory || !l.cpus) bad.push(`${name} has no cpu/memory limit`);
  }
  const h = c.services.hermes;
  if (!/^nousresearch\/hermes-agent:v[\d.]+@sha256:[0-9a-f]{64}$/.test(h?.build?.args?.HERMES_IMAGE ?? "")) bad.push("hermes must build FROM a pinned Hermes image");
  if (!/\.git#[0-9a-f]{40}:hermes-mobile-app-connector$/.test(h?.build?.additional_contexts?.connector ?? "")) bad.push("the connector must come from a pinned commit");
  if (!String(h?.build?.additional_contexts?.botbotbot ?? "").endsWith("hermes-plugin/botbotbot")) bad.push("the botbotbot plugin must come from hermes-plugin/botbotbot");
  const re = c.services.relay;
  if (re?.user !== "10000:10000" || re.read_only !== true) bad.push("relay must run as 10000:10000 with read_only");
  if (h?.network_mode !== "service:relay") bad.push("hermes must run in the relay network (the connector takes http only to localhost)");
  if (!(re?.networks?.backend?.aliases ?? []).includes("hermes")) bad.push("the relay network must carry the name hermes on backend");
  const ntfyDeps = c.services.ntfy.depends_on ?? {};
  if (ntfyDeps["ntfy-init"]?.condition !== "service_completed_successfully") bad.push("ntfy must wait for ntfy-init");
  for (const n of ["hermes", "hermes-init", "relay", "ntfy", "tailscale", "caddy"]) if (!c.services[n]) bad.push(`service ${n} is missing`);
  if (c.services.companion) bad.push("the companion service is still there");
  if (bad.length > 0) { console.log("FAIL:\n  " + bad.join("\n  ")); process.exit(1); }
  console.log("compose.yaml services: " + Object.keys(c.services).join(", "));
});
'

# The Tailscale fronts.
node -e '
const fs = require("fs");
const read = (f) => JSON.parse(fs.readFileSync(f, "utf8"));
const served = (j) => Object.fromEntries(Object.entries(j.Web).map(([k, v]) => [k.split(":").pop(), v.Handlers["/"].Proxy]));
const funnel = (j) => Object.entries(j.AllowFunnel ?? {}).filter(([, on]) => on).map(([k]) => k.split(":").pop());
const same = (a, b) => JSON.stringify(a) === JSON.stringify(b);
const base = { 443: "http://hermes:9120", 8443: "http://ntfy:80", 8444: "http://relay:8088" };
const checks = [
  ["tailscale/serve.json", base, []],
  ["tailscale/serve.webhooks.json", { ...base, 10000: "http://hermes:8644" }, ["10000"]],
  ["tailscale/serve.existing.json", { ...base, 443: "@HERMES_WEB_URL@" }, []],
];
for (const [file, want, wantFunnel] of checks) {
  const j = read(file);
  if (!same(served(j), want)) { console.log(`FAIL: ${file} serves`, JSON.stringify(served(j))); process.exit(1); }
  if (!same(funnel(j), wantFunnel)) { console.log(`FAIL: ${file} has Funnel on`, funnel(j)); process.exit(1); }
  console.log(`${file}: ${Object.entries(want).map(([p, t]) => `${p} -> ${t}`).join(", ")}; Funnel ${wantFunnel.length ? "on " + wantFunnel : "off"}`);
}
'

# The webhooks overlay renders and swaps in the webhook front.
COMPOSE_PROFILES=tailscale,caddy docker compose --env-file .env.example -f compose.yaml -f compose.webhooks.yaml config --format json | node -e '
let s = ""; process.stdin.on("data", (d) => (s += d)).on("end", () => {
  const c = JSON.parse(s);
  const ts = (c.services.tailscale.volumes ?? []).map((v) => v.source).join(" ");
  const cd = (c.services.caddy.volumes ?? []).map((v) => v.source).join(" ");
  if (!ts.includes("serve.webhooks.json") || !cd.includes("Caddyfile.webhooks")) { console.log("FAIL: compose.webhooks.yaml does not swap the fronts"); process.exit(1); }
  console.log("compose.webhooks.yaml: Tailscale and Caddy fronts with the webhook listener");
});
'

# The existing-Hermes stack: no Hermes, only the relay publishes, on loopback.
COMPOSE_PROFILES=tailscale docker compose -f compose.existing.yaml --env-file .env.existing.example config --format json | node -e '
let s = ""; process.stdin.on("data", (d) => (s += d)).on("end", () => {
  const c = JSON.parse(s);
  const bad = [];
  for (const [name, svc] of Object.entries(c.services)) {
    const ports = svc.ports ?? [];
    if (name === "relay") {
      if (ports.length !== 1 || ports[0].host_ip !== "127.0.0.1") bad.push("relay must publish one port, on 127.0.0.1");
    } else if (ports.length > 0) bad.push(`${name} publishes a host port`);
  }
  if (c.services.hermes || c.services.companion) bad.push("compose.existing.yaml must not run Hermes or the companion");
  if (bad.length > 0) { console.log("FAIL:\n  " + bad.join("\n  ")); process.exit(1); }
  console.log("compose.existing.yaml services: " + Object.keys(c.services).join(", ") + "; relay on 127.0.0.1 only");
});
'
