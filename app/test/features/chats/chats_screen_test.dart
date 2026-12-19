import 'package:botbotbot/data/db/app_database.dart';
import 'package:botbotbot/data/remote/companion_gateway.dart';
import 'package:botbotbot/data/remote/providers.dart';
import 'package:botbotbot/features/bots/application/bots_providers.dart';
import 'package:botbotbot/features/chats/application/chats_providers.dart';
import 'package:botbotbot/features/chats/presentation/chats_screen.dart';
import 'package:botbotbot/features/inbox/application/inbox_providers.dart';
import 'package:companion_api/companion_api.dart' as api;
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'chats_test_support.dart';

void main() {
  final now = DateTime(2026, 12, 18, 15);

  InboxItem waiting(String botId) => InboxItem(
    id: 'i-$botId',
    botId: botId,
    kind: 'approval',
    summary: 'rm -rf build/',
    payload: '{}',
    risk: 'low',
    status: 'pending',
    answerable: true,
    notifiedLocally: false,
  );

  List<Override> overrides({
    Future<List<api.Bot>> Function()? bots,
    List<api.Room> rooms = const [],
    List<api.ActivityRunning> running = const [],
    List<InboxItem> inbox = const [],
    Map<String, Message> last = const {},
  }) => [
    serverUrlProvider.overrideWith(PairedUrl.new),
    allBotsProvider.overrideWith(
      (ref) =>
          bots?.call() ??
          Future.value([
            bot('default', 'Hermes', role: 'Main bot'),
            bot('scout', 'Scout', role: 'Research analyst'),
            bot('quill', 'Quill', role: 'Writer'),
          ]),
    ),
    roomsProvider.overrideWith((ref) async => rooms),
    activityProvider.overrideWith((ref) async => activity(running: running)),
    machineProvider.overrideWith((ref) async => throw const OfflineError()),
    openInboxProvider.overrideWith((ref) => Stream.value(inbox)),
    lastMessageProvider.overrideWith((ref, botId) => Stream.value(last[botId])),
  ];

  late GoRouter router;
  Future<void> pump(WidgetTester tester, List<Override> o) => pumpChatsApp(
    tester,
    overrides: o,
    router: router = testRouter('/', {'/': (_) => ChatsScreen(now: () => now)}),
  );

  Future<void> back(WidgetTester tester) async {
    router.pop();
    await settleScreen(tester);
  }

  testWidgets('lists bots with their last message, running task and '
      'Needs you, and rooms', (tester) async {
    await pump(
      tester,
      overrides(
        running: [running('scout', 'Competitor sweep', step: 2, steps: 5)],
        inbox: [waiting('quill')],
        last: {
          'default': Message(
            id: 'm1',
            sessionId: 's1',
            role: 'user',
            content: 'Check **the** build',
            status: 'sent',
            createdAt: now.subtract(const Duration(minutes: 3)),
          ),
        },
        rooms: [
          room(
            'r1',
            'Launch room',
            ['scout', 'quill'],
            lastText: 'Draft is ready',
            lastAuthor: 'quill',
          ),
          // Its last line is scout's failed turn.
          room(
            'r2',
            'Ops room',
            ['scout', 'quill'],
            lastText: '',
            lastAuthor: 'scout',
          ),
        ],
      ),
    );

    expect(find.text('Chats'), findsOneWidget);
    expect(find.text('Hermes'), findsOneWidget);
    expect(find.text('You: Check the build'), findsOneWidget);
    expect(find.text('Running: Competitor sweep, step 2 of 5'), findsOneWidget);
    expect(find.text('Needs you'), findsOneWidget);
    expect(find.text('Launch room'), findsOneWidget);
    expect(find.text('Quill: Draft is ready'), findsOneWidget);
    expect(find.text("Scout couldn't answer."), findsOneWidget);
    expect(find.text('Running 1'), findsOneWidget);
    expect(find.text('Needs you 1'), findsOneWidget);
    // The machine does not answer.
    expect(find.text('offline'), findsOneWidget);
  });

  testWidgets('filters and search narrow the list', (tester) async {
    await pump(
      tester,
      overrides(
        running: [running('scout', 'Competitor sweep')],
        inbox: [waiting('quill')],
        rooms: [
          room('r1', 'Launch room', ['scout', 'quill']),
        ],
      ),
    );

    await tester.tap(find.text('Running 1'));
    await settleScreen(tester);
    expect(find.text('Scout'), findsOneWidget);
    expect(find.text('Hermes'), findsNothing);
    expect(find.text('Launch room'), findsNothing);

    await tester.tap(find.text('Needs you 1'));
    await settleScreen(tester);
    expect(find.text('Quill'), findsOneWidget);
    expect(find.text('Scout'), findsNothing);

    await tester.ensureVisible(find.text('Rooms'));
    await tester.tap(find.text('Rooms'));
    await settleScreen(tester);
    expect(find.text('Launch room'), findsOneWidget);
    expect(find.text('Quill'), findsNothing);
    // Under Rooms the main action makes a room.
    expect(find.text('New room'), findsOneWidget);

    await tester.ensureVisible(find.text('All'));
    await tester.tap(find.text('All'));
    await settleScreen(tester);
    await tester.enterText(find.byKey(const ValueKey('chats-search')), 'her');
    await settleScreen(tester);
    expect(find.text('Hermes'), findsOneWidget);
    expect(find.text('Scout'), findsNothing);

    await tester.enterText(find.byKey(const ValueKey('chats-search')), 'zzz');
    await settleScreen(tester);
    expect(find.text('Nothing matches “zzz”'), findsOneWidget);
  });

  testWidgets('a bot row opens its chat; New bot, the machine pill and a '
      'room row go where they should', (tester) async {
    await pump(
      tester,
      overrides(
        rooms: [
          room('r1', 'Launch room', ['scout', 'quill']),
        ],
      ),
    );

    await tester.tap(find.text('Scout'));
    await settleScreen(tester);
    expect(landedAt('/bots/scout'), findsOneWidget);
    await back(tester);

    await tester.tap(find.byKey(const ValueKey('chats-new')));
    await settleScreen(tester);
    expect(landedAt('/bots/new'), findsOneWidget);
    await back(tester);

    await tester.longPress(find.byKey(const ValueKey('chats-new')));
    await settleScreen(tester);
    expect(landedAt('/rooms/new'), findsOneWidget);
    await back(tester);

    await tester.tap(find.byKey(const ValueKey('chats-machine')));
    await settleScreen(tester);
    expect(landedAt('/settings/machine'), findsOneWidget);
    await back(tester);

    await tester.tap(find.text('Launch room'));
    await settleScreen(tester);
    expect(landedAt('/rooms/r1'), findsOneWidget);
  });

  testWidgets('an error shows the error state, and Try again reloads', (
    tester,
  ) async {
    var calls = 0;
    await pump(
      tester,
      overrides(
        bots: () {
          calls++;
          return Future.error(const RejectedError('boom', status: 500));
        },
      ),
    );

    expect(find.text('Try again'), findsOneWidget);
    expect(find.textContaining('boom'), findsNothing);
    await tester.tap(find.text('Try again'));
    await settleScreen(tester);
    expect(calls, 2);
  });

  testWidgets('hidden bots stay off the list but can be opened', (
    tester,
  ) async {
    await pump(
      tester,
      overrides(
        bots: () async => [
          bot('default', 'Hermes'),
          api.Bot.fromJson({
            ...bot('quill', 'Quill', role: 'Writer').toJson(),
            'hidden': true,
          }),
        ],
      ),
    );
    expect(find.text('Quill'), findsNothing);

    await tester.tap(find.text('1 hidden bot'));
    await settleScreen(tester);
    await tester.tap(find.text('Quill'));
    await settleScreen(tester);
    expect(landedAt('/bots/quill/profile'), findsOneWidget);
  });

  testWidgets('no bots: an empty state that makes one', (tester) async {
    await pump(tester, overrides(bots: () async => const []));

    expect(find.text('No bots on this machine'), findsOneWidget);
  });

  testWidgets('not paired: the pairing state', (tester) async {
    await pumpChatsApp(
      tester,
      overrides: [serverUrlProvider.overrideWith(NoUrl.new)],
      router: testRouter('/', {'/': (_) => ChatsScreen(now: () => now)}),
    );

    expect(find.text('No bot yet'), findsOneWidget);
    expect(find.byKey(const ValueKey('chats-new')), findsNothing);
    await tester.tap(find.text('Add your Hermes machine'));
    await settleScreen(tester);
    expect(landedAt('/pair'), findsOneWidget);
  });
}
