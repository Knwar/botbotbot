import 'package:drift/drift.dart';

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
  int get schemaVersion => 1;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) => m.createAll(),
    onUpgrade: (m, from, to) async {
      // Versioned steps go here as the schema grows (from 1 to 2, ...), using
      // the generated `stepByStep` helper. v1 has nothing to upgrade from.
      throw StateError('No migration from schema $from to $to');
    },
  );
}
