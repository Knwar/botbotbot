# botbotbot

A Flutter phone app for your own Hermes agents: chat with your bots, follow
their tasks, answer their approval and clarify requests, and manage the
machine from your phone. The app talks to Hermes directly, through Hermes's
Web Access. Pushes go through a small relay to your own ntfy, so phones
without Google services get them too.

> Status: early development. Nothing here is ready to install yet.

Coming from the companion server? See
[docs/migration-from-companion.md](docs/migration-from-companion.md).

## Layout

| Folder              | What it holds |
| ------------------- | ------------- |
| `app/`              | The Flutter app. It keeps its own typed contract (`app/contract/app.v1.yaml`) and answers it on the phone by calling Hermes ([app/lib/hermes/README.md](app/lib/hermes/README.md)). |
| `hermes-plugin/`    | `botbotbot/`: a small Hermes plugin that pushes the two things Hermes doesn't (a failed reply, a new pairing request). `native-check/`: a script that checks what Hermes does natively. |
| `relay/`            | The push relay: takes Hermes's mobile connector pushes and passes them on to the phone's ntfy topic. Node 24, TypeScript. |
| `deploy/`           | The Docker Compose stack you run at home (Hermes, relay, ntfy, Tailscale), and how to use a Hermes you already run. |
| `tools/fake-model/` | A scripted OpenAI-compatible model the test stack and the live scripts point Hermes at. |
| `evals/`            | Evaluation tasks and results. |
| `docs/`             | Design notes and decisions. |

## Development

App (needs Flutter stable, see `app/.fvmrc`):

```sh
cd app
flutter pub get
dart format --set-exit-if-changed . && flutter analyze && flutter test
tool/gen_api.sh --check   # the generated client matches app/contract/app.v1.yaml
```

Push relay and evals (Node 24 and pnpm, via `corepack enable`):

```sh
cd relay   # or evals
pnpm install
pnpm lint && pnpm typecheck && pnpm test
```

Hermes plugin (Python 3 and pytest):

```sh
cd hermes-plugin/botbotbot
python -m pytest
```

Fake model (Node 24, no install):

```sh
cd tools/fake-model
node --test fake-model.test.ts
```

CI runs all of the above, plus a gitleaks secret scan and the Compose stack
checks, on every pull request.

## Secrets

Never commit secrets. Only `.env.example` files with placeholders belong in
the repository; `.env` files and `deploy/data/` are ignored. CI scans the
whole history with gitleaks.

## License

[MIT](LICENSE)
