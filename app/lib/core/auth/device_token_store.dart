import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Holds this device's companion token (`bbb_…`, spec §4 "Auth").
///
/// The token lives **only** in the platform's secure storage (Android
/// Keystore-backed, iOS Keychain). It is never cached in memory beyond a
/// single request, never written to Drift, preferences or logs: every caller
/// reads it from here when it needs it, so revoking or clearing it takes
/// effect on the next request.
class DeviceTokenStore {
  DeviceTokenStore([FlutterSecureStorage? storage])
    : _storage = storage ?? defaultStorage;

  /// The storage key. Exposed for tests.
  static const key = 'companion.deviceToken';

  /// `first_unlock_this_device`: readable by the background push and sync
  /// handlers while the phone is locked (after the first unlock), and never
  /// included in a backup restored to another device.
  static const defaultStorage = FlutterSecureStorage(
    iOptions: IOSOptions(
      accessibility: KeychainAccessibility.first_unlock_this_device,
    ),
  );

  final FlutterSecureStorage _storage;

  Future<String?> read() async {
    final token = await _storage.read(key: key);
    return (token == null || token.isEmpty) ? null : token;
  }

  Future<void> write(String token) {
    if (token.isEmpty) {
      throw ArgumentError.value(token, 'token', 'must not be empty');
    }
    return _storage.write(key: key, value: token);
  }

  /// Forgets the token (revoked device, or unpairing).
  Future<void> clear() => _storage.delete(key: key);
}

final deviceTokenStoreProvider = Provider<DeviceTokenStore>(
  (ref) => DeviceTokenStore(),
);
