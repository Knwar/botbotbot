import 'package:drift/drift.dart';

import '../db/app_database.dart';
import '../remote/companion_gateway.dart';

/// Servers, bots and sessions.
class ServersRepository {
  ServersRepository(this._db);

  final AppDatabase _db;

  Stream<Server?> watchServer(String id) => (_db.select(
    _db.servers,
  )..where((s) => s.id.equals(id))).watchSingleOrNull();

  Future<Server?> server(String id) => (_db.select(
    _db.servers,
  )..where((s) => s.id.equals(id))).getSingleOrNull();

  Future<void> addServer(String id, String baseUrl) => _db
      .into(_db.servers)
      .insertOnConflictUpdate(
        ServersCompanion.insert(id: id, baseUrl: baseUrl),
      );

  /// Reconcile step 1: store what `/capabilities` reported.
  Future<void> applyCapabilities(String serverId, CapabilitiesDto c) =>
      (_db.update(_db.servers)..where((s) => s.id.equals(serverId))).write(
        ServersCompanion(
          apiVersion: Value(c.apiVersion),
          companionVersion: Value(c.companionVersion),
          chatTransport: Value(c.chatTransport),
          ntfyUrl: Value(c.ntfyUrl),
        ),
      );

  Stream<List<Bot>> watchBots(String serverId) =>
      (_db.select(_db.bots)..where((b) => b.serverId.equals(serverId))).watch();

  Future<List<Bot>> bots(String serverId) =>
      (_db.select(_db.bots)..where((b) => b.serverId.equals(serverId))).get();

  Future<Session?> mainSession(String botId) =>
      (_db.select(_db.sessions)
            ..where((s) => s.botId.equals(botId) & s.isMain.equals(true))
            ..limit(1))
          .getSingleOrNull();

  Future<void> upsertBot(Bot bot) =>
      _db.into(_db.bots).insertOnConflictUpdate(bot);

  Stream<Session?> watchMainSession(String botId) =>
      (_db.select(_db.sessions)
            ..where((s) => s.botId.equals(botId) & s.isMain.equals(true))
            ..limit(1))
          .watchSingleOrNull();

  Future<void> upsertSession(Session session) =>
      _db.into(_db.sessions).insertOnConflictUpdate(session);
}
