import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/auth/device_session.dart';
import '../../core/auth/device_token_store.dart';
import '../../core/flavor/flavor.dart';
import '../../core/network/interceptors.dart';
import '../../hermes/chat/hermes_chat_gateway.dart';
import '../../hermes/hermes_machine.dart';
import '../../hermes/hermes_providers.dart';
import '../providers.dart';
import '../sync/machine_data.dart';
import 'app_gateway.dart';

/// The active machine's address (its Hermes Web Access address), read from
/// storage once and set again after sign-in. Null until a machine is added,
/// and while the saved one is a companion machine from before (it must be
/// added again as a Hermes machine).
///
/// Before giving its first address it fills [hermesMachineRegistryProvider]
/// with the Hermes machines.
class ServerUrl extends AsyncNotifier<String?> {
  @override
  Future<String?> build() async {
    final store = ref.watch(serverStoreProvider);
    ref.read(hermesMachineRegistryProvider).setAll([
      for (final m in await store.machines())
        if (m.hermes) m.url,
    ]);
    final url = await store.readUrl();
    if (url == null || !ref.read(hermesMachineRegistryProvider).isHermes(url)) {
      return null;
    }
    await adoptMachine(ref.read(appDatabaseProvider), url);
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

/// The active Hermes machine, or null when none is active.
final activeHermesMachineProvider = Provider<HermesMachine?>((ref) {
  final url = ref.watch(serverUrlProvider).value;
  if (url == null || !ref.read(hermesMachineRegistryProvider).isHermes(url)) {
    return null;
  }
  return ref.watch(hermesMachineProvider(url));
});

/// The dio every contract call (the generated client, the gateway) goes
/// through, for the active machine. Its [HermesMachine.adapter] answers the
/// calls inside the app by calling Hermes directly (`lib/hermes/README.md`).
///
/// Hermes ending the sign-in (401) sends the app back to sign-in for that
/// machine from whichever call noticed it first.
final apiDioProvider = Provider<Dio>((ref) {
  final url = ref.watch(serverUrlProvider).value;
  final hermes = ref.watch(activeHermesMachineProvider);
  if (url == null || hermes == null) {
    throw StateError('No Hermes machine is active.');
  }
  final session = ref.read(deviceSessionProvider);
  final dio = createApiDio(
    baseUrl: url,
    adapter: hermes.adapter,
    logNetwork: ref.watch(flavorProvider).logNetwork,
    onAuthLost: ({required revoked}) =>
        session.authLost(revoked: revoked, server: url).ignore(),
  );
  ref.onDispose(dio.close);
  return dio;
});

/// The gateway the data layer takes: the chat over the active machine's
/// socket, the rest as contract calls ([HermesChatGateway]).
final gatewayProvider = Provider<AppGateway>((ref) {
  final hermes = ref.watch(activeHermesMachineProvider);
  if (hermes == null) throw StateError('No Hermes machine is active.');
  return HermesChatGateway(hermes.context, ref.watch(apiDioProvider));
});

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
