import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../../core/auth/device_token_store.dart';

/// One bot's push pairing with Hermes's mobile connector, as this phone keeps
/// it: the install key (the relay's credential for the bot), the preview key
/// (opens the sealed previews) and where this phone's UnifiedPush endpoint
/// is registered.
///
/// Every phone of a bot shares the bot's install key: the connector makes one
/// per bot and gives it again to each phone that pairs.
class PushPairing {
  const PushPairing({
    required this.address,
    required this.bot,
    required this.installKey,
    required this.installId,
    required this.previewKey,
    this.relay,
    this.endpoint,
  });

  /// The Hermes machine (its Web Access address).
  final String address;

  /// The bot (Hermes profile).
  final String bot;
  final String installKey;

  /// `sha256_hex(installKey)`: the relay adds it to every push.
  final String installId;

  /// Base64 of 32 bytes. One key for the whole Hermes install.
  final String previewKey;

  /// The relay as the phone reaches it, where [endpoint] is registered.
  final String? relay;

  /// The UnifiedPush endpoint registered with [relay]; null when none is.
  final String? endpoint;

  PushPairing withRegistration({String? relay, String? endpoint}) =>
      PushPairing(
        address: address,
        bot: bot,
        installKey: installKey,
        installId: installId,
        previewKey: previewKey,
        relay: relay,
        endpoint: endpoint,
      );

  Map<String, Object?> toJson() => {
    'address': address,
    'bot': bot,
    'installKey': installKey,
    'installId': installId,
    'previewKey': previewKey,
    'relay': ?relay,
    'endpoint': ?endpoint,
  };

  static PushPairing? fromJson(Object? j) {
    if (j is! Map) return null;
    final address = j['address'];
    final bot = j['bot'];
    final key = j['installKey'];
    final id = j['installId'];
    final preview = j['previewKey'];
    if (address is! String ||
        bot is! String ||
        key is! String ||
        id is! String ||
        preview is! String) {
      return null;
    }
    final relay = j['relay'];
    final endpoint = j['endpoint'];
    return PushPairing(
      address: address,
      bot: bot,
      installKey: key,
      installId: id,
      previewKey: preview,
      relay: relay is String ? relay : null,
      endpoint: endpoint is String ? endpoint : null,
    );
  }
}

/// The push pairings of every Hermes machine, in secure storage (readable by
/// the background push handler while the phone is locked, after the first
/// unlock; never backed up to another device). The keys are never logged.
class PushPairingStore {
  PushPairingStore([FlutterSecureStorage? storage])
    : _storage = storage ?? DeviceTokenStore.defaultStorage;

  /// The storage key. Exposed for tests.
  static const key = 'hermes.pushPairings';

  final FlutterSecureStorage _storage;

  Future<List<PushPairing>> all() async {
    final raw = await _storage.read(key: key);
    if (raw == null || raw.isEmpty) return [];
    try {
      final list = jsonDecode(raw);
      return [
        if (list is List)
          for (final p in list.map(PushPairing.fromJson)) ?p,
      ];
    } on FormatException {
      return [];
    }
  }

  /// The pairings of one machine.
  Future<List<PushPairing>> of(String address) async => [
    for (final p in await all())
      if (p.address == address) p,
  ];

  /// The pairing a push came for, by the `install_id` the relay added.
  /// Several machines' bots never share an install id (each bot has its own
  /// key), so the first match is the one.
  Future<PushPairing?> byInstallId(String installId) async {
    for (final p in await all()) {
      if (p.installId == installId) return p;
    }
    return null;
  }

  /// Adds or replaces [pairing] (by machine and bot).
  Future<void> put(PushPairing pairing) async {
    final list = await all()
      ..removeWhere(
        (p) => p.address == pairing.address && p.bot == pairing.bot,
      );
    await _save([...list, pairing]);
  }

  /// Forgets one bot's pairing, or every pairing of [address].
  Future<void> remove(String address, {String? bot}) async {
    final list = await all()
      ..removeWhere(
        (p) => p.address == address && (bot == null || p.bot == bot),
      );
    await _save(list);
  }

  Future<void> _save(List<PushPairing> list) => list.isEmpty
      ? _storage.delete(key: key)
      : _storage.write(
          key: key,
          value: jsonEncode([for (final p in list) p.toJson()]),
        );
}
