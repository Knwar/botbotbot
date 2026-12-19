import 'dart:async';

import 'package:flutter/foundation.dart' show ChangeNotifier;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'device_token_store.dart';

enum PairingState {
  /// Not known yet (the token has not been read): no redirect.
  unknown,

  /// The active machine is a Hermes machine this phone is signed in to.
  paired,

  /// No machine, its sign-in ended, or it is a companion machine from
  /// before (to add again): go to adding a machine.
  unpaired,
}

/// Whether this phone is signed in to its active machine, for the router's
/// redirect to adding a machine.
///
/// [storeToken] keeps a new sign-in. [authLost] is what a 401 calls: it
/// forgets the sign-in and sends the app back to signing in. Queued outbox
/// entries are kept for after.
class DeviceSession extends ChangeNotifier {
  DeviceSession(this._tokens, [this._machines]);

  /// The active machine's token.
  final DeviceTokenStore _tokens;

  /// The machines: an ended sign-in is forgotten for its machine only.
  final ServerStore? _machines;

  PairingState _state = PairingState.unknown;
  PairingState get state => _state;

  /// Whether the last [authLost] was a revocation (for the sign-in screen's
  /// "this phone was removed" message).
  bool revoked = false;

  /// Whether the sign-in ended during this run (as opposed to a phone that
  /// never added a machine), for the sign-in screen's banner.
  bool lost = false;

  /// Reads the stored sign-in once at start. A companion machine saved by
  /// an older app is not signed in: it has to be added again.
  Future<void> load() async {
    final machines = _machines;
    if (machines != null) {
      final active = await machines.readUrl();
      final list = await machines.machines();
      if (list.any((m) => m.url == active && m.companion)) {
        _set(PairingState.unpaired);
        return;
      }
    }
    _set(
      await _tokens.read() == null
          ? PairingState.unpaired
          : PairingState.paired,
    );
  }

  /// Keeps [token] (a Hermes sign-in) and marks the phone signed in.
  Future<void> storeToken(String token) async {
    await _tokens.write(token);
    revoked = false;
    lost = false;
    _set(PairingState.paired);
  }

  /// [server]'s sign-in ended (the active machine's when null): forget it.
  /// Only the active machine's loss goes back to signing in; the other
  /// machines keep theirs.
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

  /// No machine is left (the last one was forgotten): back to adding one,
  /// without the "signed out" banner.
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
