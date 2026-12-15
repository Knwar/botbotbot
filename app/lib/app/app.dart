import 'package:design_system/design_system.dart';
import 'package:flutter_localizations/flutter_localizations.dart'
    show GlobalWidgetsLocalizations;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../core/flavor/flavor.dart';
import '../data/providers.dart';
import '../l10n/gen/app_localizations.dart';
import 'router.dart';

class BotbotbotApp extends ConsumerWidget {
  const BotbotbotApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final flavor = ref.watch(flavorProvider);
    ref.watch(syncStartProvider);
    return MaterialApp.router(
      onGenerateTitle: (context) => AppLocalizations.of(context).appTitle,
      theme: DsTheme.light(),
      darkTheme: DsTheme.dark(),
      // The app is designed dark first; the light palette follows later.
      themeMode: ThemeMode.dark,
      debugShowCheckedModeBanner: flavor.showDebugBanner,
      routerConfig: ref.watch(routerProvider),
      // material_ui's own Material localizations, not the deprecated ones in
      // flutter_localizations (see README, "Material UI").
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ],
      supportedLocales: AppLocalizations.supportedLocales,
    );
  }
}
