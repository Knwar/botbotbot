import 'dart:io' show HttpDate;

import 'package:botbotbot/core/auth/device_token_store.dart';
import 'package:botbotbot/core/network/failure.dart';
import 'package:botbotbot/core/network/interceptors.dart';
import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/fake_adapter.dart';

final now = DateTime.utc(2026, 12, 14, 12);

Failure map(
  int status, {
  Map<String, Object?>? body,
  Map<String, List<String>> headers = const {},
}) => failureFromResponse(
  statusCode: status,
  headers: Headers.fromMap(headers),
  body: body,
  now: now,
);

void main() {
  group('Busy: 429 and 503 with Retry-After', () {
    test('429 with Retry-After seconds', () {
      final f = map(
        429,
        body: {'code': 'rate_limited'},
        headers: {
          'retry-after': ['12'],
        },
      );
      expect(f, isA<Busy>());
      expect((f as Busy).retryAfter, const Duration(seconds: 12));
      expect(f.code, 'rate_limited');
    });

    test('429 without Retry-After is still Busy', () {
      final f = map(429);
      expect(f, isA<Busy>());
      expect((f as Busy).retryAfter, isNull);
    });

    test('503 hermes_busy with Retry-After seconds', () {
      final f = map(
        503,
        body: {'code': 'hermes_busy', 'correlationId': 'c-1'},
        headers: {
          'retry-after': ['5'],
        },
      );
      expect(f, isA<Busy>());
      expect((f as Busy).retryAfter, const Duration(seconds: 5));
      expect(f.code, 'hermes_busy');
      expect(f.correlationId, 'c-1');
    });

    test('503 hermes_unavailable with an HTTP-date Retry-After', () {
      final f = map(
        503,
        body: {'code': 'hermes_unavailable'},
        headers: {
          'retry-after': [HttpDate.format(now.add(const Duration(minutes: 2)))],
        },
      );
      expect(f, isA<Busy>());
      expect((f as Busy).retryAfter, const Duration(minutes: 2));
    });

    test('503 with retryAfter only in the problem body', () {
      final f = map(503, body: {'code': 'hermes_busy', 'retryAfter': 3});
      expect((f as Busy).retryAfter, const Duration(seconds: 3));
    });

    test('a Retry-After date in the past waits zero', () {
      expect(
        parseRetryAfter(
          HttpDate.format(now.subtract(const Duration(hours: 1))),
          now,
        ),
        Duration.zero,
      );
      expect(parseRetryAfter('soon', now), isNull);
      expect(parseRetryAfter('-1', now), isNull);
    });
  });

  group('ServerUnavailable', () {
    test('503 without Retry-After', () {
      expect(map(503), isA<ServerUnavailable>());
      expect(
        map(
          503,
          headers: {
            'retry-after': ['garbage'],
          },
        ),
        isA<ServerUnavailable>(),
      );
    });

    test('502 and 504', () {
      expect(map(502), isA<ServerUnavailable>());
      expect(map(504), isA<ServerUnavailable>());
    });
  });

  group('problem codes', () {
    test('401 device_revoked is Revoked; any other 401 is Unauthorized', () {
      expect(map(401, body: {'code': 'device_revoked'}), isA<Revoked>());
      expect(map(401, body: {'code': 'unauthorized'}), isA<Unauthorized>());
      expect(map(401), isA<Unauthorized>());
    });

    test('409, 410, 422', () {
      expect(
        map(409, body: {'code': 'already_resolved'}),
        isA<AlreadyResolved>(),
      );
      expect(map(410, body: {'code': 'expired'}), isA<Expired>());
      expect(map(422, body: {'code': 'unanswerable'}), isA<Unanswerable>());
    });

    test('incompatible server', () {
      expect(map(426), isA<IncompatibleServer>());
      expect(
        map(400, body: {'code': 'unsupported_api_version'}),
        isA<IncompatibleServer>(),
      );
    });

    test('anything else is Unknown, with its status', () {
      final f = map(418, body: {'code': 'teapot'});
      expect(f, isA<Unknown>());
      expect((f as Unknown).statusCode, 418);
    });
  });

  group('through dio', () {
    late Dio dio;
    late FakeAdapter adapter;

    Dio build(FakeAdapter a) => createCompanionDio(
      baseUrl: 'https://companion.test',
      tokens: DeviceTokenStore(),
      adapter: a,
      sleep: (_) async {},
    );

    setUp(() => FlutterSecureStorage.setMockInitialValues({}));

    test('a 429 reaches the caller as Busy in DioException.error', () async {
      adapter = FakeAdapter(
        (_, _) => jsonBody(
          429,
          {'code': 'rate_limited'},
          {
            'retry-after': ['30'],
          },
        ),
      );
      dio = build(adapter);
      final error = await dio
          .get<void>('/inbox')
          .then<Object?>((_) => null, onError: (Object e) => e);
      expect(error, isA<DioException>());
      final failure = (error! as DioException).error;
      expect(failure, isA<Busy>());
      expect((failure! as Busy).retryAfter, const Duration(seconds: 30));
      expect(Failure.from(error), same(failure));
    });

    test('no connection is Offline', () async {
      adapter = FakeAdapter((o, _) => throw connectionError(o));
      dio = build(adapter);
      final error = await dio
          .post<void>('/inbox/1/resolve')
          .then<Object?>((_) => null, onError: (Object e) => e);
      expect(Failure.from(error!), isA<Offline>());
    });

    test('a non-dio error is Unknown', () {
      expect(Failure.from(StateError('x')), isA<Unknown>());
    });
  });
}
