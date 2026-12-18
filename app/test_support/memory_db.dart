import 'package:botbotbot/data/db/app_database.dart';
import 'package:botbotbot/data/providers.dart';
import 'package:drift/native.dart';

/// An empty in-memory app database, closed with its container.
final memoryDatabaseOverride = appDatabaseProvider.overrideWith((ref) {
  final db = AppDatabase(NativeDatabase.memory());
  ref.onDispose(db.close);
  return db;
});
