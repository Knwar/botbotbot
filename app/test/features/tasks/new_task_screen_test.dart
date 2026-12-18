import 'package:botbotbot/features/tasks/application/tasks_providers.dart';
import 'package:botbotbot/features/tasks/presentation/new_task_screen.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'task_test_support.dart';

/// New task at `/new`, edit at `/edit`; the thread is a stand-in that shows
/// which task it opened.
GoRouter _router(String initial, {String? prompt}) => GoRouter(
  initialLocation: initial,
  routes: [
    GoRoute(
      path: '/new',
      builder: (context, state) =>
          NewTaskScreen(botId: 'default', prompt: prompt),
    ),
    GoRoute(
      path: '/edit',
      builder: (context, state) =>
          const NewTaskScreen(botId: 'default', taskId: 'j1'),
    ),
    GoRoute(
      path: '/bots/:botId/tasks/:taskId',
      builder: (context, state) =>
          Text('thread ${state.pathParameters['taskId']}'),
    ),
  ],
);

final _models = {
  'default': {
    'provider': 'openrouter',
    'model': 'big/model',
    'providerName': 'OpenRouter',
    'bots': ['default'],
  },
  'scheduled': {'mode': 'default'},
  'providers': [
    {
      'id': 'openrouter',
      'name': 'OpenRouter',
      'kind': 'key',
      'status': 'connected',
      'keyName': 'OPENROUTER_API_KEY',
      'models': ['big/model', 'small/model'],
      'isDefault': true,
    },
  ],
  'botsOnOtherModel': <Object>[],
};

void main() {
  late FakeCompanion server;

  setUp(() {
    server = FakeCompanion({
      'GET /bots': (_) => [botJson()],
      'POST /bots/default/tasks': (_) => taskJson(id: 'j9'),
      'GET /bots/default/tasks/j1': (_) => taskJson(
        schedule: {
          'kind': 'interval',
          'display': 'every 120m',
          'expr': null,
          'minutes': 120,
          'runAt': null,
        },
        model: 'small/model',
        modelProvider: 'openrouter',
      ),
      'PATCH /bots/default/tasks/j1': (_) => taskJson(),
      'GET /models': (_) => _models,
    });
  });

  Future<void> pump(WidgetTester tester, GoRouter router) => pumpTaskApp(
    tester,
    router: router,
    // Tall enough for the whole form.
    size: const Size(390, 1500),
    overrides: [
      server.override,
      deviceTimeZoneProvider.overrideWithValue('Europe/Paris'),
    ],
  );

  testWidgets('a new weekdays task is saved and its thread opens', (
    tester,
  ) async {
    await pump(tester, _router('/new'));

    expect(find.text('New task'), findsOneWidget);
    expect(find.text('What should Scout do?'), findsOneWidget);
    // Save waits for words.
    final save = find.byKey(const ValueKey('task-save'));
    expect(tester.widget<FilledButton>(save).onPressed, isNull);

    await tester.enterText(
      find.byKey(const ValueKey('task-prompt')),
      'Check the Hermes release notes.\nSummarise what matters.',
    );
    await tester.tap(find.text('Weekdays'));
    await tester.pump();
    expect(find.text('0 8 * * 1-5'), findsOneWidget);
    await tester.tap(find.text('Every run'));
    await tester.tap(find.byKey(const ValueKey('task-run-now')));
    await tester.pump();

    await tester.tap(save);
    await tester.pumpAndSettle();

    final body = FakeCompanion.body(
      server.sent('POST /bots/default/tasks').single,
    );
    expect(body, {
      'name': 'Check the Hermes release notes.',
      'prompt': 'Check the Hermes release notes.\nSummarise what matters.',
      'schedule': '0 8 * * 1-5',
      'timezone': 'Europe/Paris',
      'reportTo': 'thread',
      'notify': 'always',
      'runNow': true,
    });
    expect(find.text('thread j9'), findsOneWidget);
  });

  testWidgets('once in an hour, from a chat message', (tester) async {
    await pump(tester, _router('/new', prompt: 'Water the plants'));

    expect(find.text('Water the plants'), findsOneWidget);
    await tester.tap(find.text('Once'));
    await tester.pump();
    await tester.tap(find.text('In 1 hour'));
    await tester.enterText(find.byKey(const ValueKey('task-name')), 'Plants');
    await tester.tap(find.byKey(const ValueKey('task-save')));
    await tester.pumpAndSettle();

    final body = FakeCompanion.body(
      server.sent('POST /bots/default/tasks').single,
    );
    expect(body['schedule'], '60m');
    expect(body['name'], 'Plants');
    expect(body.containsKey('runNow'), isFalse);
  });

  testWidgets('a refusal shows the server\'s words and stays', (tester) async {
    server.routes['POST /bots/default/tasks'] = (_) =>
        refusal('That schedule is not one Hermes understands.');
    await pump(tester, _router('/new'));

    await tester.enterText(find.byKey(const ValueKey('task-prompt')), 'x');
    await tester.tap(find.text('Custom'));
    await tester.pump();
    await tester.enterText(
      find.byKey(const ValueKey('task-custom')),
      'every blue moon',
    );
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('task-save')));
    await tester.pumpAndSettle();

    expect(
      FakeCompanion.body(
        server.sent('POST /bots/default/tasks').single,
      )['schedule'],
      'every blue moon',
    );
    expect(
      find.text('That schedule is not one Hermes understands.'),
      findsOneWidget,
    );
    expect(find.text('New task'), findsOneWidget);
  });

  testWidgets('editing loads the task and saves a change of model', (
    tester,
  ) async {
    await pump(tester, _router('/edit'));

    expect(find.text('Edit task'), findsOneWidget);
    expect(find.text('Check the release notes.'), findsOneWidget);
    expect(find.text('Every 2 hours'), findsOneWidget);
    expect(find.text('every 2h'), findsOneWidget);
    expect(find.text('small/model'), findsOneWidget);

    await tester.tap(find.byTooltip('More often'));
    await tester.pump();
    await tester.tap(find.text('Model'));
    await tester.pumpAndSettle();
    expect(find.text('big/model'), findsOneWidget);
    await tester.tap(find.text("Follow Scout's model"));
    await tester.pumpAndSettle();
    expect(find.text('Follows Scout'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('task-save')));
    await tester.pumpAndSettle();

    final body = FakeCompanion.body(
      server.sent('PATCH /bots/default/tasks/j1').single,
    );
    expect(body['schedule'], 'every 3h');
    // Empty: back to following the bot.
    expect(body['model'], '');
    expect(body.containsKey('modelProvider'), isFalse);
    expect(find.text('thread j1'), findsOneWidget);
  });

  testWidgets('a task that cannot be loaded says so', (tester) async {
    server.routes['GET /bots/default/tasks/j1'] = (_) =>
        refusal('No such task.', status: 404);
    await pump(tester, _router('/edit'));

    expect(find.text('No such task.'), findsOneWidget);
    expect(find.text('Try again'), findsOneWidget);
  });
}
