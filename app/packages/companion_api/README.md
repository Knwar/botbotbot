# companion_api

Dart client for the botbotbot companion (spec §8, ADR-1), **generated** from
[`companion/openapi/companion.v1.yaml`](../../../companion/openapi/companion.v1.yaml)
by `swagger_parser` (dio + retrofit + freezed), then `build_runner`.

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

SSE endpoints are not generated: `core/sse` in the app is a hand-written
transport that decodes into the generated event models.
