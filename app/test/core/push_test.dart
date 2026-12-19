// No testWidgets in this file: it talks to a real loopback server, and one
// testWidgets would install a binding that answers every HTTP call with 400.
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:botbotbot/hermes/push/hermes_push_message.dart';
import 'package:botbotbot/core/auth/device_token_store.dart';
import 'package:botbotbot/core/network/interceptors.dart';
import 'package:botbotbot/core/push/notification_actions.dart';
import 'package:botbotbot/core/push/push_api.dart';
import 'package:botbotbot/core/push/push_payload.dart';
import 'package:botbotbot/core/push/push_service.dart';
import 'package:botbotbot/core/push/push_transport.dart';
import 'package:botbotbot/data/background/bot_pictures.dart';
import 'package:botbotbot/data/background/push_notifications.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart'
    show FilePathAndroidBitmap;
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../test_support/mock_companion/fixtures.dart';
import '../../test_support/mock_companion/mock_companion.dart';

final _once = 'o' * 43;
final _deny = 'd' * 43;

Uint8List _push({
  String msgId = 'm1',
  String kind = 'approval',
  bool actions = true,
  Map<String, Object?> extra = const {},
}) => Uint8List.fromList(
  utf8.encode(
    jsonEncode({
      'v': 1,
      'msgId': msgId,
      'kind': kind,
      'botId': 'b1',
      'inboxItemId': 'i1',
      'runId': 'r1',
      'expiresAt': '2030-01-01T00:00:00Z',
      'preview': 'Needs your approval',
      if (actions)
        'actions': [
          {'label': 'Allow once', 'choice': 'once', 'token': _once},
          {'label': 'Deny', 'choice': 'deny', 'token': _deny},
        ],
      ...extra,
    }),
  ),
);

class _FakeNotifier implements PushNotifier {
  final shown = <PushPayload>[];
  final hermes = <HermesPushMessage>[];
  var tests = 0;
  final outcomes = <(NotificationPayload, ActionChoice?, ActionResult)>[];

  @override
  Future<void> requestPermission() async {}

  @override
  Future<void> showItem(PushPayload push) async => shown.add(push);

  @override
  Future<void> showTest() async => tests++;

  @override
  Future<void> showHermes(HermesPushMessage push) async => hermes.add(push);

  @override
  Future<void> showOutcome(
    NotificationPayload target,
    ActionChoice? choice,
    ActionResult result,
  ) async => outcomes.add((target, choice, result));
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

void main() {
  late MockCompanion mock;
  late _FakeNotifier notifier;

  setUp(() async {
    mock = MockCompanion(Fixtures.fromEnvironment());
    await mock.start();
    // ignore: invalid_use_of_visible_for_testing_member
    FlutterSecureStorage.setMockInitialValues({
      DeviceTokenStore.key: mock.token,
    });
    notifier = _FakeNotifier();
  });
  tearDown(() => mock.close());

  PushApi api() => DioPushApi(
    createCompanionDio(baseUrl: mock.baseUrl, tokens: DeviceTokenStore()),
  );

  PushService service(_FakeTransport t, {Duration? timeout}) => PushService(
    transport: t,
    api: api,
    notifier: notifier,
    testTimeout: timeout ?? const Duration(seconds: 5),
  );

  group('PushPayload', () {
    test('reads a v1 approval with its two buttons', () {
      final p = PushPayload.tryParse(_push())!;
      expect(p.kind, PushKind.approval);
      expect(p.inboxItemId, 'i1');
      expect(p.tokenFor(ActionChoice.once), _once);
      expect(p.tokenFor(ActionChoice.deny), _deny);
    });

    test('clarify pushes carry no buttons even if sent', () {
      final p = PushPayload.tryParse(_push(kind: 'clarify'))!;
      expect(p.actions, isEmpty);
    });

    test('unknown versions, kinds and junk are dropped', () {
      expect(PushPayload.tryParse(utf8.encode('nope')), isNull);
      expect(PushPayload.tryParse(_push(extra: {'v': 2})), isNull);
      expect(PushPayload.tryParse(_push(kind: 'party')), isNull);
      expect(PushPayload.tryParse(_push(extra: {'msgId': ''})), isNull);
    });

    test('a button with another choice (always) is ignored', () {
      final p = PushPayload.tryParse(
        _push(
          extra: {
            'actions': [
              {'choice': 'always', 'token': 'x', 'label': 'Always'},
            ],
          },
        ),
      )!;
      expect(p.actions, isEmpty);
    });
  });

  group('lock screen', () {
    const strings = PushNotificationStrings(
      channelName: 'ch',
      title: 'Your bot is waiting',
      approvalBody: 'A step needs your approval.',
      clarifyBody: 'Your bot has a question.',
      failureBody: 'A task did not finish.',
      testTitle: 't',
      testBody: 'tb',
      allowOnce: 'Allow once',
      deny: 'Deny',
      allowed: 'a',
      denied: 'd',
      alreadyAnswered: 'aa',
      expired: 'e',
      unreachable: 'u',
      messagesChannelName: 'mc',
      messageTitle: 'Your bot sent you a message',
      messageBody: 'Tap to read it.',
      taskTitle: 'A task has news',
      taskBody: 'Tap to see the result.',
      pairingTitle: 'Someone wants to talk to your bot',
      pairingBody: 'Tap to approve or deny.',
      answer: 'Answer',
      answerHint: 'Your answer',
      answered: 'Answer sent',
      replyFailedBody: 'A reply did not finish.',
      inputBody: 'Your bot needs something.',
      systemTitle: 'Hermes',
      systemBody: 'Hermes is restarting.',
      creditsBody: 'Out of credits.',
    );

    test('shows nothing from the push, whatever it carries', () {
      final push = PushPayload.tryParse(
        _push(
          extra: {
            'preview': 'rm -rf /home/me',
            'command': 'rm -rf /home/me',
            'summary': 'Delete everything',
          },
        ),
      )!;
      final n = describeItemNotification(strings, push);
      expect(n.title, strings.title);
      expect(n.body, strings.approvalBody);
      expect(n.title + n.body, isNot(contains('rm')));
      expect(n.android.visibility.toString(), contains('public'));
    });

    test(
      'approval has Allow once and Deny; Allow opens the app, Deny does not',
      () {
        final n = describeItemNotification(
          strings,
          PushPayload.tryParse(_push())!,
        );
        final actions = n.android.actions!;
        expect(actions.map((a) => a.id), ['allow_once', 'deny']);
        expect(actions[0].showsUserInterface, isTrue);
        expect(actions[1].showsUserInterface, isFalse);
        expect(actions.every((a) => !a.cancelNotification), isTrue);
      },
    );

    test('a message shows only the app\'s words, on its own channel, and opens its bot\'s chat', () {
      final push = PushPayload.tryParse(
        _push(
          kind: 'message',
          actions: false,
          extra: {
            'messageId': 7,
            'inboxItemId': null,
            'preview': 'Sent you a message',
            'text': 'Brief: rain at 4pm',
          },
        ),
      )!;
      expect(push.kind, PushKind.message);
      expect(push.messageId, 7);
      final n = describeItemNotification(strings, push);
      expect(n.title, strings.messageTitle);
      expect(n.body, strings.messageBody);
      expect(n.title + n.body, isNot(contains('rain')));
      expect(n.android.channelId, messagesChannelId);
      expect(n.android.actions, isNull);
      final target = NotificationPayload.tryDecode(n.payload)!;
      expect(target.messageId, 7);
      // Its bot's Bot Chat, not the main bot's.
      expect(target.route, '/bots/b1');
      expect(target.withoutTokens().route, '/bots/b1');
    });

    test('a task\'s news shows only the app\'s words and opens its thread', () {
      final push = PushPayload.tryParse(
        _push(
          kind: 'task',
          actions: false,
          extra: {
            'taskId': 'j 1',
            'inboxItemId': null,
            'preview': 'A task has news',
            'summary': 'Release 2.0 is out',
          },
        ),
      )!;
      expect(push.kind, PushKind.task);
      expect(push.taskId, 'j 1');
      final n = describeItemNotification(strings, push);
      expect(n.title, strings.taskTitle);
      expect(n.body, strings.taskBody);
      expect(n.title + n.body, isNot(contains('Release')));
      expect(n.android.channelId, messagesChannelId);
      final target = NotificationPayload.tryDecode(n.payload)!;
      expect(target.taskId, 'j 1');
      expect(target.route, '/bots/b1/tasks/j%201');
      expect(target.withoutTokens().route, '/bots/b1/tasks/j%201');
    });

    test('a pairing request shows only the app\'s words, with no buttons, and opens Activity', () {
      final push = PushPayload.tryParse(
        _push(
          kind: 'pairing',
          extra: {
            'inboxItemId': null,
            'runId': null,
            'expiresAt': null,
            'preview': 'Someone asked to talk to your bot',
            'userName': 'Ann',
          },
        ),
      )!;
      expect(push.kind, PushKind.pairing);
      expect(push.actions, isEmpty);
      final n = describeItemNotification(strings, push);
      expect(n.title, strings.pairingTitle);
      expect(n.body, strings.pairingBody);
      expect(n.title + n.body, isNot(contains('Ann')));
      expect(n.android.actions, isEmpty);
      final target = NotificationPayload.tryDecode(n.payload)!;
      expect(target.pairing, isTrue);
      expect(target.route, '/activity');
      expect(target.withoutTokens().route, '/activity');
    });

    test('a task\'s failure opens its thread', () {
      final push = PushPayload.tryParse(
        _push(
          kind: 'failure',
          actions: false,
          extra: {'taskId': 'j1', 'inboxItemId': null},
        ),
      )!;
      final n = describeItemNotification(strings, push);
      expect(n.body, strings.failureBody);
      expect(
        NotificationPayload.tryDecode(n.payload)!.route,
        '/bots/b1/tasks/j1',
      );
    });

    test(
      'every kind shows its bot\'s picture when cached, none when not',
      () async {
        final dir = Directory.systemTemp.createTempSync('pictures');
        addTearDown(() => dir.deleteSync(recursive: true));
        final cache = BotPictureCache(dir);
        await cache.sync({'b1': 'k1'}, (_) async => Uint8List.fromList([1]));
        for (final kind in [
          'approval',
          'clarify',
          'failure',
          'message',
          'task',
          'pairing',
        ]) {
          final push = PushPayload.tryParse(
            _push(kind: kind, extra: {'messageId': 1, 'taskId': 't'}),
          )!;
          final withPicture = describeItemNotification(
            strings,
            push,
            picture: cache.pathFor(push.botId!),
          );
          final icon = withPicture.android.largeIcon;
          expect(icon, isA<FilePathAndroidBitmap>(), reason: kind);
          expect(
            (icon! as FilePathAndroidBitmap).data,
            '${dir.path}/${BotPictureCache.fileName('b1', 'k1')}',
          );
          final without = describeItemNotification(
            strings,
            push,
            picture: cache.pathFor('nobody'),
          );
          expect(without.android.largeIcon, isNull, reason: kind);
        }
      },
    );

    test('clarify has no buttons and links to the card', () {
      final n = describeItemNotification(
        strings,
        PushPayload.tryParse(_push(kind: 'clarify'))!,
      );
      expect(n.android.actions, isEmpty);
      expect(
        NotificationPayload.tryDecode(n.payload)!.route,
        '/bots/b1/inbox/i1',
      );
    });
  });

  group('notification buttons', () {
    late List<String> opened;
    NotificationActions actions({bool paired = true}) => NotificationActions(
      notifier: notifier,
      redeemer: paired
          ? ActionRedeemer(mock.baseUrl, retryDelay: Duration.zero)
          : null,
      open: opened.add,
    );
    final payload = NotificationPayload.fromPush(PushPayload.tryParse(_push())!)
        .encode();

    setUp(() => opened = []);

    test('Deny resolves the item and updates the notification', () async {
      mock.actionOutcomes[_deny] = 'applied';
      await actions().handle(actionId: 'deny', payload: payload);
      expect(mock.actionPresses, [_deny]);
      // No device token goes with a button press.
      expect(mock.requests.last.headers['authorization'], isNull);
      expect(notifier.outcomes.single.$2, ActionChoice.deny);
      expect(notifier.outcomes.single.$3, ActionResult.applied);
      expect(opened, isEmpty, reason: 'Deny never opens the app');
    });

    test('Allow once resolves, updates, and opens the card', () async {
      mock.actionOutcomes[_once] = 'applied';
      await actions().handle(actionId: 'allow_once', payload: payload);
      expect(mock.actionPresses, [_once]);
      expect(notifier.outcomes.single.$2, ActionChoice.once);
      expect(notifier.outcomes.single.$3, ActionResult.applied);
      expect(opened, ['/bots/b1/inbox/i1']);
    });

    test('already answered and expired are shown, not retried', () async {
      mock.actionOutcomes[_once] = 'already_resolved';
      await actions().handle(actionId: 'allow_once', payload: payload);
      mock.actionOutcomes[_deny] = 'expired';
      await actions().handle(actionId: 'deny', payload: payload);
      expect(notifier.outcomes.map((o) => o.$3), [
        ActionResult.alreadyResolved,
        ActionResult.expired,
      ]);
      expect(mock.actionPresses, hasLength(2));
    });

    test('an unknown token reads as expired', () async {
      await actions().handle(actionId: 'deny', payload: payload);
      expect(notifier.outcomes.single.$3, ActionResult.expired);
    });

    test(
      'a 5xx is retried once, then "couldn\'t reach", never queued',
      () async {
        mock.actionOutcomes[_deny] = 'applied';
        mock.actionFailures = 5;
        await actions().handle(actionId: 'deny', payload: payload);
        expect(notifier.outcomes.single.$3, ActionResult.unreachable);
        expect(mock.actionPresses, hasLength(2), reason: 'one try, one retry');
        // Later, with the server back, nothing replays the press.
        mock.actionFailures = 0;
        await Future<void>.delayed(const Duration(milliseconds: 100));
        expect(mock.actionPresses, hasLength(2));
      },
    );

    test('a 5xx that clears on the retry is applied', () async {
      mock.actionOutcomes[_deny] = 'applied';
      mock.actionFailures = 1;
      await actions().handle(actionId: 'deny', payload: payload);
      expect(notifier.outcomes.single.$3, ActionResult.applied);
    });

    test('a server that is down is "couldn\'t reach"', () async {
      await mock.stop();
      await actions().handle(actionId: 'deny', payload: payload);
      expect(notifier.outcomes.single.$3, ActionResult.unreachable);
    });

    test('a plain tap deep-links to the item', () async {
      await actions().handle(actionId: null, payload: payload);
      expect(opened, ['/bots/b1/inbox/i1']);
      expect(mock.actionPresses, isEmpty);
    });

    test('an outcome notification keeps the link but not the tokens', () async {
      mock.actionOutcomes[_deny] = 'applied';
      await actions().handle(actionId: 'deny', payload: payload);
      final kept = notifier.outcomes.single.$1.withoutTokens();
      expect(kept.route, '/bots/b1/inbox/i1');
      expect(kept.encode(), isNot(contains(_deny)));
    });

    test('not paired: a button opens the card instead', () async {
      await actions(paired: false).handle(actionId: 'deny', payload: payload);
      expect(opened, ['/bots/b1/inbox/i1']);
      expect(notifier.outcomes, isEmpty);
    });
  });

  group('PushService', () {
    test(
      'registers the endpoint and WebPush keys with the companion',
      () async {
        final t = _FakeTransport();
        final s = service(t);
        await s.start();
        await s.refreshDistributors();
        await s.turnOn('io.heckel.ntfy');
        await Future<void>.delayed(const Duration(milliseconds: 200));
        expect(s.state.registration, PushStep.done);
        expect(mock.pushRegistrations.single, {
          'provider': 'unifiedpush',
          'endpoint': 'https://ntfy.example.ts.net:8443/upabc',
          'webpushKeys': {'p256dh': 'PUB', 'auth': 'AUTH'},
        });
      },
    );

    test('a refused registration shows as failed', () async {
      mock.pushRegistrationStatus = 400;
      final t = _FakeTransport();
      final s = service(t);
      await s.start();
      await s.turnOn('io.heckel.ntfy');
      await Future<void>.delayed(const Duration(milliseconds: 200));
      expect(s.state.registration, PushStep.failed);
    });

    test('onboarding ends with the test notification received', () async {
      final t = _FakeTransport();
      final s = service(t);
      await s.start();
      await s.turnOn('io.heckel.ntfy');
      await Future<void>.delayed(const Duration(milliseconds: 200));
      await s.sendTest();
      expect(s.state.test, TestPush.waiting);
      final id = mock.testPushIds.single;
      // The distributor hands the app the push the companion sent.
      t.events!.onMessage(_push(msgId: id, kind: 'test', actions: false));
      await Future<void>.delayed(const Duration(milliseconds: 200));
      expect(s.state.test, TestPush.received);
      expect(notifier.tests, 1);
      expect(mock.pushAcks, [id]);
    });

    test('a test push that beats the HTTP answer still counts', () async {
      final t = _FakeTransport();
      final s = service(t);
      await s.start();
      await s.turnOn('io.heckel.ntfy');
      await Future<void>.delayed(const Duration(milliseconds: 200));
      // The push for the next test id arrives before sendTest returns.
      await s.handleMessage(
        _push(msgId: 'test1', kind: 'test', actions: false),
      );
      await s.sendTest();
      expect(s.state.test, TestPush.received);
    });

    test('a test push that never arrives times out', () async {
      final t = _FakeTransport();
      final s = service(t, timeout: const Duration(milliseconds: 50));
      await s.start();
      await s.turnOn('io.heckel.ntfy');
      await Future<void>.delayed(const Duration(milliseconds: 200));
      await s.sendTest();
      await Future<void>.delayed(const Duration(milliseconds: 150));
      expect(s.state.test, TestPush.timedOut);
    });

    test('a test before registering fails', () async {
      final s = service(_FakeTransport());
      await s.start();
      await s.sendTest();
      expect(s.state.test, TestPush.failed);
    });

    test('an approval push is shown and acked; junk is ignored', () async {
      final s = service(_FakeTransport());
      await s.start();
      await s.handleMessage(_push(msgId: 'm9'));
      await s.handleMessage(utf8.encode('not json'));
      await Future<void>.delayed(const Duration(milliseconds: 100));
      expect(notifier.shown.single.msgId, 'm9');
      expect(mock.pushAcks, ['m9']);
    });

    test('with a distributor already chosen, start registers again', () async {
      final t = _FakeTransport()..chosen = true;
      final s = service(t);
      await s.start();
      await Future<void>.delayed(const Duration(milliseconds: 200));
      expect(t.registers, 1);
      expect(mock.pushRegistrations, hasLength(1));
    });

    test('the background isolate listens without registering', () async {
      final t = _FakeTransport()..chosen = true;
      final s = service(t);
      await s.start(register: false);
      expect(t.registers, 0);
    });
  });
}
