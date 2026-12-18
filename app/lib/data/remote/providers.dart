import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/auth/device_session.dart';
import '../../core/auth/device_token_store.dart';
import '../../core/flavor/flavor.dart';
import '../../core/network/interceptors.dart';
import '../../core/sse/background_stream_guard.dart';
import '../providers.dart';
import '../sync/machine_data.dart';
import 'companion_gateway.dart';
import 'device_directory.dart';
import 'dio_companion_gateway.dart';

/// The companion's base URL, read from storage once and set again after
/// pairing. Null until the phone is paired.
class ServerUrl extends AsyncNotifier<String?> {
  @override
  Future<String?> build() async {
    final url = await ref.watch(serverStoreProvider).readUrl();
    if (url != null) await adoptMachine(ref.read(appDatabaseProvider), url);
    return url;
  }

  /// Makes [url] the active machine. Its sync engine takes the database
  /// over once the previous machine's has stopped ([MachineDataGate]).
  Future<void> set(String url) async => state = AsyncData(url);

  /// No machine is active (the last one was forgotten).
  void clear() => state = const AsyncData(null);
}

final serverUrlProvider = AsyncNotifierProvider<ServerUrl, String?>(
  ServerUrl.new,
);

/// This device's id on the companion (for "this phone" in the device list).
final deviceIdProvider = FutureProvider<String?>((ref) {
  // Read again when the active machine changes.
  ref.watch(serverUrlProvider);
  return ref.watch(serverStoreProvider).readDeviceId();
});

/// The dio for the active machine's companion, carrying that machine's own
/// token. A refused token (401, or `device_revoked`) sends the app back to
/// pairing (for that machine) from whichever call noticed it first.
final companionDioProvider = Provider<Dio>((ref) {
  final url = ref.watch(serverUrlProvider).value;
  if (url == null) throw StateError('Not paired: no companion URL yet.');
  final session = ref.read(deviceSessionProvider);
  final dio = createCompanionDio(
    baseUrl: url,
    tokens: DeviceTokenStore.forServer(url),
    logNetwork: ref.watch(flavorProvider).logNetwork,
    onAuthLost: ({required revoked}) =>
        session.authLost(revoked: revoked, server: url).ignore(),
  );
  ref.onDispose(dio.close);
  return dio;
});

/// The production gateway. Its streams pause when the app goes to the
/// background (`backgroundStreamGuardProvider`, spec §8): without the guard
/// the real app would keep its connections open there.
final companionGatewayProvider = Provider<DioCompanionGateway>(
  (ref) => DioCompanionGateway(
    ref.watch(companionDioProvider),
    streamGuard: ref.watch(backgroundStreamGuardProvider),
  ),
);

/// The same gateway as [CompanionGateway] (what the data layer takes).
final gatewayProvider = Provider<CompanionGateway>(
  (ref) => ref.watch(companionGatewayProvider),
);

/// The same gateway as the device list (for settings).
final deviceDirectoryProvider = Provider<DeviceDirectory>(
  (ref) => ref.watch(companionGatewayProvider),
);

/// `GET /capabilities` for the paired server. Errors (offline) are the
/// caller's to show; [serverFeatureProvider] treats "not known" as available.
final capabilitiesProvider = FutureProvider<CapabilitiesDto>(
  (ref) => ref.watch(gatewayProvider).getCapabilities(),
);

/// What the server can do, per `/capabilities`.
enum ServerFeature { runs, approvals, clarify }

/// Whether the app should offer [feature]. Hidden only when the server said
/// it lacks it; while capabilities are loading or unreachable it stays
/// shown, because the server refuses what it cannot do anyway.
final serverFeatureProvider = Provider.family<bool, ServerFeature>((
  ref,
  feature,
) {
  final c = ref.watch(capabilitiesProvider).value;
  if (c == null) return true;
  return switch (feature) {
    ServerFeature.runs => c.runs,
    ServerFeature.approvals => c.approvals,
    ServerFeature.clarify => c.clarify,
  };
});

/// Why the Hermes behind the server lacks [featureId] (`tasks`,
/// `local_models`, ...): null while it has it or it is not known, else the
/// server's reason ('' when it gave none).
final hermesFeatureOffProvider = Provider.family<String?, String>((
  ref,
  featureId,
) {
  return ref.watch(capabilitiesProvider).value?.hermesUnavailable[featureId];
});
