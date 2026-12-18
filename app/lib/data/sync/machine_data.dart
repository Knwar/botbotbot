import 'package:drift/drift.dart';

import '../db/app_database.dart';
import '../repositories/settings_repository.dart';

/// The setting naming the machine whose bots, chats, runs and inbox the
/// database holds.
const dataMachineKey = 'data.machine';

/// Makes the database hold [url]'s data. Bots and chats are stored by their
/// ids on the machine, and every machine has a `default` bot, so another
/// machine's rows would be read as this one's. On a change of machine they
/// are cleared (app settings stay) and that machine's cursors reset, so its
/// chats, messages and inbox load afresh. Messages still in the outbox for
/// the previous machine are dropped with them.
Future<void> adoptMachine(AppDatabase db, String url) async {
  final settings = SettingsRepository(db);
  final current = await settings.read(dataMachineKey);
  if (current == url) return;
  await db.transaction(() async {
    if (current != null) {
      for (final table in <TableInfo<Table, Object?>>[
        db.runSteps,
        db.runs,
        db.messages,
        db.sessions,
        db.bots,
        db.inboxItems,
        db.outbox,
      ]) {
        await db.delete<Table, Object?>(table).go();
      }
      await settings.clearLastSeq(url);
      await settings.delete(SettingsRepository.messagesAfterKey(url));
    }
    await settings.write(dataMachineKey, url);
  });
}

/// Hands the database from one machine's sync engine to the next: the
/// previous engine stops before [adoptMachine] clears its rows, so nothing
/// of the previous machine is written after.
class MachineDataGate {
  MachineDataGate(this._db);

  final AppDatabase _db;
  Future<void> _last = Future.value();

  /// An engine is stopping; the next [adopt] waits for it.
  void stopping(Future<void> disconnect) => _last = _chain(() => disconnect);

  /// The database holds [url]'s data once this completes.
  Future<void> adopt(String url) =>
      _last = _chain(() => adoptMachine(_db, url));

  Future<void> _chain(Future<void> Function() next) =>
      _last.then((_) => next()).onError<Object>((_, _) {});
}
