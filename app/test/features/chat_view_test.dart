import 'dart:convert';

import 'package:botbotbot/data/db/app_database.dart';
import 'package:botbotbot/data/remote/companion_gateway.dart';
import 'package:botbotbot/data/remote/providers.dart';
import 'package:botbotbot/data/repositories/chat_repository.dart';
import 'package:botbotbot/data/repositories/inbox_repository.dart';
import 'package:botbotbot/data/sync/outbox.dart';
import 'package:botbotbot/data/providers.dart';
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
    // Let any stream query finish before the store closes.
    await Future<void>.delayed(const Duration(milliseconds: 50));
    await db.close();
  });

  Future<void> pump(
    WidgetTester tester, {
    bool runs = true,
    bool approvals = true,
    Widget? home,
  }) async {
    await tester.runAsync(
      () => engine.servers.addServer(_serverId, 'http://x.test'),
    );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          syncEngineProvider.overrideWithValue(engine),
          gatewayProvider.overrideWithValue(gateway),
          capabilitiesProvider.overrideWith(
            (ref) async => CapabilitiesDto(
              apiVersion: 1,
              companionVersion: '1.0.0',
              chatTransport: ChatTransport.chatStream,
              runs: runs,
              approvals: approvals,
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
          home:
              home ??
              const Scaffold(body: ChatView(target: _target, greet: true)),
        ),
      ),
    );
    await settleUi(tester);
    addTearDown(() async {
      // Unmount, so drift's stream clean-up timers run before the check.
      await tester.pumpWidget(const SizedBox());
      await settleUi(tester);
    });
  }

  Future<void> insertThread(
    WidgetTester tester, {
    String runKey = 'chat:s1:1',
    bool answerable = true,
    String status = 'pending',
    String kind = 'approval',
    Map<String, Object?> payload = const {'command': 'rm -rf build/'},
  }) => tester.runAsync(() async {
    final now = DateTime.now();
    await engine.servers.upsertSession(
      const Session(
        id: 's1',
        botId: 'default',
        title: null,
        isMain: true,
        pinned: false,
        archived: false,
      ),
    );
    await db
        .into(db.messages)
        .insert(
          MessagesCompanion.insert(
            id: 'm1',
            sessionId: 's1',
            role: 'user',
            content: 'clean up',
            status: 'sent',
            createdAt: now,
          ),
        );
    await db
        .into(db.messages)
        .insert(
          MessagesCompanion.insert(
            id: 'a:$runKey',
            sessionId: 's1',
            role: 'assistant',
            content: 'I need to **delete** the build folder.',
            status: 'done',
            createdAt: now.add(const Duration(seconds: 1)),
            runId: Value(runKey),
          ),
        );
    await db
        .into(db.runs)
        .insert(
          RunsCompanion.insert(
            runId: runKey,
            botId: 'default',
            sessionId: const Value('s1'),
            status: 'waiting',
            isChatTurn: const Value(true),
            startedAt: now,
          ),
        );
    await db
        .into(db.inboxItems)
        .insert(
          InboxItemsCompanion.insert(
            id: 'i1',
            botId: 'default',
            runId: Value(runKey),
            kind: kind,
            summary: 'rm -rf build/',
            payload: jsonEncode(payload),
            risk: 'low',
            status: status,
            answerable: answerable,
            expiresAt: Value(now.add(const Duration(minutes: 5))),
          ),
        );
  });

  testWidgets('first run: the bot greets and shows the starter chips', (
    tester,
  ) async {
    await pump(tester);

    expect(
      find.text("Hi, I'm Hermes. What can I help you with?"),
      findsOneWidget,
    );
    expect(find.text('Morning brief'), findsOneWidget);
    expect(find.text('Sort my inbox'), findsOneWidget);
    expect(find.text('Research a topic'), findsOneWidget);

    // Hermes is asked to introduce itself, as a turn the user never typed.
    final queued = await tester.runAsync(() => engine.outbox.watchAll().first);
    expect(queued, hasLength(1));
    expect(queued!.single.kind, OutboxKind.message);
    expect(jsonDecode(queued.single.payload)['content'], contains('introduce'));
    expect(find.textContaining('introduce yourself'), findsNothing);
  });

  testWidgets('no greeting when the server already has the conversation', (
    tester,
  ) async {
    gateway.transcripts['s1'] = [
      TranscriptRow(
        role: 'user',
        at: DateTime.now().subtract(const Duration(hours: 1)),
        content: 'said on the laptop',
      ),
      TranscriptRow(
        role: 'assistant',
        at: DateTime.now().subtract(const Duration(minutes: 59)),
        content: 'and answered there',
        finishReason: 'stop',
      ),
    ];
    await pump(tester);

    expect(gateway.calls, contains('transcript:s1'));
    expect(find.text('said on the laptop'), findsOneWidget);
    expect(find.text('and answered there'), findsOneWidget);
    expect(find.textContaining("Hi, I'm Hermes"), findsNothing);
    final queued = await tester.runAsync(() => engine.outbox.watchAll().first);
    expect(queued, isEmpty);
  });

  testWidgets('no greeting while the server cannot be read', (tester) async {
    gateway.failNext('transcript', [const OfflineError()]);
    await pump(tester);

    expect(find.textContaining("Hi, I'm Hermes"), findsNothing);
    final queued = await tester.runAsync(() => engine.outbox.watchAll().first);
    expect(queued, isEmpty);
  });

  testWidgets('a side chat is never greeted', (tester) async {
    await pump(
      tester,
      home: const Scaffold(body: ChatView(target: _target)),
    );

    expect(gateway.calls, contains('transcript:s1'));
    expect(find.textContaining("Hi, I'm Hermes"), findsNothing);
    final queued = await tester.runAsync(() => engine.outbox.watchAll().first);
    expect(queued, isEmpty);
  });

  testWidgets('a starter chip sends its prompt and goes away', (tester) async {
    await pump(tester);

    await tester.tap(find.text('Morning brief'));
    await settleUi(tester);

    expect(find.textContaining('Give me a brief'), findsOneWidget);
    expect(find.text('Morning brief'), findsNothing);
  });

  testWidgets('typing and sending queues the message through the outbox', (
    tester,
  ) async {
    await pump(tester);

    // Empty, the composer offers the mic; typed, Send.
    expect(find.byTooltip('Send'), findsNothing);
    expect(find.byTooltip('Voice input'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'hello there');
    await tester.pump();
    await tester.tap(find.byTooltip('Send'));
    await settleUi(tester);

    expect(find.text('hello there'), findsOneWidget);
    final queued = await tester.runAsync(() => engine.outbox.watchAll().first);
    expect(
      queued!.map((e) => jsonDecode(e.payload)['content']),
      contains('hello there'),
    );
  });

  testWidgets('an approval raised in a turn shows inline and Allow once '
      'answers it', (tester) async {
    await insertThread(tester);
    await pump(tester);

    expect(find.text('APPROVAL NEEDED'), findsOneWidget);
    expect(find.text('rm -rf build/'), findsWidgets);
    expect(find.text('Always allow'), findsOneWidget);

    await tester.tap(find.text('Allow once'));
    await settleUi(tester);

    final item = await tester.runAsync(() => engine.inbox.item('i1'));
    expect(item!.status, InboxStatus.resolved);
    final queued = await tester.runAsync(() => engine.outbox.watchAll().first);
    final resolve = queued!.firstWhere((e) => e.kind == OutboxKind.resolve);
    expect(jsonDecode(resolve.payload)['body'], {'choice': 'once'});
    // Answered: the buttons are gone and the card says so.
    expect(find.text('Allow once'), findsNothing);
    expect(find.text('Allowed once'), findsOneWidget);
  });

  testWidgets('Always allow asks first, because it creates a lasting rule', (
    tester,
  ) async {
    await insertThread(tester);
    await pump(tester);

    await tester.tap(find.text('Always allow'));
    await tester.pumpAndSettle();
    expect(find.text('Always allow this?'), findsOneWidget);

    await tester.tap(find.text('Cancel'));
    await settleUi(tester);
    expect(
      (await tester.runAsync(() => engine.inbox.item('i1')))!.status,
      InboxStatus.pending,
    );

    await tester.tap(find.text('Always allow'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Create rule'));
    await settleUi(tester);
    final queued = await tester.runAsync(() => engine.outbox.watchAll().first);
    expect(
      queued!.map((e) => jsonDecode(e.payload)['body']),
      contains(equals({'choice': 'always'})),
    );
  });

  testWidgets('a clarify request is answered with a choice or free text', (
    tester,
  ) async {
    await insertThread(
      tester,
      kind: 'clarify',
      payload: {
        'question': 'Which branch?',
        'choices': ['main', 'dev'],
      },
    );
    await pump(tester);

    expect(find.text('QUESTION FROM YOUR BOT'), findsOneWidget);
    await tester.tap(find.text('dev'));
    await settleUi(tester);

    final queued = await tester.runAsync(() => engine.outbox.watchAll().first);
    expect(
      queued!.map((e) => jsonDecode(e.payload)['body']),
      contains(equals({'choiceId': 'dev'})),
    );
  });

  testWidgets('an unanswerable item explains itself and offers Run as task', (
    tester,
  ) async {
    await insertThread(tester, answerable: false, status: 'unanswerable');
    await pump(tester);

    expect(
      find.textContaining('cannot be answered from your phone'),
      findsOneWidget,
    );
    expect(find.text('Allow once'), findsNothing);

    // The card's button (the composer's is an icon with a tooltip).
    await tester.tap(find.text('Run as task'));
    await settleUi(tester);

    final runs = await tester.runAsync(() => db.select(db.runs).get());
    final task = runs!.firstWhere((r) => !r.isChatTurn);
    expect(task.sessionId, 's1');
    final queued = await tester.runAsync(() => engine.outbox.watchAll().first);
    final create = queued!.firstWhere((e) => e.kind == OutboxKind.runCreate);
    // The request's summary is what runs, in the bot's main session.
    expect(jsonDecode(create.payload)['input'], 'rm -rf build/');
  });

  testWidgets('a turn thinking and tools fold into one row that opens', (
    tester,
  ) async {
    await insertThread(tester, status: 'resolved_once');
    await tester.runAsync(() async {
      Future<void> step(int seq, String kind, String label) => db
          .into(db.runSteps)
          .insert(
            RunStepsCompanion.insert(
              runId: 'chat:s1:1',
              seq: seq,
              kind: kind,
              label: label,
              at: DateTime.now(),
            ),
          );
      await step(1, ChatStepKind.thinking, 'The user wants the build gone.');
      await step(
        2,
        ChatStepKind.toolStarted,
        toolStepLabel('terminal', preview: 'du -sh build/'),
      );
      await step(3, ChatStepKind.toolCompleted, toolStepLabel('terminal'));
      await (db.update(
        db.runs,
      )..where((r) => r.runId.equals('chat:s1:1'))).write(
        RunsCompanion(
          status: const Value('completed'),
          endedAt: Value(DateTime.now().add(const Duration(seconds: 7))),
        ),
      );
    });
    await pump(tester);

    // Folded: one quiet line, no tool chips.
    expect(find.textContaining('Thought for'), findsOneWidget);
    expect(find.textContaining('1 step'), findsOneWidget);
    expect(find.text('Ran a command'), findsNothing);

    await tester.tap(find.textContaining('Thought for'));
    await settleUi(tester);
    expect(find.text('The user wants the build gone.'), findsOneWidget);
    expect(find.text('Ran a command'), findsOneWidget);
    expect(find.text('du -sh build/'), findsOneWidget);
  });

  testWidgets('a server without runs offers no Run as task', (tester) async {
    await insertThread(tester, answerable: false, status: 'unanswerable');
    await pump(tester, runs: false);

    expect(find.text('Run as task'), findsNothing);
    expect(find.byTooltip('Run as task'), findsNothing);
  });

  testWidgets('cards are hidden when the server has no approvals', (
    tester,
  ) async {
    await insertThread(tester);
    await pump(tester, approvals: false);

    expect(find.text('APPROVAL NEEDED'), findsNothing);
  });
}

/// Lets drift's stream queries and the widgets catch up.
Future<void> settleUi(WidgetTester tester) async {
  for (var i = 0; i < 5; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 30)),
    );
    await tester.pump(const Duration(milliseconds: 50));
  }
}
