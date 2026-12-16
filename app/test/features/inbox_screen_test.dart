import 'package:botbotbot/app/router.dart';
import 'package:botbotbot/data/db/app_database.dart';
import 'package:botbotbot/data/remote/companion_gateway.dart';
import 'package:botbotbot/data/repositories/inbox_repository.dart';
import 'package:botbotbot/data/sync/outbox.dart';
import 'package:botbotbot/features/inbox/application/inbox_actions.dart';
import 'package:botbotbot/features/inbox/application/inbox_providers.dart';
import 'package:botbotbot/features/inbox/presentation/inbox_card.dart';
import 'package:botbotbot/features/inbox/presentation/inbox_screen.dart';
import 'package:botbotbot/l10n/gen/app_localizations.dart';
import 'package:design_system/design_system.dart';
import 'package:flutter_localizations/flutter_localizations.dart'
    show GlobalWidgetsLocalizations;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../data/support/fakes.dart';

/// A widget test that unmounts its tree at the end and lets drift's stream
/// clean-up timer run in fake time, so no timer is left pending.
void inboxTest(String name, Future<void> Function(WidgetTester) body) {
  testWidgets(name, (tester) async {
    await body(tester);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(milliseconds: 10));
  });
}

void main() {
  late AppDatabase db;
  late OutboxStore outbox;
  late InboxRepository repo;
  late FakeGateway gateway;
  late List<InboxItem> started;

  setUp(() {
    db = memoryDatabase();
    outbox = OutboxStore(db);
    repo = InboxRepository(db, outbox);
    gateway = FakeGateway();
    started = [];
  });

  tearDown(() async => db.close());

  Future<void> seed(WidgetTester tester, List<InboxItemDto> items) =>
      tester.runAsync(() => repo.mergePending(items));

  Future<void> pumpScreen(WidgetTester tester, Widget home) async {
    tester.view.physicalSize = const Size(400, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          inboxRepositoryProvider.overrideWithValue(repo),
          inboxActionsProvider.overrideWithValue(
            InboxActions(
              inbox: repo,
              gateway: gateway,
              runAsTask: (i) async => started.add(i),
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
          home: home,
        ),
      ),
    );
    // Drift streams deliver on real time.
    await tester.runAsync(() => Future<void>.delayed(settle30));
    await tester.pump();
  }

  InboxItemDto approval(String id, {String risk = 'low', bool ok = true}) =>
      InboxItemDto(
        id: id,
        botId: 'default',
        kind: 'approval',
        summary: 'Run a shell command',
        payload: const {
          'inputs': {'command': 'rm -rf build/'},
        },
        risk: risk,
        status: ok ? 'pending' : 'unanswerable',
        answerable: ok,
        expiresAt: DateTime.now().add(const Duration(minutes: 10)),
      );

  // Hermes's own shape: the summary is the start of the command.
  InboxItemDto hermesApproval(String id) => InboxItemDto(
    id: id,
    botId: 'default',
    kind: 'approval',
    summary: "execute_code <<'PY'",
    payload: const {
      'command': "execute_code <<'PY'\nprint('hi')\nPY",
      'description':
          'execute_code script execution. The script can mutate files',
    },
    risk: 'low',
    status: 'pending',
    answerable: true,
    expiresAt: DateTime.now().add(const Duration(minutes: 10)),
  );

  inboxTest('an approval is titled by its reason, the command shown once', (
    tester,
  ) async {
    await seed(tester, [hermesApproval('a1')]);
    await pumpScreen(tester, const InboxScreen());
    expect(
      find.text('Execute_code script execution. The script can mutate files'),
      findsOneWidget,
    );
    expect(find.text("execute_code <<'PY'"), findsNothing);
    expect(find.textContaining("print('hi')"), findsOneWidget);
    expect(find.text('Details'), findsNothing);
  });

  inboxTest('in chat an answered approval folds to one line, tap to open', (
    tester,
  ) async {
    await seed(tester, [hermesApproval('a1')]);
    await pumpScreen(
      tester,
      Scaffold(
        body: StreamBuilder(
          stream: repo.watchRequests('default'),
          builder: (context, snap) => ListView(
            children: [
              for (final i in snap.data ?? const <InboxItem>[])
                InboxCard(key: ValueKey(i.id), item: i, foldWhenAnswered: true),
            ],
          ),
        ),
      ),
    );
    expect(find.text('Allow once'), findsOneWidget);

    await tester.tap(find.text('Allow once'));
    await tester.runAsync(() => Future<void>.delayed(settle30));
    await tester.pump();
    expect(find.text('Allow once'), findsNothing);
    expect(find.text('Allowed once'), findsOneWidget);
    expect(find.textContaining("print('hi')"), findsNothing);

    await tester.tap(find.text('Allowed once'));
    await tester.pump();
    expect(find.textContaining("print('hi')"), findsOneWidget);
  });

  inboxTest('empty inbox', (tester) async {
    await pumpScreen(tester, const InboxScreen());
    expect(find.text('Nothing waiting'), findsOneWidget);
  });

  inboxTest('without wiring the screen shows its error state', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          localizationsDelegates: const [
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
          ],
          supportedLocales: AppLocalizations.supportedLocales,
          home: const InboxScreen(),
        ),
      ),
    );
    await tester.pump();
    expect(find.text('Could not load the inbox'), findsOneWidget);
  });

  inboxTest('a high-risk approval shows the warning and its input', (
    tester,
  ) async {
    await seed(tester, [approval('a1', risk: 'high')]);
    await pumpScreen(tester, const InboxScreen());
    expect(find.text('Approval needed'), findsOneWidget);
    expect(find.text('High risk'), findsOneWidget);
    expect(find.text('rm -rf build/'), findsOneWidget);
    expect(find.text('Allow once'), findsOneWidget);
  });

  inboxTest('Allow once resolves the item and queues the answer', (
    tester,
  ) async {
    await seed(tester, [approval('a1')]);
    await pumpScreen(tester, const InboxScreen());

    await tester.tap(find.text('Allow once'));
    await tester.runAsync(() => Future<void>.delayed(settle30));
    await tester.pump();

    expect(find.text('Nothing waiting'), findsOneWidget);
    final row = (await tester.runAsync(() => repo.item('a1')))!;
    expect(row.status, InboxStatus.resolved);
    expect(row.resolution, '{"choice":"once"}');
    final queued = (await tester.runAsync(
      () => outbox.queuedKind(OutboxKind.resolve),
    ))!;
    expect(queued, hasLength(1));
  });

  inboxTest('Always allow confirms before it sends', (tester) async {
    await seed(tester, [approval('a1')]);
    await pumpScreen(tester, const InboxScreen());

    await tester.tap(find.text('Always allow'));
    await tester.pumpAndSettle();
    expect(
      find.text(
        'This creates a lasting rule: your bot will not ask again for this kind of action.',
      ),
      findsOneWidget,
    );
    expect(
      (await tester.runAsync(() => repo.item('a1')))!.status,
      InboxStatus.pending,
    );
    await tester.tap(find.text('Create rule'));
    await tester.pumpAndSettle();
    await tester.runAsync(() => Future<void>.delayed(settle30));
    expect(
      (await tester.runAsync(() => repo.item('a1')))!.resolution,
      '{"choice":"always"}',
    );
  });

  inboxTest('an unanswerable item explains and offers Run as task', (
    tester,
  ) async {
    await seed(tester, [approval('u1', ok: false)]);
    await pumpScreen(tester, const InboxScreen());

    expect(find.text('Allow once'), findsNothing);
    expect(find.textContaining('cannot be answered'), findsOneWidget);
    await tester.tap(find.text('Run as task'));
    await tester.pump();
    expect(started.single.id, 'u1');
  });

  inboxTest('a clarify with choices answers by choice id', (tester) async {
    await seed(tester, [
      const InboxItemDto(
        id: 'c1',
        botId: 'default',
        kind: 'clarify',
        summary: 'Which folder?',
        status: 'pending',
        answerable: true,
        payload: {
          'question': 'Which folder?',
          'choices': [
            {'id': 'a', 'label': 'Docs'},
          ],
        },
      ),
    ]);
    await pumpScreen(tester, const InboxScreen());
    await tester.tap(find.text('Docs'));
    await tester.runAsync(() => Future<void>.delayed(settle30));
    expect(
      (await tester.runAsync(() => repo.item('c1')))!.resolution,
      '{"choiceId":"a"}',
    );
  });

  inboxTest('an expired item shows Expired and Retry asks again', (
    tester,
  ) async {
    await seed(tester, [approval('a1')]);
    await tester.runAsync(() => repo.setStatus('a1', InboxStatus.expired));
    // Expired items are not "open": open the card by its own screen.
    await pumpScreen(tester, const InboxItemScreen(itemId: 'a1'));
    expect(find.text('Expired'), findsOneWidget);

    await tester.tap(find.text('Retry'));
    await tester.runAsync(() => Future<void>.delayed(settle30));
    await tester.pump();
    expect(gateway.calls, contains('retry:a1'));
    expect(find.text('Asked again'), findsOneWidget);
  });

  inboxTest('a failed Retry keeps the card and says so', (tester) async {
    await seed(tester, [approval('a1')]);
    await tester.runAsync(() => repo.setStatus('a1', InboxStatus.expired));
    gateway.failNext('retry', [const OfflineError()]);
    await pumpScreen(tester, const InboxItemScreen(itemId: 'a1'));

    await tester.tap(find.text('Retry'));
    await tester.runAsync(() => Future<void>.delayed(settle30));
    await tester.pump();
    expect(
      find.text('Could not ask again. Try again in a moment.'),
      findsOneWidget,
    );
    expect(find.text('Expired'), findsOneWidget);
  });

  inboxTest('a resolved item shows what was chosen', (tester) async {
    await seed(tester, [approval('a1')]);
    await tester.runAsync(() => repo.resolve('a1', {'choice': 'deny'}));
    await pumpScreen(tester, const InboxItemScreen(itemId: 'a1'));
    expect(find.text('Denied'), findsOneWidget);
    expect(find.text('Allow once'), findsNothing);
  });

  inboxTest('a missing item says it is gone', (tester) async {
    await pumpScreen(tester, const InboxItemScreen(itemId: 'nope'));
    expect(find.text('This request is gone.'), findsOneWidget);
  });

  test('the deep link path matches the notification route', () {
    expect(Routes.inboxItem('default', 'a 1'), '/bots/default/inbox/a%201');
  });
}

const settle30 = Duration(milliseconds: 30);
