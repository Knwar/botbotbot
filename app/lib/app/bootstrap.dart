import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/flavor/flavor.dart';
import '../data/db/open.dart';
import '../data/providers.dart';
import 'app.dart';

/// Starts the app for [flavor]. Called by each `main_<flavor>.dart`.
Future<void> bootstrap(Flavor flavor) async {
  WidgetsFlutterBinding.ensureInitialized();
  final db = await openEncryptedDatabase(await databaseFile());
  runApp(
    ProviderScope(
      overrides: [
        flavorProvider.overrideWithValue(flavor),
        appDatabaseProvider.overrideWithValue(db),
      ],
      child: const BotbotbotApp(),
    ),
  );
}
