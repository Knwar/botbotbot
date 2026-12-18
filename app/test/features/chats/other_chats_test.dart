import 'package:botbotbot/data/remote/companion_gateway.dart';
import 'package:botbotbot/data/remote/providers.dart';
import 'package:botbotbot/features/bots/application/bots_providers.dart';
import 'package:botbotbot/features/chat/domain/thread.dart';
import 'package:botbotbot/features/chat/domain/transcript_view.dart';
import 'package:botbotbot/features/chat/presentation/other_chats_screen.dart';
import 'package:botbotbot/features/chat/presentation/threads_screen.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/support/fakes.dart';
import 'chats_test_support.dart';

final t0 = DateTime.utc(2026, 12, 10, 9);

TranscriptRow _row(
  String role,
  int sec, {
  String content = '',
  List<TranscriptToolCall> calls = const [],
  String? callId,
  String? toolName,
  String? reasoning,
}) => TranscriptRow(
  role: role,
  at: t0.add(Duration(seconds: sec)),
  content: content,
  toolCalls: calls,
  toolCallId: callId,
  toolName: toolName,
  reasoning: reasoning,
  finishReason: role == 'assistant' && calls.isEmpty ? 'stop' : null,
);

Map<String, Object?> _session(
  String id,
  String source, {
  String? title,
  String? preview,
  int count = 4,
}) => {
  'id': id,
  'source': source,
  'title': title,
  'preview': preview,
  'lastActive': t0.toIso8601String(),
  'messageCount': count,
};

void main() {
  group('transcriptEntries', () {
    test('asks and answers, the work between folded into the answer', () {
      final e = transcriptEntries([
        _row('user', 0, content: 'disk?'),
        _row(
          'assistant',
          1,
          content: 'Checking',
          reasoning: 'Look at df.',
          calls: [
            (
              name: 'terminal',
              preview: null,
              arguments: '{"command":"df"}',
              id: 'c1',
            ),
          ],
        ),
        _row(
          'tool',
          4,
          content: '80% used',
          callId: 'c1',
          toolName: 'terminal',
        ),
        _row('assistant', 6, content: 'It is **80%** full.'),
        _row('user', 60, content: 'thanks'),
        _row('assistant', 61, content: 'Any time.'),
      ]);
      expect(e.map((x) => x.runtimeType), [
        TranscriptAsk,
        TranscriptAnswer,
        TranscriptAsk,
        TranscriptAnswer,
      ]);
      final first = e[1] as TranscriptAnswer;
      expect(first.text, 'It is **80%** full.');
      expect(first.activity.hasThinking, isTrue);
      final tool = first.activity.items.whereType<ToolItem>().single;
      expect(
        (tool.name, tool.output, tool.duration),
        ('terminal', '80% used', const Duration(seconds: 3)),
      );
      expect(first.endedAt.difference(first.startedAt).inSeconds, 5);
      expect((e[3] as TranscriptAnswer).activity.isEmpty, isTrue);
    });

    test('work left without an answer shows on its own; empty rows do not', () {
      final e = transcriptEntries([
        _row('user', 0),
        _row(
          'assistant',
          1,
          calls: [
            (name: 'web_search', preview: null, arguments: null, id: null),
          ],
        ),
        _row('user', 9, content: 'stop'),
      ]);
      expect(e.map((x) => x.runtimeType), [TranscriptAnswer, TranscriptAsk]);
      expect((e.first as TranscriptAnswer).text, isEmpty);
    });
  });

  group('screens', () {
    late FakeGateway gateway;
    late FakeCompanion companion;
    late GoRouter router;
    late List<Map<String, Object?>> sessions;
    var hasMore = false;

    setUp(() {
      gateway = FakeGateway();
      hasMore = false;
      sessions = [
        _session('tg-1', 'telegram', title: 'Trip plans', count: 12),
        _session('cron-1', 'cron', preview: 'Morning brief\nmore'),
        _session('x-1', 'carrier_pigeon'),
      ];
      companion = FakeCompanion({
        'GET /bots/scout/sessions/other': (o) {
          final offset = o.queryParameters['offset'] as int? ?? 0;
          return {
            'sessions': offset == 0
                ? sessions
                : [_session('cli-9', 'cli', title: 'Old CLI chat')],
            'hasMore': offset == 0 && hasMore,
          };
        },
      });
    });

    List<Override> overrides() => [
      companion.override,
      gatewayProvider.overrideWithValue(gateway),
      serverUrlProvider.overrideWith(PairedUrl.new),
      allBotsProvider.overrideWith(
        (ref) async => [bot('scout', 'Scout', role: 'Research analyst')],
      ),
      tasksProvider.overrideWith((ref, botId) async => []),
      activityProvider.overrideWith((ref) async => activity()),
    ];

    Future<void> pump(WidgetTester tester, String initial) async {
      router = testRouter(initial, {
        '/bots/:id/threads': (s) =>
            ThreadsScreen(botId: s.pathParameters['id']!),
        '/bots/:id/threads/other': (s) =>
            OtherChatsScreen(botId: s.pathParameters['id']!, now: () => t0),
        '/bots/:id/threads/other/:sid': (s) => OtherChatScreen(
          botId: s.pathParameters['id']!,
          sessionId: s.pathParameters['sid']!,
          source: s.uri.queryParameters['source'] ?? '',
          title: s.uri.queryParameters['title'],
        ),
      });
      await pumpChatsApp(tester, overrides: overrides(), router: router);
    }

    testWidgets('the threads screen opens the list; rows show source, title, '
        'count and time', (tester) async {
      await pump(tester, '/bots/scout/threads');
      await tester.tap(find.byKey(const ValueKey('threads-other')));
      await settleScreen(tester);

      expect(find.text('Other conversations'), findsOneWidget);
      expect(find.text('Trip plans'), findsOneWidget);
      expect(find.text('Telegram · 12 messages'), findsOneWidget);
      // No title: the start of its first message.
      expect(find.text('Morning brief'), findsOneWidget);
      expect(find.text('Scheduled task · 4 messages'), findsOneWidget);
      // A source the app has no name for: Hermes's, readable.
      expect(find.text('Carrier pigeon · 4 messages'), findsOneWidget);
      expect(find.byIcon(Icons.send_rounded), findsOneWidget);
      expect(find.byKey(const ValueKey('other-chats-more')), findsNothing);
    });

    testWidgets('Show more loads the next page', (tester) async {
      hasMore = true;
      await pump(tester, '/bots/scout/threads/other');
      await tester.tap(find.byKey(const ValueKey('other-chats-more')));
      await settleScreen(tester);

      expect(find.text('Old CLI chat'), findsOneWidget);
      expect(find.text('Command line · 4 messages'), findsOneWidget);
      expect(find.byKey(const ValueKey('other-chats-more')), findsNothing);
      expect(
        companion.sent('GET /bots/scout/sessions/other').last.queryParameters,
        {'limit': 50, 'offset': 3},
      );
    });

    testWidgets('none: an empty state', (tester) async {
      sessions = [];
      await pump(tester, '/bots/scout/threads/other');
      expect(find.text('No other conversations'), findsOneWidget);
    });

    testWidgets('a failure offers Retry', (tester) async {
      companion.routes['GET /bots/scout/sessions/other'] = (o) =>
          refusal('Hermes management is not set up', status: 503);
      await pump(tester, '/bots/scout/threads/other');
      expect(find.text('Try again'), findsOneWidget);
      await tester.tap(find.text('Try again'));
      await settleScreen(tester);
      expect(companion.sent('GET /bots/scout/sessions/other'), hasLength(2));
    });

    testWidgets('a conversation opens read-only; Continue starts a side chat '
        'about it', (tester) async {
      gateway.transcripts['tg-1'] = [
        _row('user', 0, content: 'Book the train'),
        _row(
          'assistant',
          1,
          calls: [
            (
              name: 'web_search',
              preview: 'trains',
              arguments: '{"query":"trains"}',
              id: 'c1',
            ),
          ],
        ),
        _row('tool', 3, content: 'found 2', callId: 'c1'),
        _row('assistant', 5, content: 'The 9:10 is free.'),
      ];
      await pump(tester, '/bots/scout/threads/other');
      await tester.tap(find.text('Trip plans'));
      await settleScreen(tester);

      expect(gateway.calls, contains('transcript:tg-1'));
      expect(find.text('Book the train'), findsOneWidget);
      expect(find.textContaining('The 9:10 is free.'), findsWidgets);
      expect(find.textContaining('1 step'), findsOneWidget);
      expect(find.textContaining('read-only here'), findsOneWidget);
      expect(find.byType(TextField), findsNothing);

      await tester.tap(find.byKey(const ValueKey('other-chat-continue')));
      await settleScreen(tester);
      expect(gateway.calls, contains('createSession:scout'));
      expect(
        landedAt(
          Uri(
            path: '/bots/scout',
            queryParameters: {
              'session': 'new',
              'draft': 'About our Telegram conversation “Trip plans”: ',
            },
          ).toString(),
        ),
        findsOneWidget,
      );
    });

    testWidgets('an empty conversation says so', (tester) async {
      await pump(tester, '/bots/scout/threads/other/s9?source=cli');
      expect(find.text('No messages to show'), findsOneWidget);
      expect(find.text('Command line'), findsOneWidget);
    });
  });
}
