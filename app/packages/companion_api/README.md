# companion_api

Dart client for the app's own contract, **generated** from
[`app/contract/app.v1.yaml`](../../contract/app.v1.yaml) by `swagger_parser`
(dio + retrofit + freezed), then `build_runner`. The calls never leave the
phone: `lib/hermes/backend/` in the app answers them by calling Hermes
(see `app/lib/hermes/README.md`).

The package keeps its old name (`companion_api`, `CompanionApi`): renaming it
would touch every file that imports it, for no change in behaviour.

**Never edit `lib/` by hand.** Change the YAML, then from the repo root:

```sh
app/tool/gen_api.sh           # regenerate lib/
app/tool/gen_api.sh --check   # regenerate and fail if lib/ differs from the commit (CI)
```

Generator settings are in `swagger_parser.yaml`; versions are pinned exactly in
`pubspec.yaml`. `test/` is hand-written.

```dart
import 'package:companion_api/companion_api.dart';

final api = CompanionApi(dio).api;
final health = await api.getHealth();
```
