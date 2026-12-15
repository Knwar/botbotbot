import 'package:botbotbot/data/providers.dart';
import 'package:botbotbot/features/inbox/application/inbox_providers.dart';
import 'package:botbotbot/features/inbox/presentation/inbox_payload.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../test_support/mock_companion/harness.dart';

// What /inbox shows is `openInboxProvider`: an item the mock companion serves
// reaches it through the sync engine and Drift, and its payload is read in the
// shape the companion sends (companion/src/events/normaliser.ts `payloadOf`:
// Hermes's request fields, flat).
//
// No testWidgets here: it would install the test binding, which answers
// every real HTTP request with a fake 400.
void main() {
  late Harness h;
  late ProviderContainer container;

  setUp(() async {
    h = await Harness.start();
    container = ProviderContainer(
      overrides: [syncEngineProvider.overrideWithValue(h.engine)],
    );
  });
  tearDown(() async {
    container.dispose();
    await h.dispose();
  });

  Map<String, Object?> item(
    String id,
    String kind,
    Map<String, Object?> payload,
  ) => {
    'id': id,
    'botId': 'default',
    'runId': 'r1',
    'kind': kind,
    'summary': 'summary of $id',
    'payload': payload,
    'risk': 'low',
    'status': 'pending',
    'answerable': true,
    'expiresAt': DateTime.now()
        .toUtc()
        .add(const Duration(minutes: 10))
        .toIso8601String(),
  };

  test('items from the companion show on /inbox, payloads read', () async {
    h.mock.inboxItems
      ..add(
        item('a1', 'approval', {
          'command': 'rm -rf build/',
          'description': 'Clean the build folder',
          'choices': ['once', 'session', 'always', 'deny'],
          'prompt_id': 'p1',
          'execution_generation': 1,
        }),
      )
      ..add(
        item('c1', 'clarify', {
          'question': 'Which branch?',
          'choices': ['main', 'dev'],
          'prompt_id': 'p2',
        }),
      );
    final sub = container.listen(openInboxProvider, (_, _) {});
    addTearDown(sub.close);
    await h.engine.connect();

    await Harness.until(
      () async => (container.read(openInboxProvider).value ?? []).length == 2,
      reason: 'both items on /inbox',
    );
    final items = {
      for (final i in container.read(openInboxProvider).value!) i.id: i,
    };

    final approval = InboxPayload.parse(items['a1']!.payload);
    expect(approval.inputs.single.value, 'rm -rf build/');
    expect(approval.inputs.single.label, isNull, reason: 'the command input');
    expect(approval.description, 'Clean the build folder');
    // Hermes's answer options on an approval are not clarify choices.
    expect(items['a1']!.kind, 'approval');

    final clarify = InboxPayload.parse(items['c1']!.payload);
    expect(clarify.question, 'Which branch?');
    expect(clarify.choices.map((c) => c.id), ['main', 'dev']);
  });
}
