import 'package:botbotbot/data/repositories/inbox_repository.dart';
import 'package:botbotbot/features/inbox/application/inbox_actions.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../test_support/mock_companion/harness.dart';

// No testWidgets here: it would install the test binding, which answers
// every real HTTP request with a fake 400.
void main() {
  late Harness h;
  late InboxActions actions;

  setUp(() async {
    h = await Harness.start();
    actions = InboxActions(inbox: h.engine.inbox, gateway: h.gateway);
  });
  tearDown(() => h.dispose());

  Map<String, Object?> approval(
    String id, {
    String status = 'pending',
    Duration expiresIn = const Duration(minutes: 10),
    String risk = 'low',
  }) => {
    'id': id,
    'botId': 'default',
    'runId': 'r1',
    'kind': 'approval',
    'summary': 'Run a shell command',
    // The companion's shape: Hermes's request fields, flat.
    'payload': {
      'command': 'rm -rf build/',
      'description': 'Clean the build folder',
      'choices': ['once', 'session', 'always', 'deny'],
      'prompt_id': 'p1',
      'execution_generation': 1,
    },
    'risk': risk,
    'status': status,
    'answerable': status != 'unanswerable',
    'expiresAt': DateTime.now().toUtc().add(expiresIn).toIso8601String(),
  };

  test('an approval arrives, Allow once answers it through resolve', () async {
    h.mock.inboxItems.add(approval('a1', risk: 'high'));
    await h.engine.connect();
    await Harness.until(
      () async => (await h.engine.inbox.item('a1')) != null,
      reason: 'item in the inbox',
    );
    final item = (await h.engine.inbox.item('a1'))!;
    expect(item.risk, 'high');
    expect(item.status, InboxStatus.pending);

    await actions.allowOnce('a1');
    // Optimistic: resolved at once, before the server heard.
    expect((await h.engine.inbox.item('a1'))!.status, InboxStatus.resolved);

    await Harness.until(
      () async => h.mock.inboxItems.single['status'] == 'resolved',
      reason: 'the server to be told',
    );
    expect(h.mock.inboxItems.single['resolution'], {'choice': 'once'});
    expect((await h.engine.inbox.item('a1'))!.status, InboxStatus.resolved);
  });

  test('Always allow and Deny send their choices', () async {
    h.mock.inboxItems
      ..add(approval('a1'))
      ..add(approval('a2'));
    await h.engine.connect();
    await Harness.until(
      () async => (await h.engine.inbox.item('a2')) != null,
      reason: 'items',
    );
    await actions.alwaysAllow('a1');
    await actions.deny('a2');
    await Harness.until(
      () async => h.mock.inboxItems.every((i) => i['status'] == 'resolved'),
      reason: 'both answered',
    );
    expect(h.mock.inboxItems.map((i) => i['resolution']), [
      {'choice': 'always'},
      {'choice': 'deny'},
    ]);
  });

  test('approval expires while offline: Expired, then Retry', () async {
    h.mock.inboxItems.add(
      approval('a1', expiresIn: const Duration(milliseconds: 1500)),
    );
    await h.engine.connect();
    await Harness.until(
      () async => (await h.engine.inbox.item('a1')) != null,
      reason: 'item',
    );

    // The phone goes offline, and the time runs out while it is away.
    await h.engine.disconnect();
    await h.mock.stop();
    await Future<void>.delayed(const Duration(milliseconds: 1600));
    h.mock.inboxItems.single['status'] = 'expired';
    await h.mock.start();
    await h.engine.connect();

    await Harness.until(
      () async =>
          (await h.engine.inbox.item('a1'))!.status == InboxStatus.expired,
      reason: 'the card to become expired',
    );

    await actions.retry('a1');
    expect(h.mock.requests.last.path, '/inbox/a1/retry');
    expect((await h.engine.inbox.item('a1'))!.status, InboxStatus.superseded);
  });

  test('answering an expired approval is refused and shows Expired', () async {
    h.mock.inboxItems.add(
      approval('a1', expiresIn: const Duration(minutes: 5)),
    );
    await h.engine.connect();
    await Harness.until(
      () async => (await h.engine.inbox.item('a1')) != null,
      reason: 'item',
    );
    // The server's clock passed expiresAt; the app has not heard yet.
    h.mock.inboxItems.single['expiresAt'] = DateTime.now()
        .toUtc()
        .subtract(const Duration(seconds: 1))
        .toIso8601String();

    await actions.allowOnce('a1');
    await Harness.until(
      () async =>
          (await h.engine.inbox.item('a1'))!.status == InboxStatus.expired,
      reason: '410 to settle the card',
    );
  });

  test('an answer given offline is replayed when the phone is back', () async {
    h.mock.inboxItems.add(approval('a1'));
    await h.engine.connect();
    await Harness.until(
      () async => (await h.engine.inbox.item('a1')) != null,
      reason: 'item',
    );
    await h.engine.disconnect();
    await h.mock.stop();

    await actions.deny('a1');
    expect((await h.engine.inbox.item('a1'))!.status, InboxStatus.resolved);

    await h.mock.start();
    await h.engine.connect();
    await Harness.until(
      () async => h.mock.inboxItems.single['status'] == 'resolved',
      reason: 'the queued answer to be sent',
    );
    expect(h.mock.inboxItems.single['resolution'], {'choice': 'deny'});
  });

  test('clarify answers: free text and a choice', () async {
    h.mock.inboxItems
      ..add({
        ...approval('c1'),
        'kind': 'clarify',
        'payload': {'question': 'Which folder?'},
      })
      ..add({
        ...approval('c2'),
        'kind': 'clarify',
        'payload': {
          'question': 'Which one?',
          'choices': [
            {'id': 'a', 'label': 'Docs'},
          ],
        },
      });
    await h.engine.connect();
    await Harness.until(
      () async => (await h.engine.inbox.item('c2')) != null,
      reason: 'items',
    );
    await actions.answer('c1', 'docs');
    await actions.choose('c2', 'a');
    await Harness.until(
      () async => h.mock.inboxItems.every((i) => i['status'] == 'resolved'),
      reason: 'answers sent',
    );
    expect(h.mock.inboxItems.map((i) => i['resolution']), [
      {'answer': 'docs'},
      {'choiceId': 'a'},
    ]);
  });

  test(
    'an unanswerable item arrives flagged and can only be dismissed',
    () async {
      h.mock.inboxItems.add(approval('u1', status: 'unanswerable'));
      await h.engine.connect();
      await Harness.until(
        () async => (await h.engine.inbox.item('u1')) != null,
        reason: 'item',
      );
      final item = (await h.engine.inbox.item('u1'))!;
      expect(item.answerable, isFalse);
      expect(item.status, InboxStatus.unanswerable);
    },
  );
}
