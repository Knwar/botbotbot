import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/remote/providers.dart';
import '../../hermes/push/hermes_push_message.dart';
import '../../hermes/push/push_pairing_store.dart';
import 'push_api.dart';
import 'push_service.dart';
import 'push_transport.dart';

/// How pushes are shown. `bootstrap` overrides this with the real
/// notifications plugin; tests override it with a fake.
final pushNotifierProvider = Provider<PushNotifier>(
  (ref) => throw StateError('pushNotifierProvider was not overridden.'),
);

/// The push pairings of every Hermes machine (secure storage).
final pushPairingStoreProvider = Provider<PushPairingStore>(
  (ref) => PushPairingStore(),
);

final pushTransportProvider = Provider<PushTransport>(
  (ref) => UnifiedPushTransport(),
);

/// Registration, the test push and incoming pushes for this phone. Null api
/// (not paired) makes every call a no-op.
final pushServiceProvider = Provider<PushService>((ref) {
  final service = PushService(
    transport: ref.watch(pushTransportProvider),
    api: () {
      if (ref.read(serverUrlProvider).value == null) return null;
      return DioPushApi(ref.read(companionDioProvider));
    },
    notifier: ref.watch(pushNotifierProvider),
    hermes: (bytes) =>
        HermesPushMessage.open(bytes, ref.read(pushPairingStoreProvider)),
  );
  ref.onDispose(service.dispose);
  return service;
});
