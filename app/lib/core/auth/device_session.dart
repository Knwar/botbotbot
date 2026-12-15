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
  DeviceSession(this._tokens);

  final DeviceTokenStore _tokens;

  PairingState _state = PairingState.unknown;
  PairingState get state => _state;

  /// Whether the last [authLost] was a revocation (for the pairing screen's
  /// "this phone was removed" message).
  bool revoked = false;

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
    await _tokens.write(r.token);
    revoked = false;
    _set(PairingState.paired);
    return r;
  }

  /// The token was refused: forget it and go back to pairing.
  Future<void> authLost({bool revoked = false}) async {
    await _tokens.clear();
    this.revoked = revoked;
    _set(PairingState.unpaired);
  }

  void _set(PairingState s) {
    if (s == _state) return;
    _state = s;
    notifyListeners();
  }
}

final deviceSessionProvider = Provider<DeviceSession>((ref) {
  final session = DeviceSession(ref.watch(deviceTokenStoreProvider));
  ref.onDispose(session.dispose);
  return session;
});
