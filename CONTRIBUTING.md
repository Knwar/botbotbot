# Contributing

- Work on a branch and open a pull request against `main`. CI must be green.
- The companion's API is contract-first: change `companion/openapi/companion.v1.yaml`
  first. A breaking change fails CI unless `info.version`'s major is bumped.
- `app/packages/companion_api/` is generated from that contract; never edit it by hand.
- Never commit secrets. Use `.env.example` with placeholders; `.env` is ignored.
  CI runs gitleaks on every pull request. To scan locally: `gitleaks git .`
- By contributing you agree your work is released under the MIT license (see `LICENSE`).
