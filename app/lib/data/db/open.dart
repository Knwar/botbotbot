import 'dart:io';
import 'dart:math';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:path_provider/path_provider.dart';
import 'package:sqlite3/sqlite3.dart';

import 'app_database.dart';

/// The database file, shared by the app and the background isolate.
///
/// This file and the device token store are the only places in lib/ that
/// touch secure storage or the file system for persistence (guarded by
/// test/core/auth/device_token_store_test.dart).
Future<File> databaseFile() async =>
    File('${(await getApplicationSupportDirectory()).path}/botbotbot.db');

/// The folder of the bots' pictures for notifications (no secrets: PNGs
/// and an index of bot ids).
Future<Directory> botPicturesDirectory() async =>
    Directory('${(await getApplicationSupportDirectory()).path}/bot_pictures');

/// Where message attachments are kept, next to the database (the app support
/// directory is private to the app and not backed up as user documents).
Future<Directory> attachmentsDirectory() async =>
    Directory('${(await getApplicationSupportDirectory()).path}/attachments');

/// Where the database key lives. The real one is [SecureStorageKeyStore].
abstract interface class DatabaseKeyStore {
  Future<String?> read();
  Future<void> write(String hexKey);
}

class SecureStorageKeyStore implements DatabaseKeyStore {
  SecureStorageKeyStore([FlutterSecureStorage? storage])
    : _storage = storage ?? const FlutterSecureStorage();

  static const _name = 'db.key';
  final FlutterSecureStorage _storage;

  @override
  Future<String?> read() => _storage.read(key: _name);

  @override
  Future<void> write(String hexKey) =>
      _storage.write(key: _name, value: hexKey);
}

/// Returns the database key as 64 hex characters (32 random bytes, spec §8),
/// creating and storing it on first use.
Future<String> loadOrCreateDatabaseKey(
  DatabaseKeyStore store, {
  Random? random,
}) async {
  final existing = await store.read();
  if (existing != null && _isHexKey(existing)) return existing;
  final rng = random ?? Random.secure();
  final hex = List.generate(
    32,
    (_) => rng.nextInt(256).toRadixString(16).padLeft(2, '0'),
  ).join();
  await store.write(hex);
  return hex;
}

bool _isHexKey(String s) => RegExp(r'^[0-9a-f]{64}$').hasMatch(s);

/// Applies the SQLCipher raw key to a freshly opened connection and checks
/// that the library really is SQLCipher, so the app never falls back to a
/// plain SQLite file silently.
void applyCipherKey(Database db, String hexKey) {
  if (!_isHexKey(hexKey)) {
    throw ArgumentError('The database key must be 64 lowercase hex chars');
  }
  final version = db.select('PRAGMA cipher_version');
  if (version.isEmpty || '${version.first.values.first}'.isEmpty) {
    throw StateError('SQLite was loaded without SQLCipher; refusing to open');
  }
  db.execute("PRAGMA key = \"x'$hexKey'\"");
  // Fails with "file is not a database" when the key is wrong.
  db.select('SELECT count(*) FROM sqlite_master');
}

/// A query executor for the encrypted database [file], on a background
/// isolate.
QueryExecutor encryptedExecutor(File file, String hexKey) =>
    NativeDatabase.createInBackground(
      file,
      setup: (db) => applyCipherKey(db, hexKey),
    );

/// Opens the app database at [file] with the key from [keys].
Future<AppDatabase> openEncryptedDatabase(
  File file, {
  DatabaseKeyStore? keys,
}) async {
  final key = await loadOrCreateDatabaseKey(keys ?? SecureStorageKeyStore());
  return AppDatabase(encryptedExecutor(file, key));
}
