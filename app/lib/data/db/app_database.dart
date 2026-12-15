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
  ],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase(super.e);

  /// Bump with every schema change, then run
  /// `dart run drift_dev make-migrations` to dump the new schema, generate the
  /// step helpers (`app_database.steps.dart`) and the migration test scaffold.
  @override
  int get schemaVersion => 2;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) => m.createAll(),
    onUpgrade: stepByStep(
      // v2: inbox items remember the session and prompt they were raised in.
      from1To2: (m, schema) async {
        await m.addColumn(schema.inboxItems, schema.inboxItems.sessionId);
        await m.addColumn(schema.inboxItems, schema.inboxItems.promptId);
      },
    ),
  );
}
