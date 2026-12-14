# Deploy

The Docker Compose stack you run at home: companion, Hermes, ntfy and a
Tailscale HTTPS front (Caddy as an optional profile). Filled in by the card
"Compose v0 stack": install, pairing, ntfy login, revoke, Caddy fallback.

Secrets live only in `.env` (ignored by git); copy `.env.example` to start.
`deploy/data/` holds runtime data and is ignored by git.
