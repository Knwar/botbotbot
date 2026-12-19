import 'dart:async';

import 'package:companion_api/companion_api.dart' as api;
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/auth/device_session.dart';
import '../../../core/auth/device_token_store.dart';
import '../../../core/flavor/flavor.dart';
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

/// Whether this phone still holds a sign-in for [url]'s machine (one whose
/// sign-in ended is signed in to again).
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

  /// Hermes ended this phone's sign-in: sign in again.
  signedOut,

  /// A companion machine from before: add it again as a Hermes machine.
  companion,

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

/// The dio a probe or a one-off call to a Hermes machine (not the active
/// one) uses: short timeouts, no retries, its calls answered by the
/// machine's backend adapter (Hermes directly).
final machineDioProvider = Provider<Dio Function(String url)>((ref) {
  return (url) => Dio(
    BaseOptions(
      baseUrl: url,
      connectTimeout: const Duration(seconds: 4),
      receiveTimeout: const Duration(seconds: 6),
    ),
  )..httpClientAdapter = ref.read(hermesMachineProvider(url)).adapter;
});

/// Asks [url]'s machine how it is (`GET /machine` with its own sign-in),
/// and keeps the name it reports. A companion machine from before is not
/// asked.
final machineProbeProvider = FutureProvider.autoDispose
    .family<MachineProbe, String>((ref, url) async {
      final machines = await ref.watch(pairedMachinesProvider.future);
      if (machines.any((m) => m.url == url && m.companion)) {
        return const MachineProbe(MachineReach.companion);
      }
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

  /// Makes [url] the active machine: its address and sign-in become the
  /// ones every request, socket and screen uses (they all hang off
  /// [serverUrlProvider]). False when its sign-in ended (sign in again), or
  /// for a companion machine from before (add it again).
  Future<bool> activate(String url) async {
    final machine = (await _store.machines())
        .where((m) => m.url == url)
        .firstOrNull;
    final token = await DeviceTokenStore.forServer(url).read();
    if (machine == null || machine.companion || token == null) return false;
    final previous = _ref.read(serverUrlProvider).value;
    await _store.write(url: url);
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

  /// Forgets [url]: signs out on Hermes when the machine answers, and
  /// forgets it here (a companion machine from before is only forgotten
  /// here). When it was the active one, the next machine takes over; with
  /// none left the phone goes back to adding a machine.
  Future<void> forget(String url) async {
    final machine = (await _store.machines())
        .where((m) => m.url == url)
        .firstOrNull;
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

/// The last lines of a Hermes log (`GET /machine/logs`), secrets
/// shortened.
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

/// The host of a machine's address, for a machine known only by it.
String serverHost(String url) {
  final host = Uri.tryParse(url)?.host ?? '';
  return host.isEmpty ? url : host;
}

/// What to call a paired machine: its name, or its host until it told us.
String machineLabel(PairedMachine m) => m.name ?? serverHost(m.url);
