import 'package:botbotbot/data/repositories/inbox_repository.dart';
import 'package:botbotbot/data/sync/outbox.dart';
import 'package:botbotbot/features/activity/presentation/activity_screen.dart';
import 'package:botbotbot/features/inbox/application/inbox_actions.dart';
import 'package:botbotbot/features/inbox/application/inbox_providers.dart';
import 'package:dio/dio.dart' show ResponseBody;
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../data/support/fakes.dart';
import 'tasks/task_test_support.dart';

GoRouter _router() => GoRouter(
  initialLocation: '/activity',
  routes: [
    GoRoute(
      path: '/activity',
      builder: (context, state) => const ActivityScreen(),
    ),
    GoRoute(
      path: '/bots/:botId',
      builder: (context, state) => Text(
        'chat ${state.pathParameters['botId']}/'
        '${state.uri.queryParameters['session']}',
      ),
    ),
    GoRoute(
      path: '/bots/:botId/tasks/:taskId',
      builder: (context, state) => Text(
        'thread ${state.pathParameters['botId']}/'
        '${state.pathParameters['taskId']}',
      ),
    ),
  ],
);

void main() {
  final now = DateTime.now();
  late FakeCompanion server;
  late Map<String, Object?> activity;

  setUp(() {
    activity = {
      'running': [
        {
          'botId': 'scout',
          'taskId': 'scan',
          'name': 'Competitor repo scan',
          'startedAt': now.toUtc().toIso8601String(),
          'sessionId': 's1',
          'step': 4,
          'steps': 9,
        },
      ],
      'upNext': [
        {
          'botId': 'default',
          'taskId': 'wrap',
          'name': 'Evening wrap-up',
          'at': now.add(const Duration(hours: 1)).toUtc().toIso8601String(),
        },
      ],
      'recent': [
        {
          'sessionId': 'r1',
          'taskId': 'brief',
          'botId': 'default',
          'status': 'done',
          'startedAt': now
              .subtract(const Duration(hours: 1))
              .toUtc()
              .toIso8601String(),
          'endedAt': null,
          'durationSec': 41,
          'summary': 'Three meetings today.\nMore below.',
          'error': null,
          'name': 'Morning brief',
        },
        {
          'sessionId': 'r2',
          'taskId': 'release',
          'botId': 'scout',
          'status': 'failed',
          'startedAt': now
              .subtract(const Duration(hours: 2))
              .toUtc()
              .toIso8601String(),
          'endedAt': null,
          'durationSec': null,
          'summary': null,
          'error': 'The model provider timed out.',
          'name': 'Release watch',
        },
      ],
      'webhookRuns': <Object>[],
    };
    server = FakeCompanion({
      'GET /bots': (_) => [
        botJson(name: 'Hermes'),
        botJson(id: 'scout', name: 'Scout'),
      ],
      'GET /activity': (_) => activity,
    });
  });

  Future<void> pump(WidgetTester tester, {List<Override>? inbox}) =>
      pumpTaskApp(
        tester,
        router: _router(),
        overrides: [
          server.override,
          ...?inbox,
          if (inbox == null)
            openInboxProvider.overrideWith((ref) => Stream.value([])),
        ],
      );

  testWidgets('running, up next and recent; a row opens its thread', (
    tester,
  ) async {
    await pump(tester);

    expect(find.text('Activity'), findsOneWidget);
    expect(find.text('RUNNING · 1'), findsOneWidget);
    expect(find.text('Competitor repo scan'), findsOneWidget);
    expect(find.text('Step 4 of 9'), findsOneWidget);
    expect(find.text('UP NEXT'), findsOneWidget);
    expect(find.text('Evening wrap-up'), findsOneWidget);
    expect(find.text('Hermes'), findsOneWidget);
    expect(find.text('RECENT'), findsOneWidget);
    expect(find.text('Morning brief'), findsOneWidget);
    expect(find.text('Hermes · 41 s · Three meetings today.'), findsOneWidget);
    expect(find.text('Done'), findsOneWidget);
    expect(find.text('Scout · The model provider timed out.'), findsOneWidget);
    expect(find.text('Failed'), findsOneWidget);
    expect(find.textContaining('NEEDS YOU'), findsNothing);

    await tester.tap(find.text('Release watch'));
    await tester.pumpAndSettle();
    expect(find.text('thread scout/release'), findsOneWidget);
  });

  testWidgets('nothing at all shows the empty state', (tester) async {
    activity = {'running': [], 'upNext': [], 'recent': [], 'webhookRuns': []};
    await pump(tester);

    expect(find.text('Nothing scheduled'), findsOneWidget);
  });

  testWidgets('webhook runs show on their own and open their chat', (
    tester,
  ) async {
    activity = {
      'running': [],
      'upNext': [],
      'recent': [],
      'webhookRuns': [
        {
          'botId': 'default',
          'route': 'github-issues',
          'sessionId': 'w1',
          'title': null,
          'startedAt': now
              .subtract(const Duration(minutes: 5))
              .toUtc()
              .toIso8601String(),
          'endedAt': null,
          'preview': 'New issue: login fails',
        },
      ],
    };
    await pump(tester);

    expect(find.text('Nothing scheduled'), findsNothing);
    expect(find.text('WEBHOOK RUNS'), findsOneWidget);
    expect(find.text('Webhook github-issues'), findsOneWidget);
    expect(find.text('Hermes · New issue: login fails'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('webhook-run-w1')));
    await tester.pumpAndSettle();
    expect(find.text('chat default/w1'), findsOneWidget);
  });

  testWidgets('pull to refresh reloads', (tester) async {
    await pump(tester);
    expect(server.sent('GET /activity'), hasLength(1));

    await tester.fling(
      find.text('Competitor repo scan'),
      const Offset(0, 400),
      1000,
    );
    await tester.pumpAndSettle();
    expect(server.sent('GET /activity'), hasLength(2));
  });

  testWidgets('an error says so, with a retry', (tester) async {
    server.routes['GET /activity'] = (_) =>
        refusal('Hermes is not answering.', status: 409);
    await pump(tester);

    expect(find.text('Could not load activity'), findsOneWidget);
    expect(find.text('Hermes is not answering.'), findsOneWidget);

    server.routes['GET /activity'] = (_) => activity;
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    expect(find.text('Competitor repo scan'), findsOneWidget);
  });

  testWidgets('what needs the user comes first, as inbox cards', (
    tester,
  ) async {
    final db = memoryDatabase();
    addTearDown(db.close);
    final repo = InboxRepository(db, OutboxStore(db));
    await tester.runAsync(
      () => repo.mergePending([
        item(
          'i1',
          botId: 'scout',
          sessionId: 's1',
          expiresAt: now.add(const Duration(minutes: 10)),
        ),
      ]),
    );
    await pump(
      tester,
      inbox: [
        openInboxProvider.overrideWith((ref) => repo.watchOpen()),
        inboxRepositoryProvider.overrideWithValue(repo),
        inboxActionsProvider.overrideWithValue(
          InboxActions(inbox: repo, gateway: FakeGateway()),
        ),
      ],
    );
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 30)),
    );
    await tester.pump();

    expect(find.text('NEEDS YOU · 1'), findsOneWidget);
    expect(find.textContaining('rm -rf build/'), findsWidgets);
    // Which bot asked, where (the running task's session), and a link there.
    expect(find.text('Scout · From Competitor repo scan'), findsOneWidget);
    await tester.tap(find.text('Open task'));
    await tester.pumpAndSettle();
    expect(find.text('thread scout/scan'), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(milliseconds: 10));
  });
  testWidgets('someone asking to message a bot waits in Needs you', (
    tester,
  ) async {
    var asking = [
      {
        'botId': 'scout',
        'platform': 'telegram',
        'requestId': 'r1',
        'userId': '5550',
        'userName': 'Ana',
        'firstSeenAt': now.toUtc().toIso8601String(),
      },
    ];
    server.routes['GET /pairing-requests'] = (_) => asking;
    server.routes['POST /bots/scout/messaging/access/approve'] = (_) {
      asking = [];
      return ResponseBody.fromString('', 204);
    };
    await pump(tester);

    expect(find.text('NEEDS YOU · 1'), findsOneWidget);
    expect(find.text('Ana wants to message Scout on Telegram'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('pairing-approve-r1')));
    await tester.pumpAndSettle();

    final sent = server.sent('POST /bots/scout/messaging/access/approve');
    expect(FakeCompanion.body(sent.single), {
      'platform': 'telegram',
      'requestId': 'r1',
    });
    expect(find.textContaining('NEEDS YOU'), findsNothing);
  });
}
