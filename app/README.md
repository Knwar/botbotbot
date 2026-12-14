# botbotbot app

The Flutter phone app (spec §8). Flutter is pinned in `.fvmrc` and in
`pubspec.yaml` (`environment.flutter`, which CI reads): **3.50.1**.

## Layout

```
lib/
  main_dev.dart main_foss.dart main_store.dart   one entry point per flavor
  app/        bootstrap, MaterialApp, go_router routes
  core/       flavor, push provider seam (networking, SSE come with their cards)
  data/       Drift store, outbox, sync (card "Drift store, outbox and sync")
  features/   feature-first: <feature>/presentation, later data/ and domain/
              bots, pairing, settings today; chat, inbox, runs with their cards
  l10n/       app_en.arb (all strings) and gen/ (generated, committed)
packages/
  design_system/   tokens, DsTheme, DsStateView; ApprovalCard etc. later
  companion_api/   generated client (card "Generated companion_api client")
tool/check_foss_deps.sh   CI gate: no Google libraries in the foss build
```

State is Riverpod (`flutter_riverpod`, with `riverpod_generator` for
`@riverpod` providers); navigation is `go_router`.

## Flavors

| Flavor | Entry point | Android app ID | Push |
|---|---|---|---|
| dev | `lib/main_dev.dart` | `dev.botbotbot.app.dev` | UnifiedPush; debug banner, network logging |
| foss | `lib/main_foss.dart` | `dev.botbotbot.app` | UnifiedPush only, no Google libraries |
| store | `lib/main_store.dart` | `dev.botbotbot.app` | `StorePushProvider` stub ("not available yet"); no relay, no payment code |

```sh
flutter run   --flavor dev   -t lib/main_dev.dart
flutter build apk --flavor foss  -t lib/main_foss.dart --release
flutter build apk --flavor store -t lib/main_store.dart --release
tool/check_foss_deps.sh   # after a foss build; fails on com.google.firebase,
                          # com.google.android.gms or com.google.mlkit
```

Flavors are Android-only for now. iOS runs without `--flavor`
(`flutter run -t lib/main_dev.dart`); iOS schemes are added if an iOS build
ships.

## Strings

Every user-visible string is in `lib/l10n/app_en.arb` and read through
`AppLocalizations.of(context)`. `test/arb_only_strings_test.dart` fails if a
`Text`, `tooltip:`, `title:` (and similar) is given a string literal in `lib/`
or `design_system`. After changing the ARB file run `flutter gen-l10n` (also
run by `flutter pub get`); after changing an `@riverpod` provider run
`dart run build_runner build`. CI fails if the committed generated files differ.

## Material UI: decision

On Flutter 3.47+ `package:flutter/material.dart` is deprecated in favour of
the **`material_ui`** package, and `flutter analyze` fails on any import of it.

**We migrated to `material_ui` (pinned 1.13.0); we did not silence the
deprecation.** Why:

- go_router 18 and flutter_riverpod 3.5 already depend on `material_ui`, so
  the ecosystem we build on has moved; staying on `flutter/material.dart` would
  mean two copies of Material (with distinct `MaterialApp` and `Theme`
  classes) in one app.
- Ignoring `deprecated_member_use` would also hide every other deprecation.

How it is set up:

- App and `design_system` code imports `package:material_ui/material_ui.dart`
  (it re-exports `package:flutter/widgets.dart`).
- `analysis_options.yaml` makes `deprecated_member_use` an **error**, so a stray
  `material.dart` import fails analysis instead of slipping in as a hint.
- `MaterialApp` gets `material_ui`'s `GlobalMaterialLocalizations.delegate`,
  not the deprecated one in `flutter_localizations`, so `lib/app/app.dart`
  lists the delegates itself instead of using
  `AppLocalizations.localizationsDelegates`.
- The generated `lib/l10n/gen/` still imports `flutter_localizations`
  (gen-l10n's template does); it is excluded from analysis, like `*.g.dart`.
