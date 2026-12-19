import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/auth/device_session.dart';
import '../core/flavor/flavor.dart';
import '../core/sse/background_stream_guard.dart';
import 'hermes_machine.dart';
import 'socket/hermes_socket.dart';

/// Which paired machines are Hermes machines (signed in directly), by
/// address. Filled from `ServerStore` before `serverUrlProvider` gives its
/// first address, so a synchronous provider (`companionDioProvider`) can ask.
class HermesMachineRegistry {
  final _addresses = <String>{};

  bool isHermes(String address) => _addresses.contains(address);

  void setAll(Iterable<String> addresses) => _addresses
    ..clear()
    ..addAll(addresses);

  void add(String address) => _addresses.add(address);

  void remove(String address) => _addresses.remove(address);
}

final hermesMachineRegistryProvider = Provider<HermesMachineRegistry>(
  (ref) => HermesMachineRegistry(),
);

/// The HTTP transport of every Hermes machine's REST client and sign-in;
/// null is dio's own. Tests put a fake Hermes here.
final hermesHttpAdapterProvider = Provider<HttpClientAdapter?>((ref) => null);

/// How Hermes sockets are opened; null is [connectHermesSocket]. Tests
/// point it at a fake.
final hermesSocketConnectorProvider = Provider<HermesSocketConnector?>(
  (ref) => null,
);

/// One Hermes machine, by address: its REST client, its one shared socket
/// (paused in the background) and its backend adapter. Kept for the app's
/// life; invalidate it when the machine is forgotten or signed in again.
///
/// Hermes ending the sign-in sends the app back to sign-in for that machine
/// (`DeviceSession.authLost`).
final hermesMachineProvider = Provider.family<HermesMachine, String>((
  ref,
  address,
) {
  final session = ref.read(deviceSessionProvider);
  final machine = HermesMachine(
    address: address,
    onSignedOut: () => session.authLost(server: address).ignore(),
    httpAdapter: ref.watch(hermesHttpAdapterProvider),
    connect: ref.watch(hermesSocketConnectorProvider),
    logNetwork: ref.watch(flavorProvider).logNetwork,
  );
  final guard = ref.watch(backgroundStreamGuardProvider);
  guard.registerPausable(machine.socket);
  ref.onDispose(() {
    guard.unregisterPausable(machine.socket);
    machine.close().ignore();
  });
  return machine;
});

/// The `/api/ws` socket of the Hermes machine at [address]: one per
/// machine, shared by chat, the inbox and the handlers.
final hermesSocketProvider = Provider.family<HermesSocket, String>(
  (ref, address) => ref.watch(hermesMachineProvider(address)).socket,
);
