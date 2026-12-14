import 'dart:math';

import 'package:botbotbot/core/auth/device_token_store.dart';
import 'package:botbotbot/core/network/backoff.dart';
import 'package:botbotbot/core/network/failure.dart';
import 'package:botbotbot/core/network/interceptors.dart';
import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/fake_adapter.dart';

void main() {
  late List<Duration> slept;
  late Map<String, String> secure;

  setUp(() {
    slept = [];
    secure = {DeviceTokenStore.key: 'bbb_token1'};
    FlutterSecureStorage.setMockInitialValues(secure);
  });

  Dio build(FakeAdapter adapter) => createCompanionDio(
    baseUrl: 'https://companion.test',
    tokens: DeviceTokenStore(),
    adapter: adapter,
    retryBackoff: Backoff(
      base: const Duration(milliseconds: 400),
      cap: const Duration(seconds: 8),
      random: Random(1),
    ),
    sleep: (d) async => slept.add(d),
  );

  /// Fails the first [failures] requests with [fail], then answers 200.
  FakeAdapter failingThenOk(
    int failures, [
    ResponseBody Function(RequestOptions)? fail,
  ]) => FakeAdapter(
    (o, i) => i < failures
        ? (fail?.call(o) ?? jsonBody(503, {'code': 'upstream_down'}))
        : jsonBody(200, {'ok': true}),
  );

  Future<Object?> send(Dio dio, String method, String path, {Options? o}) => dio
      .request<Object?>(
        path,
        data: method == 'GET' || method == 'HEAD' ? null : {'x': 1},
        options: (o ?? Options()).copyWith(method: method),
      )
      .then<Object?>((r) => r.statusCode, onError: (Object e) => e);

  group('retry only idempotent calls', () {
    for (final method in ['GET', 'HEAD', 'PUT']) {
      test('$method is retried on a 503 without Retry-After', () async {
        final adapter = failingThenOk(2);
        expect(await send(build(adapter), method, '/x'), 200);
        expect(adapter.requests, hasLength(3));
        expect(slept, hasLength(2));
      });
    }

    for (final method in ['POST', 'PATCH', 'DELETE']) {
      test('$method without an Idempotency-Key is never retried', () async {
        final adapter = failingThenOk(2);
        final result = await send(build(adapter), method, '/inbox/1/resolve');
        expect(Failure.from(result!), isA<ServerUnavailable>());
        expect(adapter.requests, hasLength(1));
        expect(slept, isEmpty);
      });
    }

    test('a POST with an Idempotency-Key (from the outbox row) is retried '
        'with the same key', () async {
      final adapter = failingThenOk(2);
      final result = await send(
        build(adapter),
        'POST',
        '/inbox/1/resolve',
        o: Options(extra: {NetExtra.idempotencyKey: 'outbox-17'}),
      );
      expect(result, 200);
      expect(adapter.sentHeaders.map((h) => h[NetHeaders.idempotencyKey]), [
        'outbox-17',
        'outbox-17',
        'outbox-17',
      ]);
    });

    test('run creation gets a key and is retried with it', () async {
      final adapter = failingThenOk(1, throwConnectionError);
      final result = await send(
        build(adapter),
        'POST',
        '/bots/b1/hermes/v1/runs',
      );
      expect(result, 200);
      final keys = adapter.sentHeaders
          .map((h) => h[NetHeaders.idempotencyKey])
          .toList();
      expect(keys, hasLength(2));
      expect(keys.first, isA<String>());
      expect(keys.toSet(), hasLength(1));
    });

    test('run creation uses the outbox key when given', () async {
      final adapter = failingThenOk(0);
      await send(
        build(adapter),
        'POST',
        '/bots/b1/hermes/v1/runs',
        o: Options(extra: {NetExtra.idempotencyKey: 'outbox-run-3'}),
      );
      expect(
        adapter.sentHeaders.single[NetHeaders.idempotencyKey],
        'outbox-run-3',
      );
    });

    test('a run sub-route is not run creation', () async {
      final adapter = failingThenOk(1);
      await send(build(adapter), 'POST', '/bots/b1/hermes/v1/runs/r1/stop');
      expect(adapter.sentHeaders.single[NetHeaders.idempotencyKey], isNull);
      expect(adapter.requests, hasLength(1));
    });

    test('connection errors and 502/504 are retried', () async {
      final adapter = FakeAdapter(
        (o, i) => switch (i) {
          0 => throw connectionError(o),
          1 => jsonBody(502),
          2 => jsonBody(504),
          _ => jsonBody(200, {}),
        },
      );
      expect(await send(build(adapter), 'GET', '/inbox'), 200);
      expect(adapter.requests, hasLength(4));
    });

    test('Busy (429, or 503 with Retry-After) is not retried here', () async {
      for (final busy in [
        jsonBody(429),
        jsonBody(
          503,
          {'code': 'hermes_busy'},
          {
            'retry-after': ['2'],
          },
        ),
      ]) {
        final adapter = FakeAdapter((_, _) => busy);
        final result = await send(build(adapter), 'GET', '/inbox');
        expect(Failure.from(result!), isA<Busy>());
        expect(adapter.requests, hasLength(1));
      }
    });

    test('other 4xx are not retried', () async {
      final adapter = FakeAdapter((_, _) => jsonBody(404));
      await send(build(adapter), 'GET', '/x');
      expect(adapter.requests, hasLength(1));
    });

    test('gives up after 3 retries and returns the failure', () async {
      final adapter = failingThenOk(99);
      final result = await send(build(adapter), 'GET', '/x');
      expect(Failure.from(result!), isA<ServerUnavailable>());
      expect(adapter.requests, hasLength(4));
    });

    test('noRetry opts out', () async {
      final adapter = failingThenOk(2);
      await send(
        build(adapter),
        'GET',
        '/x',
        o: Options(extra: {NetExtra.noRetry: true}),
      );
      expect(adapter.requests, hasLength(1));
    });

    test('the correlation ID is kept across retries', () async {
      final adapter = failingThenOk(2);
      await send(build(adapter), 'GET', '/x');
      final ids = adapter.sentHeaders.map((h) => h[NetHeaders.correlationId]);
      expect(ids.toSet(), hasLength(1));
      expect(ids.first, matches(RegExp(r'^[0-9a-f-]{36}$')));
    });
  });

  group('backoff', () {
    test('exponential with full jitter, capped', () {
      final b = Backoff(
        base: const Duration(milliseconds: 400),
        cap: const Duration(seconds: 8),
        random: Random(7),
      );
      expect(
        [for (var i = 0; i < 7; i++) b.ceiling(i).inMilliseconds],
        [400, 800, 1600, 3200, 6400, 8000, 8000],
      );
      for (var attempt = 0; attempt < 10; attempt++) {
        for (var n = 0; n < 50; n++) {
          final d = b.delay(attempt);
          expect(d, lessThanOrEqualTo(b.ceiling(attempt)));
          expect(d, greaterThanOrEqualTo(Duration.zero));
        }
      }
    });

    test('retry waits grow with the attempt', () async {
      final adapter = failingThenOk(3);
      await send(build(adapter), 'GET', '/x');
      final ceilings = Backoff(
        base: const Duration(milliseconds: 400),
        cap: const Duration(seconds: 8),
      );
      expect(slept, hasLength(3));
      for (var i = 0; i < 3; i++) {
        expect(slept[i], lessThanOrEqualTo(ceilings.ceiling(i)));
      }
    });
  });

  group('auth', () {
    test('sends the token from secure storage', () async {
      final adapter = failingThenOk(0);
      await send(build(adapter), 'GET', '/bots');
      expect(
        adapter.sentHeaders.single[NetHeaders.authorization],
        'Bearer bbb_token1',
      );
    });

    test(
      'reads it on every request (rotation and clearing apply at once)',
      () async {
        final adapter = failingThenOk(0);
        final dio = build(adapter);
        await send(dio, 'GET', '/bots');
        await DeviceTokenStore().write('bbb_token2');
        await send(dio, 'GET', '/bots');
        await DeviceTokenStore().clear();
        await send(dio, 'GET', '/bots');
        expect(adapter.sentHeaders.map((h) => h[NetHeaders.authorization]), [
          'Bearer bbb_token1',
          'Bearer bbb_token2',
          null,
        ]);
      },
    );

    test('skipAuth sends no token (pairing)', () async {
      final adapter = failingThenOk(0);
      await send(
        build(adapter),
        'POST',
        '/pair',
        o: Options(extra: {NetExtra.skipAuth: true}),
      );
      expect(adapter.sentHeaders.single[NetHeaders.authorization], isNull);
    });
  });
}

ResponseBody throwConnectionError(RequestOptions o) => throw connectionError(o);
