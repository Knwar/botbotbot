import 'package:drift/drift.dart';

import 'app_database.steps.dart';
import 'tables.dart';

part 'app_database.g.dart';

/// The app's local store (spec §8). Opened encrypted by [openEncryptedDatabase]
/// in `open.dart`; tests pass an in-memory executor.
@DriftDatabase(
  tables: [
    Servers,
    Bots,
    Sessions,
    Messages,
    Runs,
    RunSteps,
    InboxItems,
    Outbox,
    Settings,
    QueuedMessages,
  ],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase(super.e);

  /// Bump with every schema change, then run
  /// `dart run drift_dev make-migrations` to dump the new schema, generate the
  /// step helpers (`app_database.steps.dart`) and the migration test scaffold.
  @override
  int get schemaVersion => 4;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) => m.createAll(),
    onUpgrade: stepByStep(
      // v2: inbox items remember the session and prompt they were raised in.
      from1To2: (m, schema) async {
        await m.addColumn(schema.inboxItems, schema.inboxItems.sessionId);
        await m.addColumn(schema.inboxItems, schema.inboxItems.promptId);
      },
      // v3: side chats can be pinned and archived; messages can be queued.
      from2To3: (m, schema) async {
        await m.addColumn(schema.sessions, schema.sessions.pinned);
        await m.addColumn(schema.sessions, schema.sessions.archived);
        await m.addColumn(schema.sessions, schema.sessions.lastActive);
        await m.createTable(schema.queuedMessages);
      },
      // v4: messages (sent and queued) carry attachments.
      from3To4: (m, schema) async {
        await m.addColumn(schema.messages, schema.messages.attachments);
        await m.addColumn(
          schema.queuedMessages,
          schema.queuedMessages.attachments,
        );
      },
    ),
  );
}
