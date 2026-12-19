import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:botbotbot/core/push/notification_actions.dart';
import 'package:botbotbot/core/push/push_api.dart';
import 'package:botbotbot/core/push/push_payload.dart';
import 'package:botbotbot/core/push/push_service.dart';
import 'package:botbotbot/data/background/local_notifier.dart'
    show approvalsChannelId;
import 'package:botbotbot/data/background/push_notifications.dart';
import 'package:botbotbot/hermes/push/hermes_push_message.dart';
import 'package:botbotbot/hermes/push/prompt_answer.dart';
import 'package:botbotbot/hermes/push/push_pairing_store.dart';
import 'package:botbotbot/hermes/push/sealed_preview.dart';
import 'package:botbotbot/l10n/gen/app_localizations_en.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../test_support/push_fakes.dart';

const _fixtures = '../relay/test/fixtures/connector-2.0.3';
const _address = 'https://hermes.example.ts.net';

/// The throwaway keys of the Hermes the pushes were recorded from.
final _pair =
    jsonDecode(File('$_fixtures/pair.json').readAsStringSync()) as Map;

PushPairing _fixturePairing({String bot = 'default'}) => PushPairing(
  address: _address,
  bot: bot,
  installKey: _pair['install_key'] as String,
  installId: _pair['install_id'] as String,
  previewKey: _pair['preview_key'] as String,
  relay: 'https://hermes.example.ts.net:8444',
  endpoint: 'https://hermes.example.ts.net:8443/upabc?up=1',
);

/// The recorded `/notify` bodies, as the relay hands them to the phone (it
/// adds `relay`).
List<Map<String, Object?>> _recorded() => [
  for (final line in File('$_fixtures/notifies.jsonl').readAsLinesSync())
    if (line.trim().isNotEmpty)
      {
        ...((jsonDecode(line) as Map)['body'] as Map).cast<String, Object?>(),
        'relay': {'v': 1, 'install_id': _pair['install_id'], 'fit': 'full'},
      },
];

List<int> _bytes(Map<String, Object?> m) => utf8.encode(jsonEncode(m));

/// A relay message sealed with the fixture keys.
Map<String, Object?> _sealed(
  Map<String, Object?> plaintext, {
  String kind = 'approval',
}) => {
  'title': 'Hermes Agent',
  'body': 'New activity. Open Hermes Agent to view.',
  'kind': kind,
  'hermes': {
    'sealed': {
      'v': 1,
      'data': SealedPreview.seal(
        plaintext: plaintext,
        previewKey: _pair['preview_key'] as String,
        installId: _pair['install_id'] as String,
        random: Random(1),
      ),
    },
    'event_id': 'ev1',
  },
  'relay': {'v': 1, 'install_id': _pair['install_id']},
};

Map<String, Object?> _approval({String? requestId = 'p1'}) => _sealed({
  'title': 'Approval needed',
  'subtitle': 'Waiting on you',
  'body': 'rm -rf /tmp/x',
  'thread_id': 's1',
  'hermes': {
    'profile': 'scout',
    'session_id': 's1',
    'kind': 'approval',
    'request_id': ?requestId,
  },
  'issued_at': 1797652673,
});

Map<String, Object?> _question() => _sealed({
  'title': 'Question',
  'body': 'Which branch?',
  'thread_id': 's2',
  'hermes': {
    'profile': 'scout',
    'session_id': 's2',
    'kind': 'clarify',
    'request_id': 'q1',
    'answer_mode': 'text',
  },
}, kind: 'clarify');

class _FakeAnswerer implements PromptAnswerer {
  final calls = <String>[];
  ActionResult result = ActionResult.applied;

  @override
  Future<ActionResult> approve({
    required String address,
    required String sessionId,
    required String requestId,
    required String choice,
  }) async {
    calls.add('approve $address $sessionId $requestId $choice');
    return result;
  }

  @override
  Future<ActionResult> answer({
    required String address,
    required String sessionId,
    required String requestId,
    required String text,
  }) async {
    calls.add('answer $address $sessionId $requestId $text');
    return result;
  }
}

void main() {
  late PushPairingStore store;
  setUp(() async {
    // ignore: invalid_use_of_visible_for_testing_member
    FlutterSecureStorage.setMockInitialValues({});
    store = PushPairingStore();
    await store.put(_fixturePairing());
  });

  group('sealed preview', () {
    test('the install id is the sha256 of the install key', () {
      expect(
        SealedPreview.installIdOf(_pair['install_key'] as String),
        _pair['install_id'],
      );
    });

    test('opens every push the connector sent', () {
      final opened = [
        for (final m in _recorded())
          SealedPreview.open(
            data: ((m['hermes']! as Map)['sealed'] as Map)['data'] as String,
            previewKey: _pair['preview_key'] as String,
            installId: _pair['install_id'] as String,
          ),
      ];
      expect(opened, everyElement(isNotNull));
      expect(opened.first!['title'], 'Approval needed');
      expect((opened.first!['hermes']! as Map)['kind'], 'approval');
      expect(opened[1]!['body'], 'Done: approval scenario finished.');
    });

    test('another key, another install id or a changed byte does not open', () {
      final data =
          (((_recorded().first['hermes']! as Map)['sealed'] as Map)['data']
              as String);
      final other = base64.encode(List.filled(32, 7));
      expect(
        SealedPreview.open(
          data: data,
          previewKey: other,
          installId: _pair['install_id'] as String,
        ),
        isNull,
      );
      expect(
        SealedPreview.open(
          data: data,
          previewKey: _pair['preview_key'] as String,
          installId: 'f' * 64,
        ),
        isNull,
      );
      final raw = base64.decode(data)..[20] ^= 1;
      expect(
        SealedPreview.open(
          data: base64.encode(raw),
          previewKey: _pair['preview_key'] as String,
          installId: _pair['install_id'] as String,
        ),
        isNull,
      );
      expect(
        SealedPreview.open(
          data: 'junk',
          previewKey: _pair['preview_key'] as String,
          installId: _pair['install_id'] as String,
        ),
        isNull,
      );
    });

    test('seal and open round-trip', () {
      final data = SealedPreview.seal(
        plaintext: {'title': 'Hi', 'n': 1},
        previewKey: _pair['preview_key'] as String,
        installId: _pair['install_id'] as String,
      );
      expect(
        SealedPreview.open(
          data: data,
          previewKey: _pair['preview_key'] as String,
          installId: _pair['install_id'] as String,
        ),
        {'title': 'Hi', 'n': 1},
      );
    });
  });

  group('a push from Hermes', () {
    test('the recorded pushes open with their kinds and chats', () async {
      final got = [
        for (final m in _recorded())
          await HermesPushMessage.open(_bytes(m), store),
      ];
      expect(got.map((m) => m!.kind), [
        HermesPushKind.approval,
        HermesPushKind.reply,
        HermesPushKind.delivery,
        HermesPushKind.delivery,
        HermesPushKind.reply,
      ]);
      expect(
        got,
        everyElement(
          isA<HermesPushMessage>().having((m) => m.opened, 'opened', isTrue),
        ),
      );
      final approval = got.first!;
      expect(approval.address, _address);
      expect(approval.bot, 'default');
      expect(approval.title, 'Approval needed');
      expect(approval.body, contains('rm -rf /tmp/s1-probe'));
      expect(approval.sessionId, 'run_471cb68f89e34e4bb8f40ba7665716f5');
      expect(approval.issuedAt, isNotNull);
      expect(got[2]!.subtitle, 't-ntfy');
    });

    test(
      'a push for no pairing here, or a companion push, is not one',
      () async {
        final m = _recorded().first;
        final other = {
          ...m,
          'relay': {'v': 1, 'install_id': 'a' * 64},
        };
        expect(await HermesPushMessage.open(_bytes(other), store), isNull);
        expect(
          await HermesPushMessage.open(_bytes({'v': 1, 'msgId': 'm1'}), store),
          isNull,
        );
        expect(
          await HermesPushMessage.open(utf8.encode('nope'), store),
          isNull,
        );
      },
    );

    test(
      'a preview that does not open still shows, with the app\'s words',
      () async {
        final m = _recorded().first;
        final broken = {
          ...m,
          'hermes': {
            ...(m['hermes']! as Map),
            'sealed': {'v': 1, 'data': base64.encode(List.filled(60, 1))},
          },
        };
        final got = (await HermesPushMessage.open(_bytes(broken), store))!;
        expect(got.opened, isFalse);
        expect(got.kind, HermesPushKind.approval);
        expect(got.bot, 'default');
        final strings = PushNotificationStrings.fromL10n(AppLocalizationsEn());
        final n = describeHermesNotification(strings, got);
        expect(n.title, strings.title);
        expect(n.body, strings.approvalBody);
        expect(n.android.visibility, NotificationVisibility.public);
      },
    );

    test(
      'our plugin\'s kinds and the app\'s test come from the sealed kind',
      () {
        expect(
          HermesPushKind.of('failure', 'delivery'),
          HermesPushKind.failure,
        );
        expect(
          HermesPushKind.of('pairing', 'delivery'),
          HermesPushKind.pairing,
        );
        expect(HermesPushKind.of('test', 'system'), HermesPushKind.test);
        expect(HermesPushKind.of('agent_end', 'reply'), HermesPushKind.reply);
        expect(HermesPushKind.of(null, 'sudo'), HermesPushKind.input);
        expect(HermesPushKind.of(null, 'turn_error'), HermesPushKind.failure);
        expect(
          HermesPushKind.of(null, 'something-new'),
          HermesPushKind.delivery,
        );
      },
    );
  });

  group('the notification', () {
    final strings = PushNotificationStrings.fromL10n(AppLocalizationsEn());

    test(
      'an approval: Hermes\'s words, private, Allow once and Deny',
      () async {
        final m = (await HermesPushMessage.open(_bytes(_approval()), store))!;
        expect(m.bot, 'scout');
        expect(m.requestId, 'p1');
        final n = describeHermesNotification(strings, m);
        expect(n.title, 'Approval needed');
        expect(n.body, 'rm -rf /tmp/x');
        expect(n.android.subText, 'Waiting on you');
        expect(n.android.visibility, NotificationVisibility.private);
        expect(n.android.channelId, approvalsChannelId);
        expect(n.android.groupKey, hermesGroupKey(_address, 'scout'));
        expect(n.android.actions!.map((a) => a.id), [
          NotificationActionIds.allowOnce,
          NotificationActionIds.deny,
        ]);
        final target = NotificationPayload.tryDecode(n.payload)!;
        expect(target.hermes, _address);
        expect(target.sessionId, 's1');
        expect(target.requestId, 'p1');
        expect(target.route, '/bots/scout?session=s1');
      },
    );

    test('an approval without its prompt id has no buttons', () async {
      final m = (await HermesPushMessage.open(
        _bytes(_approval(requestId: null)),
        store,
      ))!;
      expect(describeHermesNotification(strings, m).android.actions, isEmpty);
    });

    test('a question answered by text has an answer field', () async {
      final m = (await HermesPushMessage.open(_bytes(_question()), store))!;
      expect(m.answersWithText, isTrue);
      final n = describeHermesNotification(strings, m);
      final a = n.android.actions!.single;
      expect(a.id, NotificationActionIds.answer);
      expect(a.inputs.single.label, strings.answerHint);
    });

    test('replies group per chat, prompts one each', () async {
      final r = _recorded();
      final reply = (await HermesPushMessage.open(_bytes(r[1]), store))!;
      final approval = (await HermesPushMessage.open(_bytes(r[0]), store))!;
      final again = (await HermesPushMessage.open(_bytes(r[4]), store))!;
      final a = describeHermesNotification(strings, reply);
      expect(a.android.channelId, messagesChannelId);
      expect(a.android.actions, isEmpty);
      expect(a.id, isNot(describeHermesNotification(strings, approval).id));
      expect(a.id, isNot(describeHermesNotification(strings, again).id));
      expect(
        a.id,
        describeHermesNotification(strings, reply).id,
        reason: 'the same chat replaces its notification',
      );
    });

    test('taps: a chat, Activity for a task, the chats for a room', () async {
      final r = _recorded();
      final delivery = (await HermesPushMessage.open(_bytes(r[2]), store))!;
      expect(NotificationPayload.fromHermes(delivery).route, '/activity');
      final room = HermesPushMessage(
        kind: HermesPushKind.reply,
        address: _address,
        bot: 'scout',
        opened: true,
        sessionId: 'local-1',
        platform: 'bot_room',
      );
      final target = NotificationPayload.fromHermes(room);
      expect(target.route, '/chat');
      expect(NotificationPayload.tryDecode(target.encode())!.route, '/chat');
      final system = HermesPushMessage(
        kind: HermesPushKind.system,
        address: _address,
        bot: 'default',
        opened: true,
      );
      expect(NotificationPayload.fromHermes(system).route, isNull);
    });

    test(
      'the link survives encoding; the outcome keeps no prompt id',
      () async {
        final m = (await HermesPushMessage.open(_bytes(_question()), store))!;
        final p = NotificationPayload.fromHermes(m);
        final back = NotificationPayload.tryDecode(p.encode())!;
        expect(back.hermes, _address);
        expect(back.hermesQuestion, isTrue);
        final outcome = back.withoutTokens();
        expect(outcome.requestId, isNull);
        expect(outcome.hasButtons, isFalse);
        expect(outcome.route, '/bots/scout?session=s2');
      },
    );
  });

  group('the notification\'s buttons', () {
    late FakePushNotifier notifier;
    late _FakeAnswerer answerer;
    late List<String> opened;

    NotificationActions actions() => NotificationActions(
      notifier: notifier,
      redeemer: null,
      open: opened.add,
      answerer: answerer,
    );

    Future<String> payloadOf(Map<String, Object?> push) async =>
        NotificationPayload.fromHermes(
          (await HermesPushMessage.open(_bytes(push), store))!,
        ).encode();

    setUp(() {
      notifier = FakePushNotifier();
      answerer = _FakeAnswerer();
      opened = [];
    });

    test('Deny answers on Hermes and stays in the background', () async {
      await actions().handle(
        actionId: NotificationActionIds.deny,
        payload: await payloadOf(_approval()),
      );
      expect(answerer.calls, ['approve $_address s1 p1 deny']);
      expect(notifier.outcomes.single.$2, ActionChoice.deny);
      expect(notifier.outcomes.single.$3, ActionResult.applied);
      expect(opened, isEmpty);
    });

    test('Allow once answers and opens the chat', () async {
      answerer.result = ActionResult.alreadyResolved;
      await actions().handle(
        actionId: NotificationActionIds.allowOnce,
        payload: await payloadOf(_approval()),
      );
      expect(answerer.calls, ['approve $_address s1 p1 once']);
      expect(notifier.outcomes.single.$3, ActionResult.alreadyResolved);
      expect(opened, ['/bots/scout?session=s1']);
    });

    test('a typed answer goes to the question', () async {
      await actions().handle(
        actionId: NotificationActionIds.answer,
        payload: await payloadOf(_question()),
        input: '  main  ',
      );
      expect(answerer.calls, ['answer $_address s2 q1 main']);
      expect(notifier.outcomes.single.$2, isNull);
      await actions().handle(
        actionId: NotificationActionIds.answer,
        payload: await payloadOf(_question()),
        input: '   ',
      );
      expect(
        answerer.calls,
        hasLength(1),
        reason: 'an empty answer is not sent',
      );
      expect(opened, ['/bots/scout?session=s2']);
    });

    test('a plain tap opens the chat', () async {
      await actions().handle(
        actionId: null,
        payload: await payloadOf(_approval()),
      );
      expect(answerer.calls, isEmpty);
      expect(opened, ['/bots/scout?session=s1']);
    });
  });

  group('PushService', () {
    PushService service(FakePushNotifier n) => PushService(
      transport: FakePushTransport(),
      api: () => null,
      notifier: n,
      hermes: (bytes) => HermesPushMessage.open(bytes, store),
    );

    test('a Hermes push is opened and shown; others are dropped', () async {
      final n = FakePushNotifier();
      final s = service(n);
      await s.handleMessage(_bytes(_approval()));
      await s.handleMessage(
        _bytes({
          ..._approval(),
          'relay': {'v': 1, 'install_id': 'b' * 64},
        }),
      );
      await s.handleMessage(utf8.encode('junk'));
      expect(n.hermes.single.requestId, 'p1');
      expect(n.shown, isEmpty);
    });

    test('the app\'s own test push counts as the test', () async {
      final n = FakePushNotifier();
      final s = service(n);
      await s.handleMessage(
        _bytes(
          _sealed({
            'title': 'Test',
            'body': 'Test notification',
            'hermes': {
              'profile': 'default',
              'kind': 'test',
              'request_id': 't1',
            },
          }, kind: 'system'),
        ),
      );
      expect(n.tests, 1);
      expect(n.hermes, isEmpty);
    });
  });
}
