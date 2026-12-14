import 'dart:io';
import 'dart:math';

import 'package:botbotbot/data/db/app_database.dart';
import 'package:botbotbot/data/db/open.dart';
import 'package:drift/drift.dart';
import 'package:drift_dev/api/migrations_native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqlite3/sqlite3.dart' show sqlite3;

import 'drift/app_database/generated/schema.dart';

class MemoryKeyStore implements DatabaseKeyStore {
  String? value;
  @override
  Future<String?> read() async => value;
  @override
  Future<void> write(String hexKey) async => value = hexKey;
}

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  group('schema (drift schema tests)', () {
    late SchemaVerifier verifier;
    setUpAll(() => verifier = SchemaVerifier(GeneratedHelper()));

    test('a new database matches the v1 schema dump', () async {
      final connection = await verifier.startAt(1);
      final db = AppDatabase(connection);
      await verifier.migrateAndValidate(db, 1);
      await db.close();
    });

    test('every dumped version up to the current one is validated', () async {
      // Grows as schemaVersion grows: each version N must migrate from N-1
      // and match drift_schemas/app_database/drift_schema_vN.json.
      final db0 = AppDatabase(await verifier.startAt(1));
      expect(db0.schemaVersion, GeneratedHelper.versions.last);
      await db0.close();
      for (final to in GeneratedHelper.versions.skip(1)) {
        final db = AppDatabase(await verifier.startAt(to - 1));
        await verifier.migrateAndValidate(db, to);
        await db.close();
      }
    });
  });

  group('SQLCipher', () {
    late Directory dir;
    setUp(() {
      dir = Directory(
        '${Directory.current.path}/.dart_tool/test_tmp/db_${Random().nextInt(1 << 30)}',
      )..createSync(recursive: true);
    });
    tearDown(() => dir.deleteSync(recursive: true));

    Future<void> writeServer(File file, String key) async {
      final db = AppDatabase(encryptedExecutor(file, key));
      await db
          .into(db.servers)
          .insert(
            ServersCompanion.insert(
              id: 's1',
              baseUrl: 'https://companion.secret-tailnet.ts.net',
            ),
          );
      await db.close();
    }

    test('the key is 32 random bytes, created once and kept', () async {
      final store = MemoryKeyStore();
      final key = await loadOrCreateDatabaseKey(store);
      expect(key, matches(RegExp(r'^[0-9a-f]{64}$')));
      expect(await loadOrCreateDatabaseKey(store), key);
    });

    test('the file on disk is encrypted and opens only with its key', () async {
      final file = File('${dir.path}/app.db');
      final key = await loadOrCreateDatabaseKey(MemoryKeyStore());
      await writeServer(file, key);

      final bytes = file.readAsBytesSync();
      expect(bytes, isNotEmpty);
      // A plain SQLite file starts with this header; an encrypted one does not.
      expect(String.fromCharCodes(bytes.take(15)), isNot('SQLite format 3'));
      expect(String.fromCharCodes(bytes).contains('secret-tailnet'), isFalse);

      final reopened = AppDatabase(encryptedExecutor(file, key));
      final servers = await reopened.select(reopened.servers).get();
      expect(servers.single.baseUrl, 'https://companion.secret-tailnet.ts.net');
      await reopened.close();

      final wrong = AppDatabase(
        encryptedExecutor(
          file,
          await loadOrCreateDatabaseKey(MemoryKeyStore()),
        ),
      );
      await expectLater(wrong.select(wrong.servers).get(), throwsA(anything));
      await wrong.close();
    });

    test('a malformed key is refused', () {
      final db = sqlite3.openInMemory();
      expect(() => applyCipherKey(db, 'not-hex'), throwsArgumentError);
      db.close();
    });
  });
}
