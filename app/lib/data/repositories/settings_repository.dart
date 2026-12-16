import '../db/app_database.dart';

class SettingsRepository {
  SettingsRepository(this._db);

  final AppDatabase _db;

  Future<String?> read(String key) async => (await (_db.select(
    _db.settings,
  )..where((s) => s.key.equals(key))).getSingleOrNull())?.value;

  Future<void> write(String key, String value) => _db
      .into(_db.settings)
      .insertOnConflictUpdate(SettingsCompanion.insert(key: key, value: value));

  Future<void> delete(String key) =>
      (_db.delete(_db.settings)..where((s) => s.key.equals(key))).go();

  Stream<String?> watch(String key) => (_db.select(
    _db.settings,
  )..where((s) => s.key.equals(key))).watchSingleOrNull().map((s) => s?.value);

  /// The `/events` resume point for [serverId] (`events.lastSeq`, spec §8).
  static String lastSeqKey(String serverId) => 'events.lastSeq.$serverId';

  Future<int?> lastSeq(String serverId) async =>
      int.tryParse(await read(lastSeqKey(serverId)) ?? '');

  Future<void> setLastSeq(String serverId, int seq) =>
      write(lastSeqKey(serverId), '$seq');

  Future<void> clearLastSeq(String serverId) => delete(lastSeqKey(serverId));

  /// The newest bot message stored from [serverId] (`GET /messages?after=`).
  static String messagesAfterKey(String serverId) => 'messages.after.$serverId';

  Future<int> messagesAfter(String serverId) async =>
      int.tryParse(await read(messagesAfterKey(serverId)) ?? '') ?? 0;

  Future<void> setMessagesAfter(String serverId, int id) =>
      write(messagesAfterKey(serverId), '$id');
}
