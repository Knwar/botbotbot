import 'package:botbotbot/core/auth/device_token_store.dart';
import 'package:botbotbot/core/network/backoff.dart';
import 'package:botbotbot/core/network/interceptors.dart';
import 'package:botbotbot/core/sse/background_stream_guard.dart';
import 'package:botbotbot/data/db/app_database.dart';
import 'package:botbotbot/data/remote/dio_companion_gateway.dart';
import 'package:botbotbot/data/sync/outbox.dart';
import 'package:botbotbot/data/sync/sync_engine.dart';
import 'package:dio/dio.dart';
import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import 'fixtures.dart';
import 'mock_companion.dart';

const harnessServerId = 'mock';

/// The real stack against a [MockCompanion]: real dio (interceptors, retry,
/// SSE client), [DioCompanionGateway], repositories and [SyncEngine] over an
/// in-memory Drift database.
class Harness {
  Harness._(
    this.mock,
    this.db,
    this.dio,
    this.gateway,
    this.engine,
    this.guard,
  );

  final MockCompanion mock;
  final AppDatabase db;
  final Dio dio;
  final DioCompanionGateway gateway;
  final SyncEngine engine;

  /// Holds the gateway's streams; call `guard.handle` to fake lifecycle changes.
  final BackgroundStreamGuard guard;

  static Future<Harness> start({Fixtures? fixtures}) async {
    final mock = MockCompanion(fixtures ?? Fixtures.fromEnvironment());
    await mock.start();
    // ignore: invalid_use_of_visible_for_testing_member
    FlutterSecureStorage.setMockInitialValues({
      DeviceTokenStore.key: mock.token,
    });
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
    final db = AppDatabase(NativeDatabase.memory());
    final backoff = Backoff(
      base: const Duration(milliseconds: 20),
      cap: const Duration(milliseconds: 200),
    );
    final dio = createCompanionDio(
      baseUrl: mock.baseUrl,
      tokens: DeviceTokenStore(),
      retryBackoff: backoff,
    );
    final guard = BackgroundStreamGuard();
    final gateway = DioCompanionGateway(
      dio,
      sseBackoff: backoff,
      streamGuard: guard,
    );
    final engine = SyncEngine(
      db: db,
      gateway: gateway,
      serverId: harnessServerId,
      policy: const RetryPolicy(base: Duration(milliseconds: 20)),
    );
    await engine.servers.addServer(harnessServerId, mock.baseUrl);
    return Harness._(mock, db, dio, gateway, engine, guard);
  }

  /// Polls [check] until true, or fails after [timeout].
  static Future<void> until(
    Future<bool> Function() check, {
    Duration timeout = const Duration(seconds: 10),
    String? reason,
  }) async {
    final end = DateTime.now().add(timeout);
    while (!await check()) {
      if (DateTime.now().isAfter(end)) {
        throw StateError('Timed out waiting for ${reason ?? 'condition'}');
      }
      await Future<void>.delayed(const Duration(milliseconds: 20));
    }
  }

  Future<void> dispose() async {
    await engine.disconnect();
    await mock.close();
    dio.close(force: true);
    await db.close();
  }
}
