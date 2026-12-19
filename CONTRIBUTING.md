# Contributing

- Work on a branch and open a pull request against `main`. CI must be green.
- The app's contract is `app/contract/app.v1.yaml`. It is internal to the app:
  the app answers it on the phone by calling Hermes. Change it first, then
  regenerate the client (`app/tool/gen_api.sh`) and the route table
  (`cd app && dart run tool/gen_hermes_routes.dart`), and give every new call a
  handler (`app/lib/hermes/README.md`, "Adding a handler"). Keep it to what the
  app calls.
- `app/packages/companion_api/` is generated from that contract; never edit it by hand.
- Strings the app shows live in `app/lib/l10n/app_en.arb`, each with a description.
- Never commit secrets. Use `.env.example` with placeholders; `.env` is ignored.
  CI runs gitleaks on every pull request. To scan locally: `gitleaks git .`
- By contributing you agree your work is released under the MIT license (see `LICENSE`).
