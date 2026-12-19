import 'package:botbotbot/core/network/backoff.dart';
import 'package:botbotbot/hermes/auth/hermes_address.dart';
import 'package:botbotbot/hermes/hermes_errors.dart';
import 'package:botbotbot/hermes/socket/hermes_socket.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/fake_hermes.dart';

// No testWidgets here: real sockets.
void main() {
  late FakeHermesServer server;
  late String token;
  final sockets = <HermesSocket>[];

  setUp(() async {
    server = await FakeHermesServer.start();
    token = server.hermes.deploymentToken;
  });
  tearDown(() async {
    for (final s in sockets) {
      await s.close();
    }
    sockets.clear();
    await server.close();
  });

  HermesSocket open({
    Future<bool> Function()? onRefused,
    Duration heartbeatInterval = const Duration(seconds: 15),
    Duration heartbeatDeadline = const Duration(seconds: 45),
    Duration requestTimeout = const Duration(seconds: 5),
  }) {
    final s = HermesSocket(
      uri: HermesAddress.socketUri(server.address),
      token: () async => token,
      onRefused: onRefused,
      heartbeatInterval: heartbeatInterval,
      heartbeatDeadline: heartbeatDeadline,
      requestTimeout: requestTimeout,
      backoff: Backoff(
        base: const Duration(milliseconds: 20),
        cap: const Duration(milliseconds: 50),
      ),
    );
    sockets.add(s);
    return s;
  }

  test('connects with the token and waits for gateway.ready', () async {
    final s = open();
    expect(s.state, HermesSocketState.idle);
    await s.connect();
    expect(s.state, HermesSocketState.ready);
    expect(s.readyPayload, containsPair('heartbeat', true));
    expect(server.hermes.socketTokens.single, token);
  });

  test('answers are matched to their calls by id', () async {
    final s = open();
    final results = await Future.wait([
      for (var i = 0; i < 5; i++) s.call('echo', {'n': i}),
    ]);
    expect([for (final r in results) (r! as Map)['n']], [0, 1, 2, 3, 4]);
    expect(await s.callMap('gateway.ping'), {'ok': true});
    expect(server.hermes.openSockets, 1);
  });

  test('an error answer is a typed HermesRpcError', () async {
    final s = open();
    await expectLater(
      s.call('profiles.get_asset', {'name': 'nobody', 'asset': 'avatar'}),
      throwsA(
        isA<HermesRpcError>()
            .having((e) => e.code, 'code', 4064)
            .having((e) => e.message, 'message', 'profile not found'),
      ),
    );
    await expectLater(
      s.call('no.such'),
      throwsA(isA<HermesRpcError>().having((e) => e.code, 'code', -32601)),
    );
  });

  test('events reach the event stream', () async {
    final s = open();
    await s.connect();
    final next = s.events.firstWhere((e) => e.type == 'message.delta');
    server.hermes.emit(
      'message.delta',
      sessionId: 's1',
      payload: {'text': 'hi'},
    );
    final e = await next;
    expect(e.sessionId, 's1');
    expect(e.payload, {'text': 'hi'});
  });

  test('a call with no answer times out', () async {
    final s = open();
    await expectLater(
      s.call('never', null, const Duration(milliseconds: 100)),
      throwsA(isA<HermesTimeout>()),
    );
  });

  test('a dropped socket fails pending calls and reconnects', () async {
    final s = open();
    await s.connect();
    final pending = s.call('never');
    await Future<void>.delayed(const Duration(milliseconds: 20));
    await server.hermes.dropSockets();
    await expectLater(pending, throwsA(isA<HermesSocketClosed>()));
    // Back with backoff; calls work again.
    expect(await s.callMap('gateway.ping'), {'ok': true});
    expect(server.hermes.socketTokens, hasLength(2));
  });

  test('no heartbeat answer drops the socket, then it reconnects', () async {
    final s = open(
      heartbeatInterval: const Duration(milliseconds: 30),
      heartbeatDeadline: const Duration(milliseconds: 100),
    );
    await s.connect();
    server.hermes.answerPings = false;
    await s.states.firstWhere((x) => x != HermesSocketState.ready);
    expect(s.lastError, isNull, reason: 'a drop is not an error yet');
    server.hermes.answerPings = true;
    await s.states.firstWhere((x) => x == HermesSocketState.ready);
    expect(server.hermes.socketCalls, contains('gateway.ping'));
  });

  test('a refused upgrade asks onRefused, then retries at once', () async {
    final good = token;
    token = 'stale';
    var asked = 0;
    final s = open(
      onRefused: () async {
        asked++;
        token = good;
        return true;
      },
    );
    await s.connect();
    expect(asked, 1);
    expect(server.hermes.socketTokens, ['stale', good]);
  });

  test('a lost sign-in stops the socket', () async {
    token = 'stale';
    final s = open(onRefused: () async => throw const HermesSignedOut('x'));
    await expectLater(s.connect(), throwsA(isA<HermesSignedOut>()));
    expect(s.state, HermesSocketState.idle);
    final tries = server.hermes.socketTokens.length;
    await Future<void>.delayed(const Duration(milliseconds: 150));
    expect(server.hermes.socketTokens, hasLength(tries));
  });

  test('a machine that cannot be reached fails calls at once', () async {
    final port = Uri.parse(server.address).port;
    await server.close();
    final s = HermesSocket(
      uri: Uri.parse('ws://127.0.0.1:$port/api/ws'),
      token: () async => token,
      backoff: Backoff(base: const Duration(seconds: 30)),
    );
    sockets.add(s);
    final watch = Stopwatch()..start();
    await expectLater(
      s.call('gateway.ping'),
      throwsA(isA<HermesUnreachable>()),
    );
    // A second call does not wait out the backoff either.
    await expectLater(
      s.call('gateway.ping'),
      throwsA(isA<HermesUnreachable>()),
    );
    expect(watch.elapsed, lessThan(const Duration(seconds: 5)));
    server = await FakeHermesServer.start();
  });

  test('pause closes it; resume opens it again', () async {
    final s = open();
    await s.connect();
    s.pause();
    expect(s.state, HermesSocketState.paused);
    await expectLater(
      s.call('gateway.ping'),
      throwsA(isA<HermesSocketClosed>()),
    );
    await Future<void>.delayed(const Duration(milliseconds: 50));
    expect(server.hermes.openSockets, 0);
    s.resume();
    expect(await s.callMap('gateway.ping'), {'ok': true});
  });

  test('server requests with no listener are refused', () async {
    final s = open();
    await s.connect();
    server.hermes.request(77, 'client.confirm');
    await _until(() => server.hermes.serverAnswers.containsKey(77));
    expect((server.hermes.serverAnswers[77]!['error']! as Map)['code'], -32601);
  });

  test('server requests can be answered', () async {
    final s = open();
    await s.connect();
    s.serverRequests.listen((r) => r.respond({'ok': r.method}));
    server.hermes.request('q1', 'client.confirm');
    await _until(() => server.hermes.serverAnswers.containsKey('q1'));
    expect(server.hermes.serverAnswers['q1']!['result'], {
      'ok': 'client.confirm',
    });
  });

  test('close fails calls and stops for good', () async {
    final s = open();
    await s.connect();
    final pending = expectLater(
      s.call('never'),
      throwsA(isA<HermesSocketClosed>()),
    );
    await s.close();
    await pending;
    await expectLater(
      s.call('gateway.ping'),
      throwsA(isA<HermesSocketClosed>()),
    );
    expect(s.state, HermesSocketState.closed);
  });
}

Future<void> _until(bool Function() ok) async {
  for (var i = 0; i < 100 && !ok(); i++) {
    await Future<void>.delayed(const Duration(milliseconds: 10));
  }
  expect(ok(), isTrue);
}
