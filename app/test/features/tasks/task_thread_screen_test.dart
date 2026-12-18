import 'package:botbotbot/data/db/app_database.dart';
import 'package:botbotbot/data/providers.dart';
import 'package:botbotbot/data/remote/companion_gateway.dart';
import 'package:botbotbot/data/remote/providers.dart';
import 'package:botbotbot/data/sync/sync_engine.dart';
import 'package:botbotbot/features/tasks/presentation/task_thread_screen.dart';
import 'package:dio/dio.dart' show RequestOptions;
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/support/fake_adapter.dart';
import '../../data/support/fakes.dart';
import 'task_test_support.dart';

const _serverId = 'http://x.test';

class _Url extends ServerUrl {
  @override
  Future<String?> build() async => _serverId;
}

GoRouter _router() => GoRouter(
  initialLocation: '/bots/default/tasks/j1',
  routes: [
    GoRoute(
      path: '/activity',
      builder: (context, state) => const Text('activity'),
    ),
    GoRoute(
      path: '/bots/:botId/tasks/:taskId',
      builder: (context, state) => TaskThreadScreen(
        botId: state.pathParameters['botId']!,
        taskId: state.pathParameters['taskId']!,
      ),
      routes: [
        GoRoute(path: 'edit', builder: (context, state) => const Text('edit')),
      ],
    ),
  ],
);

/// Lets drift's stream queries and the widgets catch up.
Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 5; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 30)),
    );
    await tester.pump(const Duration(milliseconds: 50));
  }
}

void main() {
  final now = DateTime.now();
  final tomorrow8 = DateTime(now.year, now.month, now.day + 1, 8);
  late FakeCompanion server;
  late Map<String, Object?> task;
  late List<Map<String, Object?>> runs;

  setUp(() {
    task = taskJson(nextRunAt: tomorrow8);
    runs = [
      runJson(
        sessionId: 'r3',
        startedAt: now,
        status: 'failed',
        error: 'The model provider timed out.',
      ),
      runJson(
        sessionId: 'r2',
        startedAt: now.subtract(const Duration(days: 1)),
        summary: '**New release** found: pairing and push changed.',
      ),
      runJson(
        sessionId: 'r1',
        startedAt: now.subtract(const Duration(days: 1, minutes: 1)),
        status: 'silent',
      ),
    ];
    server = FakeCompanion({
      'GET /bots': (_) => [botJson()],
      'GET /bots/default/tasks/j1': (_) => task,
      'GET /bots/default/tasks/j1/runs': (_) => runs,
      'POST /bots/default/tasks/j1/run': (_) => task,
      'PATCH /bots/default/tasks/j1': (RequestOptions o) {
        final b = FakeCompanion.body(o);
        task = {...task, ...b, if (b['enabled'] == false) 'state': 'paused'};
        return task;
      },
      'DELETE /bots/default/tasks/j1': (_) => jsonBody(204),
      'GET /activity': (_) => {
        'running': <Object>[],
        'upNext': <Object>[],
        'recent': <Object>[],
        'webhookRuns': <Object>[],
      },
    });
  });

  Future<void> pump(WidgetTester tester, {List<Override> more = const []}) =>
      pumpTaskApp(
        tester,
        router: _router(),
        overrides: [
          server.override,
          serverUrlProvider.overrideWith(_Url.new),
          ...more,
        ],
      );

  testWidgets('shows the task, its schedule and its runs by day', (
    tester,
  ) async {
    await pump(tester);

    expect(find.text('Release watch'), findsOneWidget);
    expect(find.text('Scout · every day at 8:00 AM'), findsOneWidget);
    expect(
      find.text('Next run tomorrow at 8:00 AM · 6 runs so far'),
      findsOneWidget,
    );
    expect(find.text('Today'), findsOneWidget);
    expect(find.text('Yesterday'), findsOneWidget);
    expect(find.text('The model provider timed out.'), findsOneWidget);
    expect(
      find.textContaining('New release', findRichText: true),
      findsOneWidget,
    );
    expect(find.textContaining('Done in 41 s'), findsOneWidget);
    expect(find.textContaining('Nothing new'), findsOneWidget);
    expect(find.text('Reply about this task'), findsOneWidget);

    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();
    expect(server.sent('POST /bots/default/tasks/j1/run'), hasLength(1));
    expect(find.text('Starting within a minute.'), findsOneWidget);
  });

  testWidgets('pause, then edit', (tester) async {
    await pump(tester);

    await tester.tap(find.byKey(const ValueKey('task-pause')));
    await tester.pumpAndSettle();
    expect(
      FakeCompanion.body(server.sent('PATCH /bots/default/tasks/j1').single),
      {'enabled': false},
    );
    expect(find.text('Resume'), findsOneWidget);
    expect(find.text('Paused · 6 runs so far'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('task-edit')));
    await tester.pumpAndSettle();
    expect(find.text('edit'), findsOneWidget);
  });

  testWidgets('delete asks first, then leaves the thread', (tester) async {
    await pump(tester);

    await tester.tap(find.byTooltip('More'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete task'));
    await tester.pumpAndSettle();
    expect(find.text('Delete Release watch?'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('task-delete-confirm')));
    await tester.pumpAndSettle();

    expect(server.sent('DELETE /bots/default/tasks/j1'), hasLength(1));
    expect(find.text('activity'), findsOneWidget);
  });

  testWidgets('no runs yet, and a refusal from Run now', (tester) async {
    runs = [];
    server.routes['POST /bots/default/tasks/j1/run'] = (_) =>
        refusal('The scheduler is off.', status: 409);
    await pump(tester);

    expect(find.text('No runs yet'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('task-run')));
    await tester.pumpAndSettle();
    expect(find.text('The scheduler is off.'), findsOneWidget);
  });

  testWidgets('a running task offers Stop in place of Run now', (tester) async {
    task = taskJson(
      nextRunAt: tomorrow8,
      runningSince: now.subtract(const Duration(minutes: 2)).toIso8601String(),
    );
    server.routes['POST /bots/default/tasks/j1/stop'] = (_) => {
      'stopped': true,
    };
    await pump(tester);

    expect(find.byKey(const ValueKey('task-run')), findsNothing);
    await tester.tap(find.byKey(const ValueKey('task-stop')));
    await tester.pumpAndSettle();
    expect(server.sent('POST /bots/default/tasks/j1/stop'), hasLength(1));
    expect(find.text('Run stopped'), findsOneWidget);
  });

  testWidgets('Stop after the run ended says nothing was running', (
    tester,
  ) async {
    task = taskJson(nextRunAt: tomorrow8, runningSince: now.toIso8601String());
    server.routes['POST /bots/default/tasks/j1/stop'] = (_) => {
      'stopped': false,
    };
    await pump(tester);

    await tester.tap(find.byKey(const ValueKey('task-stop')));
    await tester.pumpAndSettle();
    expect(find.text('Nothing was running'), findsOneWidget);
  });

  testWidgets('a task that cannot be loaded says why', (tester) async {
    server.routes['GET /bots/default/tasks/j1'] = (_) =>
        refusal('No such task.', status: 404);
    await pump(tester);

    expect(find.text('No such task.'), findsOneWidget);
    expect(find.text('Try again'), findsOneWidget);
  });

  group('follow-up', () {
    late AppDatabase db;
    late FakeGateway gateway;
    late SyncEngine engine;

    setUp(() {
      db = memoryDatabase();
      gateway = FakeGateway();
      engine = SyncEngine(db: db, gateway: gateway, serverId: _serverId);
    });

    tearDown(() async {
      await Future<void>.delayed(const Duration(milliseconds: 50));
      await db.close();
    });

    testWidgets('the first reply makes the chat, with the task as context', (
      tester,
    ) async {
      await tester.runAsync(
        () => engine.servers.addServer(_serverId, _serverId),
      );
      await pump(
        tester,
        more: [
          syncEngineProvider.overrideWithValue(engine),
          gatewayProvider.overrideWithValue(gateway),
          capabilitiesProvider.overrideWith(
            (ref) async => const CapabilitiesDto(
              apiVersion: 1,
              companionVersion: '1.0.0',
              chatTransport: ChatTransport.chatStream,
            ),
          ),
        ],
      );
      addTearDown(() async {
        await tester.pumpWidget(const SizedBox());
        await _settle(tester);
      });

      await tester.enterText(
        find.byKey(const ValueKey('task-reply')),
        'Make it a checklist.',
      );
      await tester.pump();
      await tester.tap(find.byKey(const ValueKey('task-reply-send')));
      await _settle(tester);

      expect(gateway.calls, contains('createSession:default'));
      expect(
        FakeCompanion.body(server.sent('PATCH /bots/default/tasks/j1').single),
        {'chatSessionId': 'new'},
      );
      final sent = await tester.runAsync(
        () => (db.select(
          db.messages,
        )..where((m) => m.sessionId.equals('new'))).get(),
      );
      final text = sent!.single.content;
      expect(text, startsWith('About my task "Release watch".'));
      expect(text, contains('The model provider timed out.'));
      expect(text, endsWith('Make it a checklist.'));

      // The task now has its chat: the thread shows it below the runs.
      expect(find.text('FOLLOW-UP'), findsOneWidget);
      expect(find.byKey(const ValueKey('task-reply')), findsNothing);
      expect(find.text(text), findsOneWidget);
    });
  });
}
