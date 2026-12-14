# Deploy

The Docker Compose stack you run at home: companion, Hermes, ntfy and a
Tailscale HTTPS front (Caddy as an optional profile). Filled in by the card
"Compose v0 stack": install, pairing, ntfy login, revoke, Caddy fallback.

`hermes/profiles/eval/config.yaml` is the template for the read-only Hermes
profile the eval harness uses (read-only web tools, eval model routes, private
URLs allowed in that profile only). Render it with
`cd evals && node run.ts --write-profile ../deploy/data/hermes/profiles/eval`
and mount the result as `<HERMES_HOME>/profiles/eval/config.yaml`; see
`evals/README.md` for the values and what is still unverified.

Secrets live only in `.env` (ignored by git); copy `.env.example` to start.
`deploy/data/` holds runtime data and is ignored by git.
