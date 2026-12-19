import 'package:design_system/design_system.dart';
import 'package:dio/dio.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/auth/device_token_store.dart';
import '../core/flavor/flavor.dart';
import '../core/network/interceptors.dart';
import '../core/push/notification_actions.dart';
import '../core/push/push_api.dart';
import '../core/push/push_payload.dart';
import '../core/push/push_providers.dart';
import '../core/push/push_service.dart';
import '../core/push/push_transport.dart';
import '../data/background/push_notifications.dart';
import '../data/db/open.dart';
import '../data/providers.dart';
import '../data/remote/companion_gateway.dart' show BusyError, TransientError;
import '../data/remote/providers.dart';
import '../features/machine/application/machine_providers.dart';
import '../hermes/push/hermes_push_message.dart';
import '../hermes/push/push_pairing_store.dart';
import 'app.dart';
import 'router.dart';

/// The argument the UnifiedPush plugin passes when a push starts the app in
/// the background: no UI, just show the notification.
const unifiedPushBackgroundArg = '--unifiedpush-bg';

/// Starts the app for [flavor]. Called by each `main_<flavor>.dart`.
Future<void> bootstrap(Flavor flavor, [List<String> args = const []]) async {
  WidgetsFlutterBinding.ensureInitialized();
  DsTheme.registerFontLicenses();
  final usesPush = flavor != Flavor.store;
  if (usesPush && args.contains(unifiedPushBackgroundArg)) {
    await _runPushInBackground();
    return;
  }

  final db = await openEncryptedDatabase(await databaseFile());
  late final ProviderContainer container;
  final notifier = await LocalPushNotifier.create(
    PushNotificationStrings.forDevice(),
    onResponse: (r) => _handleResponse(container, r),
    onBackgroundResponse: pushNotificationBackgroundResponse,
  );
  container = ProviderContainer(
    retry: retryPolicy,
    overrides: [
      flavorProvider.overrideWithValue(flavor),
      appDatabaseProvider.overrideWithValue(db),
      pushNotifierProvider.overrideWithValue(notifier),
    ],
  );
  if (usesPush) await container.read(pushServiceProvider).start();
  runApp(
    UncontrolledProviderScope(
      container: container,
      child: const BotbotbotApp(),
    ),
  );
  // The app was started by a tap on a notification (or on its Allow button).
  final launch = await notifier.plugin.getNotificationAppLaunchDetails();
  final response = launch?.notificationResponse;
  if (launch?.didNotificationLaunchApp == true && response != null) {
    await _handleResponse(container, response);
  }
}

Future<void> _handleResponse(
  ProviderContainer container,
  NotificationResponse response,
) async {
  final url = await container.read(serverUrlProvider.future);
  final target = NotificationPayload.tryDecode(response.payload);
  await NotificationActions(
    notifier: container.read(pushNotifierProvider),
    redeemer: url == null ? null : ActionRedeemer(url),
    open: (route) async {
      // A push from another Hermes machine: make it the active one first.
      final from = target?.hermes;
      if (from != null && from != url) {
        if (!await container.read(machineSwitcherProvider).activate(from)) {
          return;
        }
      }
      container.read(routerProvider).go(route);
    },
  ).handle(
    actionId: response.actionId,
    payload: response.payload,
    input: response.input,
  );
}

/// A push arrived while the app was closed: Android started this isolate
/// through the UnifiedPush plugin. Show it (and tell the companion it
/// arrived; a Hermes push is opened with the bot's preview key from secure
/// storage), with no UI and no database.
Future<void> _runPushInBackground() async {
  final store = ServerStore();
  final active = await store.readUrl();
  // A Hermes machine's pushes need no call back (no ack).
  final hermes = (await store.machines()).any(
    (m) => m.url == active && m.hermes,
  );
  final url = hermes ? null : active;
  Dio? dio;
  final pairings = PushPairingStore();
  final service = PushService(
    transport: UnifiedPushTransport(),
    hermes: (bytes) => HermesPushMessage.open(bytes, pairings),
    api: () {
      if (url == null) return null;
      return DioPushApi(
        dio ??= createCompanionDio(baseUrl: url, tokens: DeviceTokenStore()),
      );
    },
    notifier: await LocalPushNotifier.create(
      PushNotificationStrings.forDevice(),
      onBackgroundResponse: pushNotificationBackgroundResponse,
    ),
  );
  await service.start(register: false);
}

/// Which failed providers Riverpod tries again, and when. Its default retries
/// everything for about 38 s, and a screen shows a spinner instead of its
/// error all that time. Only failures that can pass on their own (a 5xx, a
/// timeout, "busy") are retried, three times at most; offline, refusals and
/// auth loss show at once (offline has its own reconnect).
Duration? retryPolicy(int retryCount, Object error) {
  if (retryCount >= 3) return null;
  return switch (error) {
    BusyError(:final retryAfter) => retryAfter,
    TransientError() => Duration(milliseconds: 500 * (1 << retryCount)),
    _ => null,
  };
}
