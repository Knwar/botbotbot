import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Holds a device token (`bbb_…`, spec §4 "Auth").
///
/// Without a server it is the ACTIVE machine's token: the one the pairing
/// state and the background isolates read. [DeviceTokenStore.forServer] is
/// one paired machine's own token, which that machine's requests carry (so a
/// request still in flight to the machine the phone just left never takes
/// the new machine's token).
///
/// Tokens live **only** in the platform's secure storage (Android
/// Keystore-backed, iOS Keychain). They are never cached in memory beyond a
/// single request, never written to Drift, preferences or logs: every caller
/// reads them from here when it needs them, so revoking or clearing one takes
/// effect on the next request.
class DeviceTokenStore {
  DeviceTokenStore([FlutterSecureStorage? storage])
    : _storage = storage ?? defaultStorage,
      _server = null;

  DeviceTokenStore.forServer(String server, [FlutterSecureStorage? storage])
    : _storage = storage ?? defaultStorage,
      _server = server;

  /// The storage key of the active machine's token. Exposed for tests.
  static const key = 'companion.deviceToken';

  /// The storage key of one machine's token.
  static String keyFor(String server) => 'companion.deviceToken@$server';

  /// `first_unlock_this_device`: readable by the background push and sync
  /// handlers while the phone is locked (after the first unlock), and never
  /// included in a backup restored to another device.
  static const defaultStorage = FlutterSecureStorage(
    iOptions: IOSOptions(
      accessibility: KeychainAccessibility.first_unlock_this_device,
    ),
  );

  final FlutterSecureStorage _storage;
  final String? _server;

  Future<String?> read() async {
    final server = _server;
    var token = await _storage.read(key: server == null ? key : keyFor(server));
    // A machine paired before the phone kept several: its token is still in
    // the active slot only.
    if (server != null &&
        (token == null || token.isEmpty) &&
        await _storage.read(key: ServerStore.urlKey) == server) {
      token = await _storage.read(key: key);
    }
    return (token == null || token.isEmpty) ? null : token;
  }

  Future<void> write(String token) {
    if (token.isEmpty) {
      throw ArgumentError.value(token, 'token', 'must not be empty');
    }
    final server = _server;
    return _storage.write(
      key: server == null ? key : keyFor(server),
      value: token,
    );
  }

  /// Forgets the token (revoked device, or unpairing).
  Future<void> clear() {
    final server = _server;
    return _storage.delete(key: server == null ? key : keyFor(server));
  }
}

final deviceTokenStoreProvider = Provider<DeviceTokenStore>(
  (ref) => DeviceTokenStore(),
);

/// A machine this phone paired with: its address (its id), this device's
/// id there, its name once known, and whether it is a Hermes machine the app
/// talks to directly ([hermes]) or a companion.
class PairedMachine {
  const PairedMachine({
    required this.url,
    this.deviceId,
    this.name,
    this.hermes = false,
  });

  /// A companion's base URL, or a Hermes machine's Web Access address.
  final String url;

  /// This phone's id on a companion; null on a Hermes machine.
  final String? deviceId;
  final String? name;

  /// Signed in to Hermes directly (its token slot holds a Hermes
  /// credential), not paired with a companion.
  final bool hermes;

  PairedMachine copyWith({String? name}) => PairedMachine(
    url: url,
    deviceId: deviceId,
    name: name ?? this.name,
    hermes: hermes,
  );

  Map<String, Object?> toJson() => {
    'url': url,
    'deviceId': ?deviceId,
    'name': ?name,
    if (hermes) 'kind': 'hermes',
  };

  static PairedMachine? fromJson(Object? json) {
    if (json is! Map || json['url'] is! String) return null;
    final deviceId = json['deviceId'];
    final name = json['name'];
    return PairedMachine(
      url: json['url'] as String,
      deviceId: deviceId is String ? deviceId : null,
      name: name is String ? name : null,
      hermes: json['kind'] == 'hermes',
    );
  }
}

/// The machines this phone is paired with, and which one is active: its
/// base URL and this device's id there. Neither is a secret, but they live
/// next to the tokens so they are cleared together.
///
/// The active machine keeps the keys a single-machine phone used
/// ([urlKey], [deviceIdKey], [DeviceTokenStore.key]), so a phone paired
/// before is still paired, and [machines] adds it to the list the first time.
class ServerStore {
  ServerStore([FlutterSecureStorage? storage])
    : _storage = storage ?? DeviceTokenStore.defaultStorage;

  static const urlKey = 'companion.baseUrl';
  static const deviceIdKey = 'companion.deviceId';

  /// The list of [PairedMachine]s, as JSON.
  static const machinesKey = 'companion.machines';

  final FlutterSecureStorage _storage;

  /// The active machine's URL.
  Future<String?> readUrl() => _storage.read(key: urlKey);

  /// This device's id on the active machine.
  Future<String?> readDeviceId() => _storage.read(key: deviceIdKey);

  /// Makes [url] the active machine.
  Future<void> write({required String url, required String deviceId}) async {
    await _storage.write(key: urlKey, value: url);
    await _storage.write(key: deviceIdKey, value: deviceId);
  }

  /// Every paired machine, in the order they were paired. The first call on
  /// a phone paired before several machines were kept lists that one.
  Future<List<PairedMachine>> machines() async {
    final raw = await _storage.read(key: machinesKey);
    if (raw != null) {
      final list = jsonDecode(raw);
      return [
        if (list is List)
          for (final m in list.map(PairedMachine.fromJson)) ?m,
      ];
    }
    final url = await readUrl();
    final token = await DeviceTokenStore(_storage).read();
    final legacy = [
      if (url != null && token != null)
        PairedMachine(url: url, deviceId: await readDeviceId()),
    ];
    if (legacy.isNotEmpty) {
      await DeviceTokenStore.forServer(url!, _storage).write(token!);
    }
    await _save(legacy);
    return legacy;
  }

  /// Adds [machine] (or replaces the entry with its URL) with its [token].
  /// The other machines stay paired.
  Future<void> addMachine(PairedMachine machine, String token) async {
    final list = await machines();
    final at = list.indexWhere((m) => m.url == machine.url);
    if (at < 0) {
      list.add(machine);
    } else {
      list[at] = machine.copyWith(name: list[at].name);
    }
    await DeviceTokenStore.forServer(machine.url, _storage).write(token);
    await _save(list);
  }

  /// Keeps the name [url]'s machine reports.
  Future<void> setName(String url, String name) async {
    final list = await machines();
    final at = list.indexWhere((m) => m.url == url);
    if (at < 0 || list[at].name == name) return;
    list[at] = list[at].copyWith(name: name);
    await _save(list);
  }

  /// [url]'s token was refused: it stays listed, to pair again.
  Future<void> forgetToken(String url) =>
      DeviceTokenStore.forServer(url, _storage).clear();

  /// Removes [url] from the list with its token. When it was the active
  /// machine, no machine is active any more.
  Future<void> remove(String url) async {
    final list = await machines()
      ..removeWhere((m) => m.url == url);
    await forgetToken(url);
    await _save(list);
    if (await readUrl() == url) {
      await _storage.delete(key: urlKey);
      await _storage.delete(key: deviceIdKey);
      await DeviceTokenStore(_storage).clear();
    }
  }

  Future<void> _save(List<PairedMachine> list) => _storage.write(
    key: machinesKey,
    value: jsonEncode([for (final m in list) m.toJson()]),
  );
}

final serverStoreProvider = Provider<ServerStore>((ref) => ServerStore());
