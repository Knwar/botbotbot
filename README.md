# botbotbot

A self-hosted companion service and a Flutter phone app for talking to your
Hermes agents: chat with your bots, follow their runs, and answer their
approval and clarify requests from your phone.

> Status: early development (phase 0). Nothing here is ready to install yet.

## Layout

| Folder        | What it holds                                                        |
| ------------- | -------------------------------------------------------------------- |
| `companion/`  | The companion service: Node 24, TypeScript, Fastify. Its HTTP API is defined first in `companion/openapi/companion.v1.yaml`. |
| `app/`        | The Flutter app.                                                     |
| `deploy/`     | The Docker Compose stack you run at home (companion, Hermes, ntfy, Tailscale), or the companion alone for a Hermes you already run ([Use your existing Hermes](deploy/README.md#use-your-existing-hermes)). |
| `evals/`      | Evaluation tasks and results.                                        |
| `docs/`       | Phase notes and decisions.                                           |

## Development

Companion (needs Node 24 and pnpm, via `corepack enable`):

```sh
cd companion
pnpm install
pnpm lint && pnpm typecheck && pnpm test
pnpm openapi:breaking   # compare the API contract against main (needs oasdiff on PATH)
```

Evals (same toolchain; see `evals/README.md` for running them against Hermes):

```sh
cd evals
pnpm install
pnpm lint && pnpm typecheck && pnpm test
```

App (needs Flutter stable, see `app/.fvmrc`):

```sh
cd app
flutter pub get
dart format --set-exit-if-changed . && flutter analyze && flutter test
```

CI runs all of the above, plus a gitleaks secret scan, on every pull request.

## Secrets

Never commit secrets. Only `.env.example` files with placeholders belong in
the repository; `.env` files and `deploy/data/` are ignored. CI scans every
pull request with gitleaks.

## License

[MIT](LICENSE)
