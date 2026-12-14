import 'dart:ui';

import 'package:flutter/widgets.dart' show basicLocaleListResolution;
import 'package:workmanager/workmanager.dart';

import '../../l10n/gen/app_localizations.dart';
import '../db/app_database.dart';
import '../db/open.dart';
import '../remote/companion_gateway.dart';
import 'background_sync.dart';
import 'local_notifier.dart';

const backgroundSyncTask = 'botbotbot.backgroundSync';

/// Every 15 minutes, Android's minimum (spec §8).
const backgroundSyncFrequency = Duration(minutes: 15);

/// Builds the network gateway inside the background isolate, from what is
/// stored (server URL in Drift, token in secure storage). Returns null when
/// the app is not paired. Supplied by `core/` networking.
typedef BackgroundGatewayFactory = Future<CompanionGateway?> Function(
  AppDatabase db,
);

/// Registers the periodic task. [dispatcher] is the app's top-level
/// `@pragma('vm:entry-point')` function that calls [runBackgroundSyncTasks].
Future<void> scheduleBackgroundSync(void Function() dispatcher) async {
  await Workmanager().initialize(dispatcher);
  await Workmanager().registerPeriodicTask(
    backgroundSyncTask,
    backgroundSyncTask,
    frequency: backgroundSyncFrequency,
    constraints: Constraints(networkType: NetworkType.connected),
    existingWorkPolicy: ExistingPeriodicWorkPolicy.keep,
  );
}

/// The body of the workmanager dispatcher:
///
/// ```dart
/// @pragma('vm:entry-point')
/// void backgroundSyncDispatcher() =>
///     runBackgroundSyncTasks(gatewayFactory: createBackgroundGateway);
/// ```
void runBackgroundSyncTasks({
  required BackgroundGatewayFactory gatewayFactory,
}) {
  Workmanager().executeTask((task, _) async {
    if (task != backgroundSyncTask) return true;
    final db = await openEncryptedDatabase(await databaseFile());
    try {
      final gateway = await gatewayFactory(db);
      if (gateway == null) return true; // not paired
      final l10n = lookupAppLocalizations(
        basicLocaleListResolution(
          PlatformDispatcher.instance.locales,
          AppLocalizations.supportedLocales,
        ),
      );
      final notifier = await LocalNotificationsNotifier.create(
        PendingNotificationStrings(
          channelName: l10n.notificationChannelApprovals,
          title: l10n.notificationPendingTitle,
          approvalBody: l10n.notificationPendingApprovalBody,
          clarifyBody: l10n.notificationPendingClarifyBody,
        ),
      );
      await BackgroundSync(db: db, gateway: gateway, notifier: notifier).run();
      return true;
    } on RemoteError {
      // Offline, busy or signed out: try again at the next period.
      return true;
    } finally {
      await db.close();
    }
  });
}
