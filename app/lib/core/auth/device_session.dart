import 'dart:async';

import 'package:companion_api/companion_api.dart';
import 'package:flutter/foundation.dart' show ChangeNotifier;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'device_token_store.dart';

enum PairingState {
  /// Not known yet (the token has not been read): no redirect.
  unknown,

  /// A device token is stored.
  paired,

  /// No token, or it was refused (401 / `device_revoked`): go to pairing.
  unpaired,
}

/// Whether this phone is paired, for the router's redirect to pairing.
///
/// [pair] stores the token from `POST /pair`. [authLost] is what the sync
/// engine's `onAuthLost` calls on a 401 or `device.revoked`: it forgets the
/// token and sends the app back to pairing. Queued outbox entries are kept
/// for after re-pairing.
class DeviceSession extends ChangeNotifier {
  DeviceSession(this._tokens, [this._machines]);

  /// The active machine's token.
  final DeviceTokenStore _tokens;

  /// The paired machines: a refused token is forgotten for its machine only.
  final ServerStore? _machines;

  PairingState _state = PairingState.unknown;
  PairingState get state => _state;

  /// Whether the last [authLost] was a revocation (for the pairing screen's
  /// "this phone was removed" message).
  bool revoked = false;

  /// Whether the token was refused during this run (as opposed to a phone
  /// that never paired), for the pairing screen's banner.
  bool lost = false;

  /// Reads the stored token once at start.
  Future<void> load() async {
    _set(
      await _tokens.read() == null
          ? PairingState.unpaired
          : PairingState.paired,
    );
  }

  /// `POST /pair` with [code], then stores the token. Errors are dio's
  /// (with a `Failure` in `error`), for the pairing screen to show.
  Future<PairResponse> pair(
    ApiClient api, {
    required String code,
    required String deviceName,
    required String platform,
  }) async {
    final r = await api.pair(
      body: PairRequest(code: code, deviceName: deviceName, platform: platform),
    );
    await storeToken(r.token);
    return r;
  }

  /// Keeps [token] (from `POST /pair`) and marks the phone paired.
  Future<void> storeToken(String token) async {
    await _tokens.write(token);
    revoked = false;
    lost = false;
    _set(PairingState.paired);
  }

  /// [server]'s token was refused (the active machine's when null): forget
  /// it. Only the active machine's loss goes back to pairing; the other
  /// paired machines keep their tokens.
  Future<void> authLost({bool revoked = false, String? server}) async {
    final machines = _machines;
    if (machines != null) {
      final active = await machines.readUrl();
      final lost = server ?? active;
      if (lost != null) await machines.forgetToken(lost);
      if (server != null && server != active) return;
    }
    if (_state == PairingState.unpaired) return;
    await _tokens.clear();
    this.revoked = revoked;
    lost = true;
    _set(PairingState.unpaired);
  }

  /// No machine is paired any more (the last one was forgotten): back to
  /// pairing, without the "signed out" banner.
  Future<void> signOut() async {
    await _tokens.clear();
    revoked = false;
    lost = false;
    _set(PairingState.unpaired);
  }

  void _set(PairingState s) {
    if (s == _state) return;
    _state = s;
    notifyListeners();
  }
}

final deviceSessionProvider = Provider<DeviceSession>((ref) {
  final session = DeviceSession(
    ref.watch(deviceTokenStoreProvider),
    ref.watch(serverStoreProvider),
  );
  unawaited(session.load());
  ref.onDispose(session.dispose);
  return session;
});
