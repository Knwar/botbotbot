import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/auth/device_session.dart';
import '../../../core/auth/device_token_store.dart';
import '../../../core/version.dart';
import '../../../data/remote/providers.dart';
import '../../../hermes/auth/hermes_credential.dart';
import '../../../hermes/auth/hermes_sign_in.dart';
import '../../../hermes/auth/loopback_redirect.dart';
import '../../../hermes/backend/handlers/capabilities_handler.dart'
    show testedHermesMin;
import '../../../hermes/hermes_errors.dart';
import '../../../hermes/hermes_providers.dart';

/// This Hermes is older than the app works with.
final class HermesTooOld implements Exception {
  const HermesTooOld(this.version);
  final String version;
}

/// "Add a Hermes machine": find out what the machine at an address offers,
/// sign in there (username and password, a login provider in the browser,
/// or a token), then keep the sign-in and make the machine the active one.
/// Machines added before stay.
///
/// Failures are [HermesException]s (and [HermesTooOld]) for the screen to
/// explain.
class HermesConnect {
  HermesConnect({
    required this._session,
    required this._store,
    required this._registry,
    required this._onUrl,
    required this._onSignedIn,
    this._adapter,
  });

  final DeviceSession _session;
  final ServerStore _store;
  final HermesMachineRegistry _registry;
  final Future<void> Function(String) _onUrl;

  /// Drops the machine's old clients (a sign-in again starts afresh).
  final void Function(String address) _onSignedIn;
  final HttpClientAdapter? _adapter;

  HermesSignIn _signIn(String address) =>
      HermesSignIn(address, adapter: _adapter);

  /// What the machine at [address] offers. Throws [HermesTooOld] for a
  /// Hermes older than the tested one.
  Future<HermesSignInOptions> discover(String address) async {
    final s = _signIn(address);
    try {
      final options = await s.discover();
      if (compareVersions(options.version, testedHermesMin) < 0) {
        throw HermesTooOld(options.version);
      }
      return options;
    } finally {
      s.close();
    }
  }

  Future<void> withPassword(
    String address, {
    required String username,
    required String password,
    String? provider,
  }) => _run(
    address,
    (s) => s.withPassword(
      username: username,
      password: password,
      provider: provider,
    ),
  );

  Future<void> withToken(String address, String token) =>
      _run(address, (s) => s.withToken(token));

  Future<void> withBrowser(
    String address, {
    required BrowserOpener open,
    required BrowserDonePage donePage,
    String? provider,
  }) => _run(
    address,
    (s) => s.withBrowser(open: open, donePage: donePage, provider: provider),
  );

  Future<void> _run(
    String address,
    Future<HermesCredential> Function(HermesSignIn) signIn,
  ) async {
    final s = _signIn(address);
    try {
      await _keep(address, await signIn(s));
    } finally {
      s.close();
    }
  }

  Future<void> _keep(String address, HermesCredential credential) async {
    final text = credential.encode();
    await _store.addMachine(PairedMachine(url: address, hermes: true), text);
    _registry.add(address);
    _onSignedIn(address);
    await _store.write(url: address, deviceId: '');
    await _onUrl(address);
    await _session.storeToken(text);
  }
}

final hermesConnectProvider = Provider<HermesConnect>(
  (ref) => HermesConnect(
    session: ref.watch(deviceSessionProvider),
    store: ref.watch(serverStoreProvider),
    registry: ref.watch(hermesMachineRegistryProvider),
    onUrl: ref.read(serverUrlProvider.notifier).set,
    onSignedIn: (address) => ref.invalidate(hermesMachineProvider(address)),
    adapter: ref.watch(hermesHttpAdapterProvider),
  ),
);
