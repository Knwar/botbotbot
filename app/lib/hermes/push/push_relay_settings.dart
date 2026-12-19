import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../../core/auth/device_token_store.dart';

/// Where one Hermes machine's push relay and ntfy are.
///
/// The bundled home stack serves them on the machine's own host, through its
/// front: ntfy on :8443 and the relay on :8444, while Hermes reaches the
/// relay inside its own network at `http://127.0.0.1:8088` (the connector
/// takes plain `http://` to localhost only). Those are the defaults; a
/// machine set up another way keeps its own values here.
class PushRelaySettings {
  const PushRelaySettings({
    required this.phoneRelay,
    required this.hermesRelay,
    required this.ntfy,
    this.registerToken,
  });

  /// The relay as the phone reaches it (`/register`, `/unregister`).
  final String phoneRelay;

  /// The relay as Hermes reaches it: what pairing gives the connector.
  final String hermesRelay;

  /// ntfy as the phone reaches it (the UnifiedPush server).
  final String ntfy;

  /// The relay's `REGISTER_TOKEN`, when it has one.
  final String? registerToken;

  /// What Hermes reaches the bundled stack's relay at.
  static const bundledHermesRelay = 'http://127.0.0.1:8088';

  /// The bundled stack's addresses for the machine at [address].
  factory PushRelaySettings.defaultsFor(String address) {
    final u = Uri.parse(address);
    String at(int port) => Uri(
      scheme: u.scheme == 'http' ? 'http' : 'https',
      host: u.host,
      port: port,
    ).toString();
    return PushRelaySettings(
      phoneRelay: at(8444),
      hermesRelay: bundledHermesRelay,
      ntfy: at(8443),
    );
  }

  Map<String, Object?> toJson() => {
    'phoneRelay': phoneRelay,
    'hermesRelay': hermesRelay,
    'ntfy': ntfy,
    'registerToken': ?registerToken,
  };
}

/// The machines whose relay is not where [PushRelaySettings.defaultsFor]
/// says, in secure storage (the register token is a secret).
class PushRelaySettingsStore {
  PushRelaySettingsStore([FlutterSecureStorage? storage])
    : _storage = storage ?? DeviceTokenStore.defaultStorage;

  final FlutterSecureStorage _storage;

  static String keyFor(String address) => 'hermes.pushRelay@$address';

  Future<PushRelaySettings> read(String address) async {
    final defaults = PushRelaySettings.defaultsFor(address);
    final raw = await _storage.read(key: keyFor(address));
    if (raw == null) return defaults;
    try {
      final j = jsonDecode(raw);
      if (j is! Map) return defaults;
      String? s(String k) =>
          j[k] is String && (j[k] as String).isNotEmpty ? j[k] as String : null;
      return PushRelaySettings(
        phoneRelay: s('phoneRelay') ?? defaults.phoneRelay,
        hermesRelay: s('hermesRelay') ?? defaults.hermesRelay,
        ntfy: s('ntfy') ?? defaults.ntfy,
        registerToken: s('registerToken'),
      );
    } on FormatException {
      return defaults;
    }
  }

  Future<void> write(String address, PushRelaySettings settings) => _storage
      .write(key: keyFor(address), value: jsonEncode(settings.toJson()));

  Future<void> clear(String address) => _storage.delete(key: keyFor(address));
}
