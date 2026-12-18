import 'dart:convert';

import 'package:botbotbot/data/db/app_database.dart';
import 'package:botbotbot/data/providers.dart';
import 'package:botbotbot/data/remote/companion_gateway.dart';
import 'package:botbotbot/data/remote/providers.dart';
import 'package:botbotbot/data/repositories/messages_repository.dart';
import 'package:botbotbot/data/sync/sync_engine.dart';
import 'package:botbotbot/features/chat/application/chat_providers.dart';
import 'package:botbotbot/features/chat/presentation/chat_view.dart';
import 'package:botbotbot/l10n/gen/app_localizations.dart';
import 'package:design_system/design_system.dart';
import 'package:drift/drift.dart' show Value;
import 'package:flutter_localizations/flutter_localizations.dart'
    show GlobalWidgetsLocalizations;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../data/support/fakes.dart';

const _serverId = 'http://x.test';

const _target = ChatTarget(
  serverId: _serverId,
  botId: 'default',
  botName: 'Hermes',
  sessionId: 's1',
);

/// Stop, redirect and the queue in a chat while the bot replies.
void main() {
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

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 5; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 30)),
      );
      await tester.pump(const Duration(milliseconds: 50));
    }
  }

  Future<void> pump(WidgetTester tester, {String? focus}) async {
    await tester.runAsync(
      () => engine.servers.addServer(_serverId, 'http://x.test'),
    );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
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
        child: MaterialApp(
          theme: DsTheme.light(),
          localizationsDelegates: const [
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
          ],
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: ChatView(target: _target, focusMessageId: focus),
          ),
        ),
      ),
    );
    await settle(tester);
    addTearDown(() async {
      await tester.pumpWidget(const SizedBox());
      await settle(tester);
    });
  }

  Future<void> message(
    WidgetTester tester,
    String id,
    String role,
    String text, {
    String status = MessageStatus.done,
    String? runId,
    int minutesAgo = 0,
  }) => tester.runAsync(
    () => db
        .into(db.messages)
        .insert(
          MessagesCompanion.insert(
            id: id,
            sessionId: 's1',
            role: role,
            content: text,
            status: status,
            createdAt: DateTime.now().subtract(Duration(minutes: minutesAgo)),
            runId: Value(runId),
          ),
        ),
  );

  /// The bot is halfway through a reply to "write a story".
  Future<void> replying(WidgetTester tester) async {
    await message(tester, 'm1', 'user', 'write a story', status: 'sent');
    await message(
      tester,
      'a:run_1',
      'assistant',
      'Once upon a time',
      status: MessageStatus.streaming,
      runId: 'run_1',
    );
    await tester.runAsync(
      () => engine.chat.begin(
        runId: 'run_1',
        botId: 'default',
        sessionId: 's1',
        viaStream: true,
      ),
    );
  }

  Future<List<String>> outboxTexts(WidgetTester tester) async {
    final entries = await tester.runAsync(() => engine.outbox.watchAll().first);
    return [
      for (final e in entries!) jsonDecode(e.payload)['content'] as String,
    ];
  }

  Future<void> type(WidgetTester tester, String text) async {
    await tester.enterText(find.byType(TextField), text);
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('composer-send')));
    await settle(tester);
  }

  testWidgets('while the bot replies the send button is Stop, which stops '
      'the reply and marks it', (tester) async {
    await replying(tester);
    await pump(tester);

    expect(find.byKey(const ValueKey('composer-send')), findsNothing);
    await tester.tap(find.byKey(const ValueKey('composer-stop')));
    await settle(tester);

    expect(gateway.calls, contains('stop:run_1'));
    expect(find.text('Once upon a time'), findsOneWidget);
    expect(find.text('You stopped this reply.'), findsOneWidget);
    expect(find.byKey(const ValueKey('composer-stop')), findsNothing);
  });

  testWidgets('a reply Hermes has not named yet says to try again', (
    tester,
  ) async {
    await replying(tester);
    gateway.failNext('stop', [
      const RejectedError('run_not_started', status: 409),
    ]);
    await pump(tester);

    await tester.tap(find.byKey(const ValueKey('composer-stop')));
    await settle(tester);
    expect(
      find.text('The reply is still starting. Try again in a moment.'),
      findsOneWidget,
    );
    expect(find.text('You stopped this reply.'), findsNothing);
  });

  testWidgets('sending while busy queues by default; the queue shows above '
      'the composer', (tester) async {
    await replying(tester);
    await pump(tester);

    await type(tester, 'and make it funny');
    expect(find.text('Hermes is still replying'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('busy-queue')));
    await settle(tester);

    expect(find.byKey(const ValueKey('queue-panel')), findsOneWidget);
    expect(find.text('1 queued message'), findsOneWidget);
    expect(find.text('and make it funny'), findsOneWidget);
    expect(await outboxTexts(tester), isEmpty);
    // The composer is free again.
    final field = tester.widget<TextField>(find.byType(TextField));
    expect(field.controller!.text, isEmpty);
  });

  testWidgets('closing the question keeps the text', (tester) async {
    await replying(tester);
    await pump(tester);

    await type(tester, 'not yet');
    await tester.tapAt(const Offset(10, 10));
    await settle(tester);
    final field = tester.widget<TextField>(find.byType(TextField));
    expect(field.controller!.text, 'not yet');
    expect(find.byKey(const ValueKey('queue-panel')), findsNothing);
  });

  testWidgets('Redirect now steers the reply in progress', (tester) async {
    await replying(tester);
    await pump(tester);

    await type(tester, 'shorter please');
    await tester.tap(find.byKey(const ValueKey('busy-redirect')));
    await settle(tester);

    expect(gateway.calls, contains('steer:run_1:shorter please'));
    expect(find.text('shorter please'), findsOneWidget);
    expect(find.byKey(const ValueKey('queue-panel')), findsNothing);
  });

  testWidgets('a redirect Hermes cannot take is queued instead', (
    tester,
  ) async {
    await replying(tester);
    gateway.failNext('steer', [
      const RejectedError('steer_not_accepted', status: 409),
    ]);
    await pump(tester);

    await type(tester, 'shorter please');
    await tester.tap(find.byKey(const ValueKey('busy-redirect')));
    await settle(tester);

    expect(
      find.text("Couldn't redirect the reply now, so your message was queued."),
      findsOneWidget,
    );
    expect(find.byKey(const ValueKey('queue-panel')), findsOneWidget);
  });

  testWidgets('a queued message can be edited, sent as a redirect or '
      'removed', (tester) async {
    await replying(tester);
    final ids = await tester.runAsync(() async {
      Future<int> add(String t) => engine.queue.add(
        serverId: _serverId,
        botId: 'default',
        sessionId: 's1',
        content: t,
      );
      return [await add('teh first'), await add('second')];
    });
    final (a, b) = (ids![0], ids[1]);
    await pump(tester);
    expect(find.text('2 queued messages'), findsOneWidget);

    await tester.tap(find.byKey(ValueKey('queued-menu-$a')));
    await settle(tester);
    await tester.tap(find.byKey(const ValueKey('queued-edit')));
    await settle(tester);
    await tester.enterText(
      find.byKey(const ValueKey('queued-edit-field')),
      'the first',
    );
    await tester.tap(find.byKey(const ValueKey('queued-edit-save')));
    await settle(tester);
    expect(find.text('the first'), findsOneWidget);

    await tester.tap(find.byKey(ValueKey('queued-menu-$a')));
    await settle(tester);
    await tester.tap(find.byKey(const ValueKey('queued-redirect')));
    await settle(tester);
    expect(gateway.calls, contains('steer:run_1:the first'));
    expect(find.text('1 queued message'), findsOneWidget);

    await tester.tap(find.byKey(ValueKey('queued-menu-$b')));
    await settle(tester);
    await tester.tap(find.byKey(const ValueKey('queued-remove')));
    await settle(tester);
    expect(find.byKey(const ValueKey('queue-panel')), findsNothing);
  });

  testWidgets('after a Stop the queue waits for Send now', (tester) async {
    await message(tester, 'm1', 'user', 'hi', status: 'sent');
    await tester.runAsync(() async {
      await engine.queue.add(
        serverId: _serverId,
        botId: 'default',
        sessionId: 's1',
        content: 'next one',
      );
      await engine.queue.setPaused('s1', true);
    });
    await pump(tester);

    expect(find.text('Paused because you stopped the reply'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('queue-resume')));
    await settle(tester);

    expect(await outboxTexts(tester), ['next one']);
    expect(find.byKey(const ValueKey('queue-panel')), findsNothing);
  });

  testWidgets('while the bot replies, /stop, /queue and /steer act without '
      'asking', (tester) async {
    await replying(tester);
    await pump(tester);

    await tester.enterText(find.byType(TextField), '/');
    await tester.pump();
    for (final word in ['stop', 'queue', 'steer']) {
      expect(find.byKey(ValueKey('slash-$word')), findsOneWidget);
    }

    await type(tester, '/queue and make it funny');
    expect(find.text('Hermes is still replying'), findsNothing);
    expect(find.text('1 queued message'), findsOneWidget);
    expect(find.text('and make it funny'), findsOneWidget);

    await type(tester, '/steer shorter please');
    expect(gateway.calls, contains('steer:run_1:shorter please'));

    await type(tester, '/stop');
    expect(gateway.calls, contains('stop:run_1'));
    expect(find.text('You stopped this reply.'), findsOneWidget);
  });

  testWidgets('/queue without a message waits for it', (tester) async {
    await replying(tester);
    await pump(tester);

    await type(tester, '/queue');
    final field = tester.widget<TextField>(find.byType(TextField));
    expect(field.controller!.text, '/queue ');
    expect(find.byKey(const ValueKey('queue-panel')), findsNothing);
  });

  testWidgets('a search result opens the chat at its message', (tester) async {
    for (var i = 0; i < 40; i++) {
      await message(
        tester,
        'm$i',
        i.isEven ? 'user' : 'assistant',
        i == 2
            ? 'the needle'
            : 'message number $i\n\nwith a second paragraph to take room',
        minutesAgo: 100 - i,
      );
    }
    await pump(tester, focus: 'm2');
    // The thread scrolls up a screen a frame until the message is built.
    for (var i = 0; i < 4; i++) {
      await settle(tester);
    }

    expect(find.textContaining('the needle', findRichText: true), findsOne);
    expect(
      find.textContaining('message number 39', findRichText: true),
      findsNothing,
    );
  });
}
