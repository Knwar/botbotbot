import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// A machine's token slot: this phone's sign-in on a Hermes machine (a
/// `HermesCredential`, as JSON). A companion machine from before still has
/// its old device token here until it is forgotten.
///
/// Without a server it is the ACTIVE machine's slot: the one the sign-in
/// state and the background isolates read. [DeviceTokenStore.forServer] is
/// one machine's own slot.
///
/// Slots live **only** in the platform's secure storage (Android
/// Keystore-backed, iOS Keychain). They are never written to Drift,
/// preferences or logs, so clearing one takes effect on the next call.
class DeviceTokenStore {
  DeviceTokenStore([FlutterSecureStorage? storage])
    : _storage = storage ?? defaultStorage,
      _server = null;

  DeviceTokenStore.forServer(String server, [FlutterSecureStorage? storage])
    : _storage = storage ?? defaultStorage,
      _server = server;

  /// The storage key of the active machine's slot. Exposed for tests. The
  /// keys keep the names the companion app used, so a phone keeps what it
  /// stored.
  static const key = 'companion.deviceToken';

  /// The storage key of one machine's slot.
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

  /// Forgets the slot (signed out, or the machine forgotten).
  Future<void> clear() {
    final server = _server;
    return _storage.delete(key: server == null ? key : keyFor(server));
  }
}

final deviceTokenStoreProvider = Provider<DeviceTokenStore>(
  (ref) => DeviceTokenStore(),
);

/// A machine this phone added: its address (its id), its name once known,
/// and whether it is a Hermes machine ([hermes]). A machine that is not is a
/// companion machine saved by an older app: it is listed as "add it again"
/// until it is added as a Hermes machine or forgotten.
class PairedMachine {
  const PairedMachine({required this.url, this.name, this.hermes = false});

  /// A Hermes machine's Web Access address (a companion's base URL for a
  /// machine saved by an older app).
  final String url;
  final String? name;

  /// Signed in to Hermes directly (its token slot holds a Hermes
  /// credential).
  final bool hermes;

  /// A companion machine saved by an older app: it must be added again.
  bool get companion => !hermes;

  PairedMachine copyWith({String? name}) =>
      PairedMachine(url: url, name: name ?? this.name, hermes: hermes);

  Map<String, Object?> toJson() => {
    'url': url,
    'name': ?name,
    if (hermes) 'kind': 'hermes',
  };

  static PairedMachine? fromJson(Object? json) {
    if (json is! Map || json['url'] is! String) return null;
    final name = json['name'];
    return PairedMachine(
      url: json['url'] as String,
      name: name is String ? name : null,
      hermes: json['kind'] == 'hermes',
    );
  }
}

/// The machines this phone added, and which one is active (its address).
/// Not secrets, but they live next to the sign-ins so they are cleared
/// together.
///
/// The active machine keeps the keys a single-machine phone used ([urlKey],
/// [DeviceTokenStore.key]); such a phone (from the companion days) gets its
/// machine listed, as a companion machine, the first time.
class ServerStore {
  ServerStore([FlutterSecureStorage? storage])
    : _storage = storage ?? DeviceTokenStore.defaultStorage;

  static const urlKey = 'companion.baseUrl';

  /// The companion's id for this phone, written by older apps; cleared with
  /// the active machine.
  static const deviceIdKey = 'companion.deviceId';

  /// The list of [PairedMachine]s, as JSON.
  static const machinesKey = 'companion.machines';

  final FlutterSecureStorage _storage;

  /// The active machine's URL.
  Future<String?> readUrl() => _storage.read(key: urlKey);

  /// Makes [url] the active machine.
  Future<void> write({required String url}) async {
    await _storage.write(key: urlKey, value: url);
    await _storage.delete(key: deviceIdKey);
  }

  /// Every machine, in the order they were added. The first call on a phone
  /// from before several machines were kept lists that one.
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
    final legacy = [if (url != null && token != null) PairedMachine(url: url)];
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

  /// [url]'s sign-in ended: it stays listed, to sign in again.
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
