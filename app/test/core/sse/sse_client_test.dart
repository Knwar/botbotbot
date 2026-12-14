import 'dart:async';
import 'dart:math';

import 'package:botbotbot/core/auth/device_token_store.dart';
import 'package:botbotbot/core/network/backoff.dart';
import 'package:botbotbot/core/network/failure.dart';
import 'package:botbotbot/core/network/interceptors.dart';
import 'package:botbotbot/core/sse/background_stream_guard.dart';
import 'package:botbotbot/core/sse/sse_client.dart';
import 'package:botbotbot/core/sse/sse_parser.dart';
import 'package:dio/dio.dart';
import 'package:fake_async/fake_async.dart';
import 'package:flutter/widgets.dart' show AppLifecycleState;
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/fake_adapter.dart';

/// Runs [body] against an SseClient on `/events`, in fake time. Each request
/// gets the next response from [responses] (an [SseBody] or a ResponseBody).
void withClient(
  List<Object> responses,
  void Function(
    FakeAsync async,
    SseClient client,
    FakeAdapter adapter,
    List<SseEvent> events,
    List<Object> errors,
    void Function() expectDone,
  )
  body, {
  String? lastEventId,
}) {
  fakeAsync((async) {
    FlutterSecureStorage.setMockInitialValues({DeviceTokenStore.key: 'bbb_t'});
    final adapter = FakeAdapter((o, i) {
      final r = responses[i];
      return switch (r) {
        final SseBody b => b.response,
        final ResponseBody Function() make => make(),
        _ => throw StateError('bad response $r'),
      };
    });
    final dio = createCompanionDio(
      baseUrl: 'https://companion.test',
      tokens: DeviceTokenStore(),
      adapter: adapter,
    );
    final client = SseClient(
      dio: dio,
      path: '/events',
      lastEventId: lastEventId,
      backoff: Backoff(
        base: const Duration(seconds: 1),
        cap: const Duration(seconds: 30),
        random: Random(3),
      ),
    );
    final events = <SseEvent>[];
    final errors = <Object>[];
    var done = false;
    client.events.listen(
      events.add,
      onError: errors.add,
      onDone: () => done = true,
    );
    async.elapse(Duration.zero);
    body(async, client, adapter, events, errors, () => expect(done, isTrue));
    unawaited(client.close());
    async.elapse(Duration.zero);
  });
}

String? lastIdSent(FakeAdapter a, int i) =>
    a.sentHeaders[i]['Last-Event-ID'] as String?;

void main() {
  test('streams events, with auth and SSE headers', () {
    final b = SseBody();
    withClient([b], (async, client, adapter, events, errors, _) {
      expect(adapter.requests, hasLength(1));
      final h = adapter.sentHeaders.single;
      expect(h['Accept'], 'text/event-stream');
      expect(h[NetHeaders.authorization], 'Bearer bbb_t');
      expect(lastIdSent(adapter, 0), isNull);
      expect(client.state, SseConnectionState.open);

      b.send('id: 1\nevent: inbox.created\ndata: {"id":"i1"}\n\n: ping\n\n');
      b.send('id: 2\ndata: line1\ndata: line2\n\n');
      async.elapse(Duration.zero);
      expect(events, const [
        SseEvent(event: 'inbox.created', data: '{"id":"i1"}', id: '1'),
        SseEvent(data: 'line1\nline2', id: '2'),
      ]);
      expect(client.lastEventId, '2');
      expect(errors, isEmpty);
    });
  });

  test('resumes with Last-Event-ID after the connection drops', () {
    final b0 = SseBody();
    final b1 = SseBody();
    withClient([b0, b1], lastEventId: '40', (
      async,
      client,
      adapter,
      events,
      errors,
      _,
    ) {
      expect(lastIdSent(adapter, 0), '40');
      b0.send('id: 41\ndata: a\n\nid: 42\ndata: b\n\n');
      async.elapse(Duration.zero);
      b0.drop();
      async.elapse(Duration.zero);
      expect(client.state, SseConnectionState.waiting);

      async.elapse(const Duration(seconds: 2)); // backoff ceiling(0) = 1 s
      expect(adapter.requests, hasLength(2));
      expect(lastIdSent(adapter, 1), '42');

      b1.send('id: 43\ndata: c\n\n');
      async.elapse(Duration.zero);
      expect(events.map((e) => e.id), ['41', '42', '43']);
      expect(errors, isEmpty);
    });
  });

  test('an id: with no event still moves the resume point', () {
    final b0 = SseBody();
    final b1 = SseBody();
    withClient([b0, b1], (async, client, adapter, events, errors, _) {
      b0.send('id: 9\n\n');
      async.elapse(Duration.zero);
      b0.drop();
      async.elapse(const Duration(seconds: 2));
      expect(lastIdSent(adapter, 1), '9');
    });
  });

  test('reconnects after 45 s without a byte (heartbeat timeout); '
      'pings keep it alive', () {
    final b0 = SseBody();
    final b1 = SseBody();
    withClient([b0, b1], (async, client, adapter, events, errors, _) {
      b0.send('id: 5\ndata: x\n\n');
      async.elapse(const Duration(seconds: 30));
      b0.send(': ping\n\n');
      async.elapse(const Duration(seconds: 30));
      b0.send(': ping\n\n');
      async.elapse(const Duration(seconds: 44));
      expect(adapter.requests, hasLength(1));
      expect(b0.cancelled, isFalse);

      async.elapse(const Duration(seconds: 2));
      expect(b0.cancelled, isTrue, reason: 'the stale socket is closed');
      expect(adapter.requests, hasLength(2));
      expect(lastIdSent(adapter, 1), '5');
      expect(client.state, SseConnectionState.open);
    });
  });

  test("waits the server's retry: after the stream ends", () {
    final b0 = SseBody();
    final b1 = SseBody();
    withClient([b0, b1], (async, client, adapter, events, errors, _) {
      b0.send('retry: 5000\n\n');
      async.elapse(Duration.zero);
      unawaited(b0.end());
      async.elapse(const Duration(milliseconds: 4900));
      expect(adapter.requests, hasLength(1));
      async.elapse(const Duration(milliseconds: 200));
      expect(adapter.requests, hasLength(2));
    });
  });

  test('backs off with growing waits while the server is down', () {
    withClient(
      [
        () => jsonBody(502),
        () => jsonBody(502),
        () => jsonBody(502),
        () => jsonBody(502),
        SseBody(),
      ],
      (async, client, adapter, events, errors, _) {
        // Ceilings 1 s, 2 s, 4 s, 8 s: 15 s covers all four waits.
        async.elapse(const Duration(seconds: 15));
        expect(adapter.requests, hasLength(5));
        expect(client.state, SseConnectionState.open);
        expect(errors, isEmpty, reason: 'transient failures are not errors');
      },
    );
  });

  test('a Busy answer waits for Retry-After', () {
    withClient(
      [
        () => jsonBody(
          503,
          {'code': 'hermes_unavailable'},
          {
            'retry-after': ['20'],
          },
        ),
        SseBody(),
      ],
      (async, client, adapter, events, errors, _) {
        async.elapse(const Duration(seconds: 19));
        expect(adapter.requests, hasLength(1));
        async.elapse(const Duration(seconds: 2));
        expect(adapter.requests, hasLength(2));
      },
    );
  });

  test('a revoked device ends the stream with Revoked', () {
    withClient(
      [
        () => jsonBody(401, {'code': 'device_revoked'}),
      ],
      (async, client, adapter, events, errors, expectDone) {
        async.elapse(const Duration(minutes: 5));
        expect(errors.single, isA<Revoked>());
        expect(client.state, SseConnectionState.closed);
        expect(adapter.requests, hasLength(1));
        expectDone();
      },
    );
  });

  test('204 No Content stops reconnecting', () {
    withClient([() => ResponseBody.fromString('', 204)], (
      async,
      client,
      adapter,
      events,
      errors,
      expectDone,
    ) {
      async.elapse(const Duration(minutes: 5));
      expect(client.state, SseConnectionState.closed);
      expect(adapter.requests, hasLength(1));
      expect(errors, isEmpty);
      expectDone();
    });
  });

  test('pause holds no socket; resume reconnects from the last ID', () {
    final b0 = SseBody();
    final b1 = SseBody();
    withClient([b0, b1], (async, client, adapter, events, errors, _) {
      b0.send('id: 12\ndata: a\n\n');
      async.elapse(Duration.zero);

      client.pause();
      async.elapse(Duration.zero);
      expect(b0.cancelled, isTrue);
      expect(client.state, SseConnectionState.paused);

      async.elapse(const Duration(minutes: 10));
      expect(
        adapter.requests,
        hasLength(1),
        reason: 'no reconnect while paused',
      );

      client.resume();
      async.elapse(Duration.zero);
      expect(adapter.requests, hasLength(2));
      expect(lastIdSent(adapter, 1), '12');
      expect(client.state, SseConnectionState.open);
    });
  });

  test('pause during a backoff wait cancels the reconnect', () {
    withClient([() => jsonBody(502), SseBody()], (
      async,
      client,
      adapter,
      events,
      errors,
      _,
    ) {
      expect(client.state, SseConnectionState.waiting);
      client.pause();
      async.elapse(const Duration(minutes: 1));
      expect(adapter.requests, hasLength(1));
      client.resume();
      async.elapse(Duration.zero);
      expect(adapter.requests, hasLength(2));
    });
  });

  test('BackgroundStreamGuard pauses on paused and resumes on resumed', () {
    final b0 = SseBody();
    final b1 = SseBody();
    withClient([b0, b1], (async, client, adapter, events, errors, _) {
      final guard = BackgroundStreamGuard()..register(client);
      guard.handle(AppLifecycleState.inactive);
      guard.handle(AppLifecycleState.hidden);
      async.elapse(Duration.zero);
      expect(client.state, SseConnectionState.open);

      guard.handle(AppLifecycleState.paused);
      async.elapse(Duration.zero);
      expect(b0.cancelled, isTrue);
      expect(client.state, SseConnectionState.paused);

      guard.handle(AppLifecycleState.resumed);
      async.elapse(Duration.zero);
      expect(adapter.requests, hasLength(2));
      expect(client.state, SseConnectionState.open);
      guard.dispose();
    });
  });

  test('cancelling the subscription closes the client', () {
    final b0 = SseBody();
    fakeAsync((async) {
      FlutterSecureStorage.setMockInitialValues({});
      final adapter = FakeAdapter((_, _) => b0.response);
      final client = SseClient(
        dio: createCompanionDio(
          baseUrl: 'https://c.test',
          tokens: DeviceTokenStore(),
          adapter: adapter,
        ),
        path: '/events',
      );
      final sub = client.events.listen((_) {});
      async.elapse(Duration.zero);
      unawaited(sub.cancel());
      async.elapse(Duration.zero);
      expect(b0.cancelled, isTrue);
      expect(client.state, SseConnectionState.closed);
      async.elapse(const Duration(minutes: 1));
      expect(adapter.requests, hasLength(1));
    });
  });
}
