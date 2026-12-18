// dart format width=80
// ignore_for_file: unused_local_variable, unused_import
import 'package:drift/drift.dart' hide isNull;
import 'package:drift_dev/api/migrations_native.dart';
import 'package:botbotbot/data/db/app_database.dart';
import 'package:flutter_test/flutter_test.dart';

import 'generated/schema.dart';

import 'generated/schema_v1.dart' as v1;
import 'generated/schema_v2.dart' as v2;
import 'generated/schema_v3.dart' as v3;
import 'generated/schema_v4.dart' as v4;

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  late SchemaVerifier verifier;

  setUpAll(() {
    verifier = SchemaVerifier(GeneratedHelper());
  });

  group('simple database migrations', () {
    // These simple tests verify all possible schema updates with a simple (no
    // data) migration. This is a quick way to ensure that written database
    // migrations properly alter the schema.
    const versions = GeneratedHelper.versions;
    for (final (i, fromVersion) in versions.indexed) {
      group('from $fromVersion', () {
        for (final toVersion in versions.skip(i + 1)) {
          test('to $toVersion', () async {
            final schema = await verifier.schemaAt(fromVersion);
            final db = AppDatabase(schema.newConnection());
            await verifier.migrateAndValidate(db, toVersion);
            await db.close();
          });
        }
      });
    }
  });

  test('migration from v1 to v2 keeps inbox items; sessionId and promptId '
      'start empty', () async {
    final oldInbox = <v1.InboxItemsData>[
      const v1.InboxItemsData(
        id: 'i1',
        botId: 'default',
        runId: 'r1',
        kind: 'approval',
        summary: 'rm -rf build/',
        payload: '{}',
        risk: 'low',
        status: 'pending',
        answerable: 1,
        notifiedLocally: 0,
      ),
    ];

    await verifier.testWithDataIntegrity(
      oldVersion: 1,
      newVersion: 2,
      createOld: v1.DatabaseAtV1.new,
      createNew: v2.DatabaseAtV2.new,
      openTestedDatabase: AppDatabase.new,
      createItems: (batch, oldDb) {
        batch.insertAll(oldDb.inboxItems, oldInbox);
      },
      validateItems: (newDb) async {
        final rows = await newDb.select(newDb.inboxItems).get();
        expect(rows, hasLength(1));
        expect(rows.single.id, 'i1');
        expect(rows.single.runId, 'r1');
        expect(rows.single.summary, 'rm -rf build/');
        expect(rows.single.sessionId, isNull);
        expect(rows.single.promptId, isNull);
      },
    );
  });

  test('migration from v2 to v3 keeps sessions, unpinned and unarchived, '
      'with an empty queue', () async {
    await verifier.testWithDataIntegrity(
      oldVersion: 2,
      newVersion: 3,
      createOld: v2.DatabaseAtV2.new,
      createNew: v3.DatabaseAtV3.new,
      openTestedDatabase: AppDatabase.new,
      createItems: (batch, oldDb) {
        batch.insertAll(oldDb.sessions, const [
          v2.SessionsData(id: 's1', botId: 'scout', title: 'Ideas', isMain: 0),
        ]);
      },
      validateItems: (newDb) async {
        final s = (await newDb.select(newDb.sessions).get()).single;
        expect(s.id, 's1');
        expect(s.title, 'Ideas');
        expect(s.pinned, 0);
        expect(s.archived, 0);
        expect(s.lastActive, isNull);
        expect(await newDb.select(newDb.queuedMessages).get(), isEmpty);
      },
    );
  });

  test('migration from v3 to v4 keeps messages and queued ones, without '
      'attachments', () async {
    await verifier.testWithDataIntegrity(
      oldVersion: 3,
      newVersion: 4,
      createOld: v3.DatabaseAtV3.new,
      createNew: v4.DatabaseAtV4.new,
      openTestedDatabase: AppDatabase.new,
      createItems: (batch, oldDb) {
        batch.insertAll(oldDb.messages, const [
          v3.MessagesData(
            id: 'm1',
            sessionId: 's1',
            role: 'user',
            content: 'hello',
            status: 'sent',
            createdAt: 1765000000,
          ),
        ]);
        batch.insertAll(oldDb.queuedMessages, const [
          v3.QueuedMessagesData(
            id: 1,
            serverId: 'srv',
            botId: 'default',
            sessionId: 's1',
            content: 'later',
            createdAt: 1765000001,
          ),
        ]);
      },
      validateItems: (newDb) async {
        final m = (await newDb.select(newDb.messages).get()).single;
        expect(m.content, 'hello');
        expect(m.attachments, isNull);
        final q = (await newDb.select(newDb.queuedMessages).get()).single;
        expect(q.content, 'later');
        expect(q.attachments, isNull);
      },
    );
  });
}
