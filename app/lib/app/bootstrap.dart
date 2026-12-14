import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/flavor/flavor.dart';
import 'app.dart';

/// Starts the app for [flavor]. Called by each `main_<flavor>.dart`.
void bootstrap(Flavor flavor) {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(
    ProviderScope(
      overrides: [flavorProvider.overrideWithValue(flavor)],
      child: const BotbotbotApp(),
    ),
  );
}
