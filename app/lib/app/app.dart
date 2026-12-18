import 'package:design_system/design_system.dart';
import 'package:flutter_localizations/flutter_localizations.dart'
    show GlobalWidgetsLocalizations;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../core/flavor/flavor.dart';
import '../data/providers.dart';
import '../features/bots/application/appearance_providers.dart';
import '../features/bots/application/notification_pictures.dart';
import '../features/messaging/application/messaging_providers.dart';
import '../features/settings/application/appearance.dart';
import '../features/settings/presentation/app_lock_gate.dart';
import '../l10n/gen/app_localizations.dart';
import 'router.dart';

class BotbotbotApp extends ConsumerWidget {
  const BotbotbotApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final flavor = ref.watch(flavorProvider);
    ref.watch(syncStartProvider);
    ref.watch(appearanceSyncProvider);
    ref.watch(pairingSyncProvider);
    ref.watch(botPictureSyncProvider);
    final look = ref.watch(appearanceProvider).value ?? const Appearance();
    return MaterialApp.router(
      onGenerateTitle: (context) => AppLocalizations.of(context).appTitle,
      theme: DsTheme.light(accent: look.accent),
      darkTheme: DsTheme.dark(accent: look.accent, black: look.black),
      // Dark unless the user chose otherwise (Settings, Appearance).
      themeMode: look.theme,
      debugShowCheckedModeBanner: flavor.showDebugBanner,
      routerConfig: ref.watch(routerProvider),
      builder: (context, child) => AppLockGate(child: child!),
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
