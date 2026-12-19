import 'dart:async';

import 'package:companion_api/companion_api.dart' as api;
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/auth/device_session.dart';
import '../../../core/auth/device_token_store.dart';
import '../../../core/flavor/flavor.dart';
import '../../../core/network/interceptors.dart';
import '../../../core/push/push_api.dart';
import '../../../core/push/push_providers.dart';
import '../../../data/remote/management.dart';
import '../../../data/remote/providers.dart';
import '../../../hermes/hermes_providers.dart';
import '../../../hermes/push/push_registrar.dart';

/// Every machine this phone is paired with, in pairing order.
final pairedMachinesProvider = FutureProvider<List<PairedMachine>>((ref) {
  ref.watch(serverUrlProvider);
  return ref.watch(serverStoreProvider).machines();
});

/// Whether this phone still holds a token for [url]'s machine (one that was
/// refused is paired again).
final machineSignedInProvider = FutureProvider.autoDispose.family<bool, String>(
  (ref, url) async {
    ref.watch(pairedMachinesProvider);
    return await DeviceTokenStore.forServer(url).read() != null;
  },
);

/// Whether a paired machine answers.
enum MachineReach {
  /// Answered with its state ([MachineProbe.name], [MachineProbe.bots]).
  online,

  /// Answered, but without its state (management off).
  reachable,

  /// Refused this phone's token: pair it again.
  signedOut,

  /// Did not answer.
  offline,
}

/// What probing a machine found.
class MachineProbe {
  const MachineProbe(this.reach, {this.name, this.bots});
  final MachineReach reach;
  final String? name;
  final int? bots;
}

/// The transport [machineDioProvider]'s dios use; null is dio's own. Tests
/// replace it.
final machineHttpAdapterProvider = Provider<HttpClientAdapter?>((ref) => null);

/// The dio a probe or a one-off call to a machine (not the active one) uses:
/// its own token, short timeouts, no retries. A Hermes machine's calls are
/// answered by its backend adapter (Hermes directly).
final machineDioProvider = Provider<Dio Function(String url)>((ref) {
  final adapter = ref.watch(machineHttpAdapterProvider);
  final hermes = ref.watch(hermesMachineRegistryProvider);
  return (url) {
    final dio = Dio(
      BaseOptions(
        baseUrl: url,
        connectTimeout: const Duration(seconds: 4),
        receiveTimeout: const Duration(seconds: 6),
      ),
    );
    if (hermes.isHermes(url)) {
      dio.httpClientAdapter = ref.read(hermesMachineProvider(url)).adapter;
      return dio;
    }
    if (adapter != null) dio.httpClientAdapter = adapter;
    dio.interceptors.add(AuthInterceptor(DeviceTokenStore.forServer(url)));
    return dio;
  };
});

/// Asks [url]'s machine how it is (`GET /machine` with its own token), and
/// keeps the name it reports.
final machineProbeProvider = FutureProvider.autoDispose
    .family<MachineProbe, String>((ref, url) async {
      if (await DeviceTokenStore.forServer(url).read() == null) {
        return const MachineProbe(MachineReach.signedOut);
      }
      final dio = ref.watch(machineDioProvider)(url);
      try {
        final m = await api.CompanionApi(dio).api.getMachine();
        unawaited(
          ref
              .read(serverStoreProvider)
              .setName(url, m.name)
              .catchError((Object _) {}),
        );
        return MachineProbe(MachineReach.online, name: m.name, bots: m.bots);
      } on DioException catch (e) {
        final status = e.response?.statusCode;
        if (status == 401) return const MachineProbe(MachineReach.signedOut);
        return MachineProbe(
          status == null ? MachineReach.offline : MachineReach.reachable,
        );
      } finally {
        dio.close();
      }
    });

/// Changes which paired machine is active, and forgets machines.
class MachineSwitcher {
  MachineSwitcher(this._ref);

  final Ref _ref;

  ServerStore get _store => _ref.read(serverStoreProvider);

  /// Makes [url] the active machine: its URL and token become the ones every
  /// request, stream and screen uses (they all hang off [serverUrlProvider]).
  /// False when it has no token any more: it must be paired again.
  Future<bool> activate(String url) async {
    final machine = (await _store.machines())
        .where((m) => m.url == url)
        .firstOrNull;
    final token = await DeviceTokenStore.forServer(url).read();
    if (machine == null || token == null) return false;
    final previous = _ref.read(serverUrlProvider).value;
    await _store.write(url: url, deviceId: machine.deviceId ?? '');
    await _ref.read(deviceSessionProvider).storeToken(token);
    await _ref.read(serverUrlProvider.notifier).set(url);
    if (previous != null && previous != url) unawaited(movePush(previous));
    return true;
  }

  /// Push follows the active machine: [previous] stops pushing here (a
  /// Hermes machine's bots: this phone's endpoint comes off the relay; the
  /// bots stay paired for the other phones).
  Future<void> movePush(String previous) async {
    if (_ref.read(flavorProvider) == Flavor.store) return;
    final dio = _ref.read(machineDioProvider)(previous);
    try {
      await _ref.read(pushServiceProvider).moveTo(previous: DioPushApi(dio));
    } on Object {
      // Best effort: push setup shows what is registered.
    } finally {
      dio.close();
    }
  }

  /// Unpairs [url]: revokes this phone there when the machine answers (a
  /// Hermes machine: signs out on Hermes), and forgets it here. When it was
  /// the active one, the next paired machine takes over; with none left the
  /// phone goes back to pairing.
  Future<void> forget(String url) async {
    final machine = (await _store.machines())
        .where((m) => m.url == url)
        .firstOrNull;
    final deviceId = machine?.deviceId;
    final registry = _ref.read(hermesMachineRegistryProvider);
    if (machine?.hermes ?? registry.isHermes(url)) {
      final hermes = _ref.read(hermesMachineProvider(url));
      // Off the relay first (no Hermes call needed), then sign out.
      await PushRegistrar(hermes.context)
          .unregister()
          .catchError((Object _) {});
      await hermes.signOut();
      registry.remove(url);
      _ref.invalidate(hermesMachineProvider(url));
    } else if (deviceId != null && deviceId.isNotEmpty) {
      final dio = _ref.read(machineDioProvider)(url);
      try {
        await manage(
          () => api.CompanionApi(dio).api.revokeDevice(id: deviceId),
        );
      } on Object {
        // Unreachable or already revoked: forgetting it here is what counts.
      } finally {
        dio.close();
      }
    }
    final wasActive = _ref.read(serverUrlProvider).value == url;
    await _store.remove(url);
    _ref.invalidate(pairedMachinesProvider);
    if (!wasActive) return;
    for (final other in await _store.machines()) {
      if (await activate(other.url)) return;
    }
    _ref.read(serverUrlProvider.notifier).clear();
    await _ref.read(deviceSessionProvider).signOut();
  }
}

final machineSwitcherProvider = Provider<MachineSwitcher>(MachineSwitcher.new);

/// What the Logs screen asks for: which file, how many lines, and a search.
typedef LogsQuery = ({api.GetLogsFile file, int lines, String search});

/// The last lines of a Hermes log (`GET /machine/logs`), secrets blanked out
/// by the companion.
final logsProvider = FutureProvider.autoDispose.family<api.Logs, LogsQuery>(
  (ref, q) => manage(
    () => ref
        .watch(apiClientProvider)
        .getLogs(
          file: q.file,
          lines: q.lines,
          search: q.search.isEmpty ? null : q.search,
        ),
  ),
);

/// The host of a companion URL, for a machine known only by its address.
String serverHost(String url) {
  final host = Uri.tryParse(url)?.host ?? '';
  return host.isEmpty ? url : host;
}

/// What to call a paired machine: its name, or its host until it told us.
String machineLabel(PairedMachine m) => m.name ?? serverHost(m.url);
