import 'dart:convert';
import 'dart:typed_data';

import 'package:botbotbot/core/push/push_api.dart';
import 'package:botbotbot/core/push/push_service.dart';
import 'package:botbotbot/core/push/push_transport.dart';
import 'package:botbotbot/hermes/push/hermes_push_message.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../test_support/push_fakes.dart';

/// The push calls of the contract, recorded (the Hermes handlers behind
/// them are tested in test/hermes/push_tasks_rooms_test.dart).
class _FakePushApi implements PushApi {
  final registrations = <Map<String, Object?>>[];
  var unregistered = 0;
  var testIds = <String>[];
  var refuse = false;

  @override
  Future<void> register(
    String endpoint, {
    ({String p256dh, String auth})? webpushKeys,
  }) async {
    if (refuse) throw StateError('refused');
    registrations.add({
      'endpoint': endpoint,
      'webpushKeys': ?(webpushKeys == null
          ? null
          : {'p256dh': webpushKeys.p256dh, 'auth': webpushKeys.auth}),
    });
  }

  @override
  Future<void> unregister() async => unregistered++;

  @override
  Future<String> sendTest() async {
    final id = 'test${testIds.length + 1}';
    testIds.add(id);
    return id;
  }
}

class _FakeTransport implements PushTransport {
  PushTransportEvents? events;
  var chosen = false;
  var installed = <String>['io.heckel.ntfy'];
  var registers = 0;

  @override
  Future<bool> init(PushTransportEvents e) async {
    events = e;
    return chosen;
  }

  @override
  Future<List<String>> distributors() async => installed;

  @override
  Future<String?> currentDistributor() async => chosen ? installed.first : null;

  @override
  Future<void> saveDistributor(String d) async => chosen = true;

  @override
  Future<void> register() async {
    registers++;
    // A distributor answers with an endpoint.
    events!.onEndpoint(
      const PushEndpointInfo(
        'https://ntfy.example.ts.net:8443/upabc',
        p256dh: 'PUB',
        auth: 'AUTH',
      ),
    );
  }

  @override
  Future<void> unregister() async => chosen = false;
}

/// Stands in for opening a sealed push: `kind:requestId` as bytes.
Future<HermesPushMessage?> _open(List<int> bytes) async {
  final parts = utf8.decode(bytes, allowMalformed: true).split(':');
  if (parts.length != 2) return null;
  final kind = HermesPushKind.values
      .where((k) => k.name == parts[0])
      .firstOrNull;
  if (kind == null) return null;
  return HermesPushMessage(
    kind: kind,
    address: 'https://h.example.com',
    bot: 'default',
    opened: true,
    requestId: parts[1],
  );
}

List<int> _push(String kind, String id) => utf8.encode('$kind:$id');

void main() {
  late _FakePushApi api;
  late FakePushNotifier notifier;

  setUp(() {
    api = _FakePushApi();
    notifier = FakePushNotifier();
  });

  PushService service(_FakeTransport t, {Duration? timeout}) => PushService(
    transport: t,
    api: () => api,
    notifier: notifier,
    hermes: _open,
    testTimeout: timeout ?? const Duration(seconds: 5),
  );

  group('PushService', () {
    test('registers the endpoint and WebPush keys', () async {
      final t = _FakeTransport();
      final s = service(t);
      await s.start();
      await s.refreshDistributors();
      await s.turnOn('io.heckel.ntfy');
      await Future<void>.delayed(Duration.zero);
      expect(s.state.registration, PushStep.done);
      expect(api.registrations.single, {
        'endpoint': 'https://ntfy.example.ts.net:8443/upabc',
        'webpushKeys': {'p256dh': 'PUB', 'auth': 'AUTH'},
      });
    });

    test('a refused registration shows as failed', () async {
      api.refuse = true;
      final s = service(_FakeTransport());
      await s.start();
      await s.turnOn('io.heckel.ntfy');
      await Future<void>.delayed(Duration.zero);
      expect(s.state.registration, PushStep.failed);
    });

    test('onboarding ends with the test notification received', () async {
      final t = _FakeTransport();
      final s = service(t);
      await s.start();
      await s.turnOn('io.heckel.ntfy');
      await s.sendTest();
      expect(s.state.test, TestPush.waiting);
      // The distributor hands the app the test push the relay sent.
      t.events!.onMessage(
        Uint8List.fromList(_push('test', api.testIds.single)),
      );
      await Future<void>.delayed(Duration.zero);
      expect(s.state.test, TestPush.received);
      expect(notifier.tests, 1);
    });

    test('a test push that beats the answer still counts', () async {
      final s = service(_FakeTransport());
      await s.start();
      await s.turnOn('io.heckel.ntfy');
      // The push for the next test id arrives before sendTest returns.
      await s.handleMessage(_push('test', 'test1'));
      await s.sendTest();
      expect(s.state.test, TestPush.received);
    });

    test('a test push that never arrives times out', () async {
      final s = service(
        _FakeTransport(),
        timeout: const Duration(milliseconds: 50),
      );
      await s.start();
      await s.turnOn('io.heckel.ntfy');
      await s.sendTest();
      await Future<void>.delayed(const Duration(milliseconds: 150));
      expect(s.state.test, TestPush.timedOut);
    });

    test('a test with no machine fails', () async {
      final s = PushService(
        transport: _FakeTransport(),
        api: () => null,
        notifier: notifier,
        hermes: _open,
      );
      await s.start();
      await s.sendTest();
      expect(s.state.test, TestPush.failed);
    });

    test('a push is shown; junk is dropped', () async {
      final s = service(_FakeTransport());
      await s.start();
      await s.handleMessage(_push('approval', 'p9'));
      await s.handleMessage(utf8.encode('not a push'));
      expect(notifier.hermes.single.requestId, 'p9');
    });

    test('turning push off unregisters', () async {
      final t = _FakeTransport()..chosen = true;
      final s = service(t);
      await s.start();
      await s.turnOff();
      expect(api.unregistered, 1);
      expect(t.chosen, isFalse);
    });

    test('with a distributor already chosen, start registers again', () async {
      final t = _FakeTransport()..chosen = true;
      final s = service(t);
      await s.start();
      await Future<void>.delayed(Duration.zero);
      expect(t.registers, 1);
      expect(api.registrations, hasLength(1));
    });

    test('the background isolate listens without registering', () async {
      final t = _FakeTransport()..chosen = true;
      final s = service(t);
      await s.start(register: false);
      expect(t.registers, 0);
    });
  });
}
