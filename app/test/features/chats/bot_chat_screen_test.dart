import 'package:botbotbot/data/db/app_database.dart';
import 'package:botbotbot/data/providers.dart';
import 'package:botbotbot/data/remote/companion_gateway.dart';
import 'package:botbotbot/data/remote/providers.dart';
import 'package:botbotbot/data/sync/sync_engine.dart';
import 'package:botbotbot/features/bots/application/bots_providers.dart';
import 'package:botbotbot/features/chat/application/chat_providers.dart';
import 'package:botbotbot/features/chat/presentation/bot_chat_screen.dart';
import 'package:botbotbot/features/chat/presentation/threads_screen.dart';
import 'package:companion_api/companion_api.dart' as api;
import 'package:design_system/design_system.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/support/fakes.dart';
import 'chats_test_support.dart';

const _server = 'http://x.test';

void main() {
  late AppDatabase db;
  late FakeGateway gateway;
  late SyncEngine engine;
  late GoRouter router;

  setUp(() {
    db = memoryDatabase();
    gateway = FakeGateway();
    engine = SyncEngine(db: db, gateway: gateway, serverId: _server);
  });

  tearDown(() async {
    await Future<void>.delayed(const Duration(milliseconds: 50));
    await db.close();
  });

  /// Drift answers outside the fake clock.
  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 6; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 30)),
      );
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  List<Override> overrides({List<api.Task>? tasks, List<api.Bot>? bots}) => [
    serverUrlProvider.overrideWith(PairedUrl.new),
    syncEngineProvider.overrideWithValue(engine),
    gatewayProvider.overrideWithValue(gateway),
    capabilitiesProvider.overrideWith(
      (ref) async => const CapabilitiesDto(
        apiVersion: 1,
        companionVersion: '1.0.0',
        chatTransport: ChatTransport.chatStream,
      ),
    ),
    allBotsProvider.overrideWith(
      (ref) async =>
          bots ??
          [
            bot('default', 'Hermes'),
            bot('scout', 'Scout', role: 'Research analyst'),
          ],
    ),
    tasksProvider.overrideWith(
      (ref, botId) async =>
          tasks ??
          [
            api.Task.fromJson(taskJson(botId: 'scout', name: 'Release watch')),
            api.Task.fromJson(
              taskJson(
                id: 'j2',
                botId: 'scout',
                name: 'Weekly brief',
                chatSessionId: 'task-chat',
              ),
            ),
          ],
    ),
    activityProvider.overrideWith(
      (ref) async => activity(running: [running('scout', 'Release watch')]),
    ),
    botChatTargetProvider.overrideWith(
      (ref, botId) async => ChatTarget(
        serverId: _server,
        botId: botId,
        botName: 'Scout',
        sessionId: 'bot-chat',
      ),
    ),
  ];

  Future<void> pump(
    WidgetTester tester,
    String initial, {
    List<Override>? o,
  }) async {
    await tester.runAsync(() => engine.servers.addServer(_server, _server));
    router = testRouter(initial, {
      '/bots/:id': (s) => BotChatScreen(
        botId: s.pathParameters['id']!,
        sessionId: s.uri.queryParameters['session'],
      ),
      '/bots/:id/threads': (s) => ThreadsScreen(botId: s.pathParameters['id']!),
    });
    await pumpChatsApp(tester, overrides: o ?? overrides(), router: router);
    await settle(tester);
    addTearDown(() async {
      await tester.pumpWidget(const SizedBox());
      await settle(tester);
    });
  }

  group('BotChat', () {
    testWidgets('header, thread chips and the greeting of an empty Bot Chat', (
      tester,
    ) async {
      await pump(tester, '/bots/scout');

      expect(find.text('Scout'), findsOneWidget);
      expect(find.text('Research analyst · 1 task running'), findsOneWidget);
      expect(find.text('Bot Chat'), findsOneWidget);
      expect(find.text('Release watch'), findsOneWidget);
      expect(find.text('Weekly brief'), findsOneWidget);
      // Hermes has nothing in this session: the bot says hello.
      expect(gateway.calls, contains('transcript:bot-chat'));
      expect(find.textContaining("Hi, I'm Scout"), findsOneWidget);
    });

    testWidgets('the header opens the profile, the threads button Threads, '
        'a task chip its task', (tester) async {
      await pump(tester, '/bots/scout');

      await tester.tap(find.byKey(const ValueKey('bot-chat-profile')));
      await settle(tester);
      expect(landedAt('/bots/scout/profile'), findsOneWidget);
      router.pop();
      await settle(tester);

      await tester.tap(find.text('Release watch'));
      await settle(tester);
      expect(landedAt('/bots/scout/tasks/j1'), findsOneWidget);
      router.pop();
      await settle(tester);

      await tester.tap(find.byKey(const ValueKey('bot-chat-threads')));
      await settle(tester);
      expect(find.byType(ThreadsScreen), findsOneWidget);
    });

    testWidgets('Task mode hands the text to New task', (tester) async {
      await pump(tester, '/bots/scout');

      await tester.tap(find.text('Task'));
      await settle(tester);
      expect(find.text('Describe the task'), findsOneWidget);
      await tester.enterText(find.byType(TextField), 'Watch the release');
      await tester.pump();
      await tester.tap(find.byTooltip('Make a task'));
      await settle(tester);

      expect(
        landedAt('/bots/scout/tasks/new?prompt=Watch+the+release'),
        findsOneWidget,
      );
    });

    testWidgets('a side chat is marked and never greeted', (tester) async {
      await pump(tester, '/bots/scout?session=side-1');

      expect(find.text('Side chat'), findsOneWidget);
      expect(gateway.calls, contains('transcript:side-1'));
      expect(find.textContaining("Hi, I'm Scout"), findsNothing);
    });
  });

  group('Backgrounds', () {
    api.Bot looking() => api.Bot.fromJson({
      ...botJson(id: 'scout', name: 'Scout'),
      'appearance': {
        'avatar': {'kind': 'generated', 'seed': 'a1'},
        'background': {'kind': 'preset', 'preset': 'dusk'},
        'chats': [
          {
            'sessionId': 'side-1',
            'background': {'kind': 'preset', 'preset': 'grid'},
          },
        ],
      },
    });

    List<Override> withLook(FakeCompanion companion) => [
      ...overrides(bots: [bot('default', 'Hermes'), looking()]),
      companion.override,
    ];

    DsBackdrop? shown(WidgetTester tester) {
      final f = find.byType(DsBackdropView);
      return f.evaluate().isEmpty
          ? null
          : tester.widget<DsBackdropView>(f).backdrop;
    }

    testWidgets('the Bot Chat shows the bot\'s, a side chat its own', (
      tester,
    ) async {
      final companion = FakeCompanion({});
      await pump(tester, '/bots/scout', o: withLook(companion));
      expect(shown(tester), DsBackdrop.dusk);
      router.go('/bots/scout?session=side-1');
      await settle(tester);
      expect(shown(tester), DsBackdrop.grid);
      router.go('/bots/scout?session=side-2');
      await settle(tester);
      expect(shown(tester), DsBackdrop.dusk);
    });

    testWidgets('a side chat\'s menu sets its own background, or goes back '
        'to the bot\'s', (tester) async {
      final companion = FakeCompanion({
        'PUT /bots/scout/appearance/chats/side-1': (_) => looking().appearance,
        'DELETE /bots/scout/appearance/chats/side-1': (_) =>
            looking().appearance,
      });
      await pump(tester, '/bots/scout?session=side-1', o: withLook(companion));

      Future<void> openSheet() async {
        await tester.tap(find.byKey(const ValueKey('bot-chat-menu')));
        await settle(tester);
        await tester.tap(find.byKey(const ValueKey('bot-chat-background')));
        await settle(tester);
      }

      await openSheet();
      expect(find.text("This chat's background"), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('background-ocean')));
      await settle(tester);
      await tester.tap(find.byKey(const ValueKey('background-save')));
      await settle(tester);
      expect(
        FakeCompanion.body(
          companion.sent('PUT /bots/scout/appearance/chats/side-1').single,
        ),
        {'kind': 'preset', 'preset': 'ocean'},
      );

      await openSheet();
      await tester.tap(find.byKey(const ValueKey('background-inherit')));
      await settle(tester);
      await tester.tap(find.byKey(const ValueKey('background-save')));
      await settle(tester);
      expect(
        companion.sent('DELETE /bots/scout/appearance/chats/side-1'),
        hasLength(1),
      );
    });

    testWidgets('the Bot Chat\'s menu sets the bot\'s background', (
      tester,
    ) async {
      final companion = FakeCompanion({
        'PUT /bots/scout/appearance': (_) => looking().appearance,
      });
      await pump(tester, '/bots/scout', o: withLook(companion));
      await tester.tap(find.byKey(const ValueKey('bot-chat-menu')));
      await settle(tester);
      await tester.tap(find.byKey(const ValueKey('bot-chat-background')));
      await settle(tester);
      expect(find.text("Scout's background"), findsOneWidget);
      expect(find.byKey(const ValueKey('background-inherit')), findsNothing);
      await tester.tap(find.byKey(const ValueKey('background-none')));
      await settle(tester);
      await tester.tap(find.byKey(const ValueKey('background-save')));
      await settle(tester);
      expect(
        FakeCompanion.body(companion.sent('PUT /bots/scout/appearance').single),
        {
          'background': {'kind': 'none'},
        },
      );
    });
  });

  group('Threads', () {
    testWidgets('Bot Chat pinned, task threads, and side chats without the '
        'Bot Chat or task chats', (tester) async {
      gateway.sessions = const [
        SessionDto(id: 'bot-chat'),
        SessionDto(id: 'old', title: 'Bot Chat'),
        SessionDto(id: 'task-chat', title: 'Weekly brief'),
        SessionDto(id: 'ideas', title: 'Launch ideas'),
        SessionDto(id: 'blank'),
      ];
      await pump(tester, '/bots/scout/threads');

      expect(find.text("Scout's threads"), findsOneWidget);
      expect(find.text('Bot Chat'), findsOneWidget);
      expect(find.text('TASK THREADS · 2'), findsOneWidget);
      expect(find.text('Release watch'), findsOneWidget);
      expect(find.text('SIDE CHATS · 2'), findsOneWidget);
      expect(find.text('Launch ideas'), findsOneWidget);
      expect(find.text('Untitled chat'), findsOneWidget);

      await tester.tap(find.text('Launch ideas'));
      await settle(tester);
      expect(find.text('Side chat'), findsOneWidget);
    });

    testWidgets('New chat opens a fresh side chat', (tester) async {
      gateway.sessions = const [];
      await pump(tester, '/bots/scout/threads');

      expect(find.text('No side chats.'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('threads-new-chat')));
      await settle(tester);

      expect(gateway.calls, contains('createSession:scout'));
      expect(find.text('Side chat'), findsOneWidget);
    });

    testWidgets('no tasks: a note on how to make one', (tester) async {
      gateway.sessions = const [];
      await pump(tester, '/bots/scout/threads', o: overrides(tasks: []));

      expect(
        find.text('No tasks yet. Switch the composer to Task to make one.'),
        findsOneWidget,
      );
      await tester.tap(find.byKey(const ValueKey('threads-new-task')));
      await settle(tester);
      expect(landedAt('/bots/scout/tasks/new'), findsOneWidget);
    });
  });
}
