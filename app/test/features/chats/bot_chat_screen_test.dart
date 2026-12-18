import 'package:botbotbot/data/db/app_database.dart';
import 'package:botbotbot/data/providers.dart';
import 'package:botbotbot/data/remote/companion_gateway.dart';
import 'package:botbotbot/data/remote/providers.dart';
import 'package:botbotbot/data/sync/sync_engine.dart';
import 'package:botbotbot/features/bots/application/bots_providers.dart';
import 'package:botbotbot/features/chat/application/chat_providers.dart';
import 'package:botbotbot/data/remote/management.dart';
import 'package:botbotbot/data/repositories/messages_repository.dart';
import 'package:botbotbot/features/chat/presentation/archived_chats_screen.dart';
import 'package:botbotbot/features/chat/presentation/bot_chat_screen.dart';
import 'package:botbotbot/features/chat/presentation/search_chats_screen.dart';
import 'package:botbotbot/features/chat/presentation/threads_screen.dart';
import 'package:companion_api/companion_api.dart' as api;
import 'package:design_system/design_system.dart';
import 'package:dio/dio.dart' show RequestOptions;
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
  late FakeCompanion companion;
  late Map<String, Object?> settings;

  setUp(() {
    settings = {
      'model': null,
      'provider': null,
      'reasoningEffort': null,
      'bot': {'provider': 'anthropic', 'model': 'claude-sonnet'},
      'reasoning': true,
      'efforts': ['none', 'low', 'medium', 'high'],
    };
    Object? settingsRoute(RequestOptions o) {
      if (o.method == 'PUT') {
        final b = FakeCompanion.body(o);
        if (b.containsKey('model')) {
          final m = b['model'] as String;
          settings['model'] = m.isEmpty ? null : m;
          settings['provider'] = m.isEmpty ? null : b['provider'];
        }
        if (b['reasoningEffort'] case final String e) {
          settings['reasoningEffort'] = e.isEmpty ? null : e;
        }
      }
      return settings;
    }

    companion = FakeCompanion({
      'GET /bots/scout/sessions/bot-chat/settings': settingsRoute,
      'PUT /bots/scout/sessions/bot-chat/settings': settingsRoute,
      'GET /models': (o) => modelsJson(),
    });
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

  List<Override> overrides({
    List<api.Task>? tasks,
    List<api.Bot>? bots,
    FakeCompanion? fake,
  }) => [
    (fake ?? companion).override,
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
        messageId: s.uri.queryParameters['message'],
      ),
      '/bots/:id/threads': (s) => ThreadsScreen(botId: s.pathParameters['id']!),
      '/bots/:id/threads/archived': (s) =>
          ArchivedChatsScreen(botId: s.pathParameters['id']!),
      '/bots/:id/threads/search': (s) =>
          SearchChatsScreen(botId: s.pathParameters['id']!),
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

    testWidgets('the Bot Chat cannot be renamed, archived or deleted', (
      tester,
    ) async {
      await pump(tester, '/bots/scout');
      expect(find.byTooltip('Chat actions'), findsNothing);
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
      ...overrides(
        bots: [bot('default', 'Hermes'), looking()],
        fake: companion,
      ),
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
      // The side chat's chip carries its name; its menu manages it.
      expect(find.byType(BotChatScreen), findsOneWidget);
      expect(find.text('Launch ideas'), findsOneWidget);
      expect(find.byTooltip('Chat actions'), findsOneWidget);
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

  group('Managing side chats', () {
    Finder inRow(String id, Finder f) => find.descendant(
      of: find.byKey(ValueKey('side-chat-row-$id')),
      matching: f,
    );

    Future<void> menu(WidgetTester tester, String id, String action) async {
      await tester.tap(inRow(id, find.byTooltip('Chat actions')));
      await settle(tester);
      await tester.tap(find.byKey(ValueKey('side-chat-$action')));
      await settle(tester);
    }

    double top(String id) =>
        find.byKey(ValueKey('side-chat-row-$id')).evaluate().isEmpty
        ? -1
        : (find
                      .byKey(ValueKey('side-chat-row-$id'))
                      .evaluate()
                      .single
                      .renderObject!
                  as RenderBox)
              .localToGlobal(Offset.zero)
              .dy;

    setUp(() {
      gateway.sessions = const [
        SessionDto(id: 'ideas', title: 'Launch ideas'),
        SessionDto(id: 'trip', title: 'Trip plans', pinned: true),
      ];
    });

    testWidgets('pinned chats come first, marked', (tester) async {
      await pump(tester, '/bots/scout/threads');
      expect(top('trip'), lessThan(top('ideas')));
      expect(
        inRow('trip', find.byIcon(Icons.push_pin_rounded)),
        findsOneWidget,
      );
      expect(inRow('ideas', find.byIcon(Icons.push_pin_rounded)), findsNothing);
    });

    testWidgets('rename, from the menu', (tester) async {
      await pump(tester, '/bots/scout/threads');
      await menu(tester, 'ideas', 'rename');
      await tester.enterText(
        find.byKey(const ValueKey('side-chat-rename-field')),
        'Big launch',
      );
      await tester.tap(find.byKey(const ValueKey('side-chat-rename-save')));
      await settle(tester);

      expect(gateway.calls, contains('updateSession:ideas,title=Big launch'));
      expect(find.text('Big launch'), findsOneWidget);
      final row = await tester.runAsync(
        () => (db.select(
          db.sessions,
        )..where((s) => s.id.equals('ideas'))).getSingle(),
      );
      expect(row!.title, 'Big launch');
    });

    testWidgets('pin, from a long-press', (tester) async {
      await pump(tester, '/bots/scout/threads');
      await tester.longPress(find.text('Launch ideas'));
      await settle(tester);
      await tester.tap(find.byKey(const ValueKey('side-chat-sheet-pin')));
      await settle(tester);

      expect(gateway.calls, contains('updateSession:ideas,pinned=true'));
      expect(
        inRow('ideas', find.byIcon(Icons.push_pin_rounded)),
        findsOneWidget,
      );
    });

    testWidgets('archive leaves the list, Undo brings it back', (tester) async {
      await pump(tester, '/bots/scout/threads');
      await menu(tester, 'ideas', 'archive');

      expect(gateway.calls, contains('updateSession:ideas,archived=true'));
      expect(find.text('Chat archived'), findsOneWidget);
      expect(find.text('Launch ideas'), findsNothing);

      await tester.tap(find.text('Undo'));
      await settle(tester);
      expect(gateway.calls, contains('updateSession:ideas,archived=false'));
      expect(find.text('Launch ideas'), findsOneWidget);
    });

    testWidgets('delete asks first', (tester) async {
      await pump(tester, '/bots/scout/threads');
      await menu(tester, 'ideas', 'delete');
      expect(find.text('Delete this chat?'), findsOneWidget);
      expect(find.textContaining('“Launch ideas”'), findsOneWidget);

      await tester.tap(find.text('Cancel'));
      await settle(tester);
      expect(gateway.calls, isNot(contains('deleteSession:ideas')));

      await menu(tester, 'ideas', 'delete');
      await tester.tap(find.byKey(const ValueKey('side-chat-delete-confirm')));
      await settle(tester);
      expect(gateway.calls, contains('deleteSession:ideas'));
      expect(find.text('Launch ideas'), findsNothing);
    });

    testWidgets('a chat the bot is replying in is not deleted', (tester) async {
      gateway.failNext('deleteSession', [
        const RejectedError('session_active_turn', status: 409),
      ]);
      await pump(tester, '/bots/scout/threads');
      await menu(tester, 'ideas', 'delete');
      await tester.tap(find.byKey(const ValueKey('side-chat-delete-confirm')));
      await settle(tester);

      expect(
        find.text(
          'Scout is replying in this chat. Stop the reply or let it '
          'finish, then delete it.',
        ),
        findsOneWidget,
      );
      expect(find.text('Launch ideas'), findsOneWidget);
    });

    testWidgets('archived from an open chat, the chat closes', (tester) async {
      await pump(tester, '/bots/scout/threads');
      await tester.tap(find.text('Launch ideas'));
      await settle(tester);
      await tester.tap(find.byTooltip('Chat actions'));
      await settle(tester);
      await tester.tap(find.byKey(const ValueKey('side-chat-archive')));
      await settle(tester);

      expect(find.byType(BotChatScreen), findsNothing);
      expect(find.byType(ThreadsScreen), findsOneWidget);
      expect(find.text('Launch ideas'), findsNothing);
    });

    testWidgets('Archived lists them, to restore', (tester) async {
      gateway.archivedSessions = const [
        SessionDto(id: 'old', title: 'Old plans', archived: true),
      ];
      await pump(tester, '/bots/scout/threads');
      await tester.tap(find.byKey(const ValueKey('threads-archived')));
      await settle(tester);

      expect(find.text('Archived chats'), findsOneWidget);
      expect(find.text('Old plans'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('archived-restore-old')));
      await settle(tester);

      expect(gateway.calls, contains('updateSession:old,archived=false'));
      expect(find.text('Chat restored'), findsOneWidget);
      expect(find.text('Old plans'), findsNothing);
      expect(find.text('No archived chats'), findsOneWidget);

      router.pop();
      await settle(tester);
      expect(find.text('Old plans'), findsOneWidget);
    });

    testWidgets('without Hermes management, Archived shows what this phone '
        'archived, and says so', (tester) async {
      gateway.failNext('archived', [
        const RejectedError(managementNotSetUp, status: 503),
        const RejectedError(managementNotSetUp, status: 503),
      ]);
      await pump(tester, '/bots/scout/threads');
      await menu(tester, 'ideas', 'archive');
      await tester.tap(find.byKey(const ValueKey('threads-archived')));
      await settle(tester);

      expect(find.text('Launch ideas'), findsOneWidget);
      expect(
        find.textContaining('Showing chats archived on this phone'),
        findsOneWidget,
      );
    });

    testWidgets('search finds names and synced messages, and opens the '
        'chat at the message', (tester) async {
      await pump(tester, '/bots/scout/threads');
      await tester.runAsync(
        () => db
            .into(db.messages)
            .insert(
              MessagesCompanion.insert(
                id: 'm1',
                sessionId: 'trip',
                role: 'assistant',
                content: 'The launch party is on Friday.',
                status: MessageStatus.done,
                createdAt: DateTime.now(),
              ),
            ),
      );
      await tester.tap(find.byKey(const ValueKey('threads-search')));
      await settle(tester);
      expect(
        find.text('Searches chat names and the messages synced on this phone.'),
        findsOneWidget,
      );

      await tester.enterText(
        find.byKey(const ValueKey('side-chat-search')),
        'launch',
      );
      await tester.pump(const Duration(milliseconds: 300));
      await settle(tester);
      expect(find.byKey(const ValueKey('search-hit-ideas-')), findsOneWidget);
      expect(find.text('Name matches'), findsOneWidget);
      expect(find.byKey(const ValueKey('search-hit-trip-m1')), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('search-hit-trip-m1')));
      await settle(tester);
      expect(find.byType(BotChatScreen), findsOneWidget);
      expect(router.state.uri.queryParameters, {
        'session': 'trip',
        'message': 'm1',
      });
    });

    testWidgets('search says when nothing matches', (tester) async {
      await pump(tester, '/bots/scout/threads/search');
      await tester.enterText(
        find.byKey(const ValueKey('side-chat-search')),
        'zebra',
      );
      await tester.pump(const Duration(milliseconds: 300));
      await settle(tester);
      expect(find.text('No chats match “zebra”'), findsOneWidget);
    });
  });

  group('Model and reasoning of a chat', () {
    testWidgets('the pills show the bot\'s model and default effort', (
      tester,
    ) async {
      await pump(tester, '/bots/scout');
      expect(
        find.descendant(
          of: find.byKey(const ValueKey('chat-model-pill')),
          matching: find.text('claude-sonnet'),
        ),
        findsOneWidget,
      );
      expect(find.text("Reasoning: Bot's default"), findsOneWidget);
    });

    testWidgets('a model picked for the chat is saved, and Same as the bot '
        'goes back', (tester) async {
      await pump(tester, '/bots/scout');
      await tester.tap(find.byKey(const ValueKey('chat-model-pill')));
      await settle(tester);
      expect(find.text('Model for this chat'), findsWidgets);
      expect(find.text('Same as the bot (claude-sonnet)'), findsOneWidget);
      // Following the bot: nothing to warn about.
      expect(find.byKey(const ValueKey('model-picker-note')), findsNothing);
      await tester.tap(find.text('small/model'));
      await settle(tester);

      final put = companion.sent('PUT /bots/scout/sessions/bot-chat/settings');
      expect(FakeCompanion.body(put.single), {
        'model': 'small/model',
        'provider': 'openrouter',
      });
      expect(find.text('Applies from the next message'), findsOneWidget);
      expect(
        find.descendant(
          of: find.byKey(const ValueKey('chat-model-pill')),
          matching: find.text('small/model'),
        ),
        findsOneWidget,
      );

      await tester.tap(find.byKey(const ValueKey('chat-model-pill')));
      await settle(tester);
      // The chat has its own model now: going back fixes it to the bot's.
      expect(find.textContaining("Hermes can't release it"), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('model-follow-default')));
      await settle(tester);
      expect(
        FakeCompanion.body(
          companion.sent('PUT /bots/scout/sessions/bot-chat/settings').last,
        ),
        {'model': '', 'provider': ''},
      );
      expect(
        find.descendant(
          of: find.byKey(const ValueKey('chat-model-pill')),
          matching: find.text('claude-sonnet'),
        ),
        findsOneWidget,
      );
    });

    testWidgets('the effort offers the model\'s levels; Same as the bot '
        'clears it', (tester) async {
      await pump(tester, '/bots/scout');
      await tester.tap(find.byKey(const ValueKey('chat-reasoning-pill')));
      await settle(tester);
      expect(find.text('Reasoning effort'), findsOneWidget);
      expect(find.text('Off'), findsOneWidget);
      expect(find.text('Extra high'), findsNothing);
      await tester.tap(find.text('High'));
      await settle(tester);
      expect(
        FakeCompanion.body(
          companion.sent('PUT /bots/scout/sessions/bot-chat/settings').single,
        ),
        {'reasoningEffort': 'high'},
      );
      expect(find.text('Reasoning: High'), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('chat-reasoning-pill')));
      await settle(tester);
      await tester.tap(find.byKey(const ValueKey('reasoning-bot')));
      await settle(tester);
      expect(
        FakeCompanion.body(
          companion.sent('PUT /bots/scout/sessions/bot-chat/settings').last,
        ),
        {'reasoningEffort': ''},
      );
      expect(find.text("Reasoning: Bot's default"), findsOneWidget);
    });

    testWidgets('a model without reasoning has no effort pill', (tester) async {
      settings['reasoning'] = false;
      settings['efforts'] = <String>[];
      await pump(tester, '/bots/scout');
      expect(find.byKey(const ValueKey('chat-model-pill')), findsOneWidget);
      expect(find.byKey(const ValueKey('chat-reasoning-pill')), findsNothing);
    });

    testWidgets('a refused change says why and keeps the pill', (tester) async {
      companion.routes['PUT /bots/scout/sessions/bot-chat/settings'] = (o) =>
          refusal('Hermes did not take the model', status: 409);
      await pump(tester, '/bots/scout');
      await tester.tap(find.byKey(const ValueKey('chat-reasoning-pill')));
      await settle(tester);
      await tester.tap(find.text('Low'));
      await settle(tester);
      expect(find.text('Hermes did not take the model'), findsOneWidget);
      expect(find.text("Reasoning: Bot's default"), findsOneWidget);
    });

    testWidgets('without the settings route there are no pills', (
      tester,
    ) async {
      companion.routes.remove('GET /bots/scout/sessions/bot-chat/settings');
      await pump(tester, '/bots/scout');
      expect(find.byKey(const ValueKey('chat-model-pill')), findsNothing);
      expect(find.byKey(const ValueKey('chat-reasoning-pill')), findsNothing);
    });
  });

  group('Slash commands', () {
    Future<void> type(WidgetTester tester, String text) async {
      await tester.enterText(find.byType(TextField), text);
      await tester.pump();
    }

    Future<List<Message>> userMessages(WidgetTester tester) async =>
        (await tester.runAsync(
          () => (db.select(
            db.messages,
          )..where((m) => m.role.equals('user'))).get(),
        )) ??
        const [];

    testWidgets('a slash lists what this chat can do; typing narrows it', (
      tester,
    ) async {
      await pump(tester, '/bots/scout');
      await type(tester, '/');
      expect(find.byKey(const ValueKey('slash-suggestions')), findsOneWidget);
      for (final word in ['new', 'model', 'reasoning', 'skills']) {
        expect(find.byKey(ValueKey('slash-$word')), findsOneWidget);
      }
      // Not replying: nothing to stop, queue or steer; the Bot Chat keeps
      // its name.
      for (final word in ['stop', 'queue', 'steer', 'title']) {
        expect(find.byKey(ValueKey('slash-$word')), findsNothing);
      }
      await type(tester, '/re');
      expect(find.byKey(const ValueKey('slash-model')), findsNothing);
      await tester.tap(find.byKey(const ValueKey('slash-reasoning')));
      await tester.pump();
      expect(find.text('/reasoning '), findsOneWidget);
      expect(find.byKey(const ValueKey('slash-suggestions')), findsNothing);
    });

    testWidgets('/reasoning high sets the effort instead of sending', (
      tester,
    ) async {
      await pump(tester, '/bots/scout');
      await type(tester, '/reasoning high');
      await tester.tap(find.byKey(const ValueKey('composer-send')));
      await settle(tester);
      expect(
        FakeCompanion.body(
          companion.sent('PUT /bots/scout/sessions/bot-chat/settings').single,
        ),
        {'reasoningEffort': 'high'},
      );
      expect(find.text('Reasoning: High'), findsOneWidget);
      expect(find.text('/reasoning high'), findsNothing);
      expect(await userMessages(tester), isEmpty);
    });

    testWidgets('/model opens the model picker', (tester) async {
      await pump(tester, '/bots/scout');
      await type(tester, '/mo');
      await tester.tap(find.byKey(const ValueKey('slash-model')));
      await settle(tester);
      expect(find.text('Same as the bot (claude-sonnet)'), findsOneWidget);
    });

    testWidgets('/new opens a new side chat; /skills the skills', (
      tester,
    ) async {
      await pump(tester, '/bots/scout');
      await type(tester, '/new');
      await tester.tap(find.byKey(const ValueKey('composer-send')));
      await settle(tester);
      expect(gateway.calls, contains('createSession:scout'));
      expect(find.byType(BotChatScreen), findsWidgets);
      router.pop();
      await settle(tester);

      await type(tester, '/skills');
      await tester.tap(find.byKey(const ValueKey('slash-skills')));
      await settle(tester);
      expect(landedAt('/settings/capabilities?bot=scout'), findsOneWidget);
    });

    testWidgets('/title renames a side chat', (tester) async {
      gateway.sessions = const [SessionDto(id: 'ideas', title: 'Ideas')];
      await pump(tester, '/bots/scout?session=ideas');
      await type(tester, '/ti');
      await tester.tap(find.byKey(const ValueKey('slash-title')));
      await tester.pump();
      await type(tester, '/title Launch plan');
      await tester.tap(find.byKey(const ValueKey('composer-send')));
      await settle(tester);
      expect(gateway.calls, contains('updateSession:ideas,title=Launch plan'));
      expect(await userMessages(tester), isEmpty);
    });

    testWidgets('a command the app does not do is sent as written', (
      tester,
    ) async {
      await pump(tester, '/bots/scout');
      await type(tester, '/compress');
      expect(find.byKey(const ValueKey('slash-suggestions')), findsNothing);
      await tester.tap(find.byKey(const ValueKey('composer-send')));
      await settle(tester);
      expect(
        (await userMessages(tester)).map((m) => m.content),
        contains('/compress'),
      );
    });
  });
}
