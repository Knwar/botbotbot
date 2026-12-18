import 'package:botbotbot/features/webhooks/application/webhooks_providers.dart';
import 'package:botbotbot/features/webhooks/presentation/new_webhook_screen.dart';
import 'package:botbotbot/features/webhooks/presentation/webhooks_screen.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../control/control_support.dart';

Map<String, Object?> hook(
  String name, {
  bool enabled = true,
  String deliver = 'ntfy',
  String? url,
  String? lastRunAt,
  String prompt = 'Issue {issue.title}',
}) => {
  'name': name,
  'description': 'From GitHub',
  'prompt': prompt,
  'deliver': deliver,
  'deliverOnly': false,
  'events': ['issues'],
  'signature': 'github',
  'createdAt': '2026-12-01T10:00:00Z',
  'enabled': enabled,
  'secretSet': true,
  'path': '/webhooks/$name',
  'url': url,
  'botId': 'default',
  'lastRunAt': lastRunAt,
};

Map<String, Object?> hooksJson({
  bool enabled = true,
  String? publicBaseUrl,
  List<Map<String, Object?>> subscriptions = const [],
  List<Map<String, Object?>> runs = const [],
}) => {
  'enabled': enabled,
  'botId': 'default',
  'publicBaseUrl': publicBaseUrl,
  'listenerPort': 8644,
  'subscriptions': subscriptions,
  'runs': runs,
};

void main() {
  late FakeCompanion companion;
  late Map<String, Object?> state;
  late List<String> shared;

  setUp(() {
    shared = [];
    state = hooksJson(
      subscriptions: [hook('github-issues')],
      runs: [
        {
          'botId': 'default',
          'route': 'github-issues',
          'sessionId': 'w1',
          'title': null,
          'startedAt': DateTime.now()
              .subtract(const Duration(minutes: 3))
              .toUtc()
              .toIso8601String(),
          'endedAt': null,
          'preview': 'New issue: login fails',
        },
      ],
    );
    companion = FakeCompanion({
      'GET /bots': (_) => bots,
      'GET /webhooks': (_) => state,
      'POST /webhooks/enable': (_) => {
        'enabled': true,
        'restartRequired': true,
      },
      'PUT /webhooks/github-issues/enabled': (o) => {
        'name': 'github-issues',
        'enabled': false,
      },
      'DELETE /webhooks/github-issues': (_) => noContent(),
      'POST /webhooks': (o) => {
        'webhook': hook('deploys', url: null),
        'secret': 'whsec_once',
      },
    });
  });

  Future<void> pump(WidgetTester tester, {String? botId}) => pumpControl(
    tester,
    WebhooksScreen(botId: botId),
    companion: companion,
    overrides: [
      shareTextProvider.overrideWithValue((t) async => shared.add(t)),
    ],
  );

  testWidgets('off: says so and turns them on', (tester) async {
    state = hooksJson(enabled: false);
    await pump(tester);

    expect(find.byKey(const ValueKey('webhooks-off')), findsOneWidget);
    expect(find.byKey(const ValueKey('webhooks-add')), findsNothing);
    state = hooksJson();
    await tester.tap(find.byKey(const ValueKey('webhooks-enable')));
    await tester.pumpAndSettle();

    expect(companion.callsTo('POST /webhooks/enable'), hasLength(1));
    expect(find.text('Webhooks turned on'), findsOneWidget);
    expect(find.byKey(const ValueKey('webhooks-off')), findsNothing);
    expect(find.byKey(const ValueKey('webhooks-add')), findsOneWidget);
    await tester.scrollUntilVisible(
      find.textContaining('No webhooks yet'),
      200,
    );
    expect(find.textContaining('No webhooks yet'), findsOneWidget);
  });

  testWidgets('lists webhooks and runs, explains reachability', (tester) async {
    await pump(tester);

    expect(find.textContaining('starts a run of Hermes'), findsOneWidget);
    expect(find.byKey(const ValueKey('webhooks-reach')), findsOneWidget);
    expect(find.text('ONLY REACHABLE ON THE MACHINE'), findsOneWidget);
    expect(find.textContaining('port 8644'), findsOneWidget);
    expect(find.text('1 WEBHOOK'), findsOneWidget);
    expect(find.text('github-issues'), findsOneWidget);
    expect(find.text('This app'), findsOneWidget);
    expect(find.text('WEBHOOK RUNS'), findsOneWidget);
    expect(find.text('Hermes · New issue: login fails'), findsOneWidget);
    expect(find.byKey(const ValueKey('webhooks-other-bot')), findsNothing);

    await tester.tap(find.byKey(const ValueKey('webhook-run-w1')));
    await tester.pumpAndSettle();
    expect(find.text('route:/bots/default?session=w1'), findsOneWidget);
  });

  testWidgets('a public address shows full URLs', (tester) async {
    state = hooksJson(
      publicBaseUrl: 'https://hooks.example.ts.net',
      subscriptions: [
        hook(
          'github-issues',
          url: 'https://hooks.example.ts.net/webhooks/github-issues',
        ),
      ],
    );
    await pump(tester);

    expect(find.text('REACHABLE ADDRESS'), findsOneWidget);
    await tester.tap(find.text('github-issues'));
    await tester.pumpAndSettle();
    expect(
      find.text('https://hooks.example.ts.net/webhooks/github-issues'),
      findsOneWidget,
    );
    await tester.tap(find.byKey(const ValueKey('webhook-share')));
    await tester.pumpAndSettle();
    expect(shared, ['https://hooks.example.ts.net/webhooks/github-issues']);
  });

  testWidgets('from another bot, says Hermes runs them as the main bot', (
    tester,
  ) async {
    await pump(tester, botId: 'scout');

    expect(find.byKey(const ValueKey('webhooks-other-bot')), findsOneWidget);
    expect(find.textContaining('as Hermes, not as Scout'), findsOneWidget);
  });

  testWidgets('switches one off', (tester) async {
    await pump(tester);

    state = hooksJson(subscriptions: [hook('github-issues', enabled: false)]);
    await tester.tap(dsSwitch('Webhook github-issues on'));
    await tester.pumpAndSettle();

    expect(
      companion.callsTo('PUT /webhooks/github-issues/enabled').single.body,
      {'enabled': false},
    );
    expect(switchOn(tester, 'Webhook github-issues on'), isFalse);
  });

  testWidgets('details, then delete after asking', (tester) async {
    await pump(tester);

    await tester.tap(find.text('github-issues'));
    await tester.pumpAndSettle();
    expect(find.text('/webhooks/github-issues'), findsOneWidget);
    expect(find.text('Issue {issue.title}'), findsOneWidget);
    expect(find.text('Set (shown once when made)'), findsOneWidget);
    expect(find.text('github'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('webhook-delete')));
    await tester.pumpAndSettle();
    expect(find.text('Delete github-issues?'), findsOneWidget);
    state = hooksJson();
    await tester.tap(find.widgetWithText(FilledButton, 'Delete'));
    await tester.pumpAndSettle();

    expect(companion.callsTo('DELETE /webhooks/github-issues'), hasLength(1));
    await tester.scrollUntilVisible(
      find.textContaining('No webhooks yet'),
      200,
    );
    expect(find.textContaining('No webhooks yet'), findsOneWidget);
  });

  testWidgets('adds one and shows its secret once', (tester) async {
    await pump(tester);

    await tester.tap(find.byKey(const ValueKey('webhooks-add')));
    await tester.pumpAndSettle();
    expect(find.text('New webhook'), findsOneWidget);
    Finder create() => find.byKey(const ValueKey('webhook-create'));
    expect(tester.widget<TextButton>(create()).onPressed, isNull);

    await tester.enterText(
      find.byKey(const ValueKey('webhook-name')),
      'Bad Name!',
    );
    await tester.pump();
    expect(
      find.textContaining('starting with a letter or digit'),
      findsOneWidget,
    );

    await tester.enterText(
      find.byKey(const ValueKey('webhook-name')),
      'Deploys',
    );
    await tester.enterText(
      find.byKey(const ValueKey('webhook-prompt')),
      'Deploy finished: {status}',
    );
    await tester.enterText(
      find.byKey(const ValueKey('webhook-events')),
      'deployment, ,push',
    );
    await tester.pump();
    expect(tester.widget<TextButton>(create()).onPressed, isNotNull);

    state = hooksJson(subscriptions: [hook('github-issues'), hook('deploys')]);
    await tester.tap(create());
    await tester.pumpAndSettle();

    expect(companion.callsTo('POST /webhooks').single.body, {
      'name': 'deploys',
      'prompt': 'Deploy finished: {status}',
      'deliver': 'ntfy',
      'events': ['deployment', 'push'],
      'signature': 'generic',
    });
    expect(find.byKey(const ValueKey('webhook-secret-dialog')), findsOneWidget);
    expect(find.text('whsec_once'), findsOneWidget);
    expect(find.text('/webhooks/deploys'), findsWidgets);

    await tester.tap(find.byKey(const ValueKey('webhook-secret-share')));
    await tester.pumpAndSettle();
    expect(shared.single, contains('whsec_once'));
    expect(shared.single, contains('/webhooks/deploys'));

    await tester.tap(find.byKey(const ValueKey('webhook-secret-done')));
    await tester.pumpAndSettle();
    expect(find.text('2 WEBHOOKS'), findsOneWidget);
    expect(find.text('whsec_once'), findsNothing);
  });

  testWidgets('a platform delivery asks for a chat id; a refusal says why', (
    tester,
  ) async {
    companion.routes['POST /webhooks'] = (_) =>
        problem(409, 'webhook_exists', detail: 'A webhook has that name.');
    await pump(tester);

    await tester.tap(find.byKey(const ValueKey('webhooks-add')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const ValueKey('webhook-name')), 'ci');
    await tester.enterText(find.byKey(const ValueKey('webhook-prompt')), 'Hi');
    expect(find.byKey(const ValueKey('webhook-chat-id')), findsNothing);
    await tester.tap(find.byKey(const ValueKey('webhook-deliver')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Telegram').last);
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('webhook-chat-id')),
      '-100123',
    );
    await tester.tap(find.byKey(const ValueKey('webhook-create')));
    await tester.pumpAndSettle();

    final body = companion.callsTo('POST /webhooks').single.body! as Map;
    expect(body['deliver'], 'telegram');
    expect(body['deliverChatId'], '-100123');
    expect(find.text('A webhook has that name.'), findsOneWidget);
    expect(find.byType(NewWebhookScreen), findsOneWidget);
  });

  test('names are made the way Hermes keeps them', () {
    expect(webhookName('  My Deploys '), 'my-deploys');
    expect(webhookNameOk('my-deploys'), isTrue);
    expect(webhookNameOk('-x'), isFalse);
    expect(webhookNameOk('a/b'), isFalse);
    expect(webhookNameOk(''), isFalse);
  });
}
