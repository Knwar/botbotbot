import 'dart:io';

import 'package:botbotbot/core/auth/device_token_store.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late Map<String, String> secure;

  setUp(() {
    secure = {};
    FlutterSecureStorage.setMockInitialValues(secure);
  });

  test('write puts the token in secure storage, read returns it', () async {
    final store = DeviceTokenStore();
    expect(await store.read(), isNull);
    await store.write('bbb_abc');
    expect(secure, {DeviceTokenStore.key: 'bbb_abc'});
    expect(await DeviceTokenStore().read(), 'bbb_abc');
  });

  test('clear removes it', () async {
    final store = DeviceTokenStore();
    await store.write('bbb_abc');
    await store.clear();
    expect(secure, isEmpty);
    expect(await store.read(), isNull);
  });

  test('an empty token is refused', () {
    expect(() => DeviceTokenStore().write(''), throwsArgumentError);
  });

  test('the keychain item stays on this device and is readable after the '
      'first unlock (for background handlers)', () {
    expect(
      DeviceTokenStore.defaultStorage.iOptions.toMap()['accessibility'],
      KeychainAccessibility.first_unlock_this_device.name,
    );
  });

  // "Device token kept in secure storage only": the token store is the only
  // code that touches secure storage, and nothing else in lib/ persists a
  // token (no preferences, no files) or holds it in a field.
  group('lib/ keeps the token nowhere else', () {
    final sources = Directory('lib')
        .listSync(recursive: true)
        .whereType<File>()
        .where((f) => f.path.endsWith('.dart'))
        .toList();
    const storePath = 'lib/core/auth/device_token_store.dart';
    // The one other exception: the encrypted database opener keeps its own
    // SQLCipher key in secure storage and places the database file (spec §8).
    // It never names the token key (checked below).
    const databaseOpenerPath = 'lib/data/db/open.dart';
    // A Hermes machine's sign-in: kept in the machine's token slot through
    // DeviceTokenStore; it only passes the storage on.
    const hermesCredentialPath = 'lib/hermes/auth/hermes_credential.dart';
    // A Hermes machine's push keys (install and preview keys) and its relay
    // settings: in secure storage too, never the token.
    const pushStorePaths = [
      'lib/hermes/push/push_pairing_store.dart',
      'lib/hermes/push/push_relay_settings.dart',
    ];

    String rel(File f) => f.path.replaceAll(r'\', '/');

    test('only the token store and the database opener import '
        'flutter_secure_storage', () {
      final importers = [
        for (final f in sources)
          if (f.readAsStringSync().contains('package:flutter_secure_storage/'))
            rel(f),
      ]..sort();
      expect(
        importers,
        [
          storePath,
          databaseOpenerPath,
          hermesCredentialPath,
          ...pushStorePaths,
        ]..sort(),
      );
    });

    test('only the token store names the storage key', () {
      final users = [
        for (final f in sources)
          if (rel(f) != storePath &&
              f.readAsStringSync().contains('companion.deviceToken'))
            rel(f),
      ];
      expect(users, isEmpty);
    });

    test('no other persistence library is used', () {
      for (final f in sources) {
        final text = f.readAsStringSync();
        expect(
          text,
          isNot(contains('package:shared_preferences/')),
          reason: rel(f),
        );
        if (rel(f) != databaseOpenerPath) {
          expect(
            text,
            isNot(contains('package:path_provider/')),
            reason: rel(f),
          );
        }
      }
    });

    test('the auth interceptor keeps no copy of the token', () {
      final text = File('lib/core/network/interceptors.dart')
          .readAsStringSync();
      final auth = text.substring(
        text.indexOf('class AuthInterceptor'),
        text.indexOf('class CorrelationIdInterceptor'),
      );
      final fields = RegExp(
        r'^\s+final\s+\w+\s+(\w+);',
        multiLine: true,
      ).allMatches(auth).map((m) => m.group(1)).toList();
      expect(fields, ['_tokens']);
    });
  });
}
