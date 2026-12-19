import 'dart:async';

import 'package:botbotbot/features/rooms/presentation/new_room_screen.dart';
import 'package:botbotbot/features/rooms/presentation/room_screen.dart';
import 'package:dio/dio.dart' show RequestOptions;
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'chats_test_support.dart';

Map<String, Object?> roomJson({
  String id = 'r1',
  String name = 'Launch room',
  List<String> bots = const ['scout', 'quill'],
}) => {
  'id': id,
  'name': name,
  'bots': bots,
  'createdAt': null,
  'updatedAt': null,
  'latestSeq': 0,
  'lastText': null,
  'lastAuthor': null,
  'lastAt': null,
};

Map<String, Object?> said(int seq, String? author, String text) => {
  'seq': seq,
  'author': author,
  'text': text,
  'at': DateTime.utc(2026, 12, 18, 15, seq).toIso8601String(),
};

List<Map<String, Object?>> threeBots() => [
  botJson(id: 'default', name: 'Hermes'),
  botJson(id: 'scout', name: 'Scout'),
  botJson(id: 'quill', name: 'Quill'),
];

void main() {
  late GoRouter router;

  group('NewRoom', () {
    Future<FakeCompanion> pump(
      WidgetTester tester, {
      Object? Function()? create,
    }) async {
      final companion = FakeCompanion({
        'GET /bots': (_) => threeBots(),
        'POST /rooms': (o) => create?.call() ?? roomJson(),
      });
      router = testRouter('/rooms/new', {
        '/rooms/new': (_) => const NewRoomScreen(),
      });
      await pumpChatsApp(
        tester,
        overrides: [companion.override],
        router: router,
      );
      return companion;
    }

    testWidgets('needs a name and at least two bots, then opens the room', (
      tester,
    ) async {
      final companion = await pump(tester);
      Finder create() => find.byKey(const ValueKey('new-room-create'));
      bool enabled() =>
          tester.widget<ButtonStyleButton>(create()).onPressed != null;

      expect(enabled(), isFalse);
      await tester.enterText(
        find.byKey(const ValueKey('new-room-name')),
        'Launch room',
      );
      await tester.tap(find.byKey(const ValueKey('new-room-bot-scout')));
      await settleScreen(tester);
      expect(enabled(), isFalse);
      await tester.tap(find.byKey(const ValueKey('new-room-bot-quill')));
      await settleScreen(tester);
      expect(enabled(), isTrue);

      await tester.tap(create());
      await settleScreen(tester);

      final sent = FakeCompanion.body(companion.sent('POST /rooms').single);
      expect(sent, {
        'name': 'Launch room',
        'bots': ['scout', 'quill'],
      });
      expect(landedAt('/rooms/r1'), findsOneWidget);
    });

    testWidgets('a refusal shows its detail', (tester) async {
      await pump(tester, create: () => refusal('Unknown bot: quill'));

      await tester.enterText(
        find.byKey(const ValueKey('new-room-name')),
        'Launch room',
      );
      await tester.tap(find.byKey(const ValueKey('new-room-bot-scout')));
      await tester.tap(find.byKey(const ValueKey('new-room-bot-quill')));
      await settleScreen(tester);
      await tester.tap(find.byKey(const ValueKey('new-room-create')));
      await settleScreen(tester);

      expect(find.text('Unknown bot: quill'), findsOneWidget);
    });
  });

  group('Room', () {
    Future<FakeCompanion> pump(
      WidgetTester tester,
      Object? Function(RequestOptions o) messages, {
      Map<String, Object? Function(RequestOptions o)> extra = const {},
    }) async {
      final companion = FakeCompanion({
        'GET /bots': (_) => threeBots(),
        'GET /rooms': (_) => [roomJson()],
        'GET /rooms/r1/messages': messages,
        ...extra,
      });
      router = testRouter('/', {
        '/': (_) => const Scaffold(body: Text('chats')),
        '/rooms/:id': (s) => RoomScreen(roomId: s.pathParameters['id']!),
      });
      await pumpChatsApp(
        tester,
        overrides: [companion.override],
        router: router,
      );
      unawaited(router.push('/rooms/r1'));
      await settleScreen(tester);
      // The room polls: stop it with the test.
      addTearDown(() => tester.pumpWidget(const SizedBox()));
      return companion;
    }

    testWidgets('messages with names, who is thinking, and polling from the '
        'latest seq', (tester) async {
      var reads = 0;
      final companion = await pump(tester, (o) {
        reads++;
        return reads == 1
            ? {
                'messages': [
                  said(1, null, 'What should we launch?'),
                  said(2, 'scout', 'The **beta** first.'),
                ],
                'thinking': ['quill'],
                'latestSeq': 2,
              }
            : {
                'messages': [said(3, 'quill', 'Agreed, beta first.')],
                'thinking': <String>[],
                'latestSeq': 3,
              };
      });

      expect(find.text('Launch room'), findsOneWidget);
      expect(find.text('Scout, Quill'), findsOneWidget);
      expect(find.text('What should we launch?'), findsOneWidget);
      expect(find.text('Scout'), findsOneWidget);
      expect(find.textContaining('beta'), findsOneWidget);
      expect(find.text('Quill is thinking…'), findsOneWidget);

      await tester.pump(RoomScreen.pollEvery);
      await settleScreen(tester);

      final second = companion.sent('GET /rooms/r1/messages')[1];
      expect(second.queryParameters['since'], 2);
      expect(find.text('Agreed, beta first.'), findsOneWidget);
      expect(find.text('Quill is thinking…'), findsNothing);
    });

    testWidgets('a bot that could not answer says so', (tester) async {
      await pump(
        tester,
        (o) => {
          'messages': [
            said(1, null, 'What should we launch?'),
            said(2, 'scout', 'The beta first.'),
            // The backend's line for quill's failed turn.
            said(3, 'quill', ''),
          ],
          'thinking': <String>[],
          'latestSeq': 3,
        },
      );

      expect(find.text('The beta first.'), findsOneWidget);
      expect(find.text("Quill couldn't answer."), findsOneWidget);
      expect(find.text('Quill is thinking…'), findsNothing);
    });

    testWidgets('sending posts the text and shows it', (tester) async {
      final companion = await pump(
        tester,
        (o) => {
          'messages': <Object?>[],
          'thinking': <String>[],
          'latestSeq': 0,
        },
        extra: {'POST /rooms/r1/messages': (o) => said(1, null, 'Hello all')},
      );
      expect(find.text('No messages yet'), findsOneWidget);

      await tester.enterText(
        find.byKey(const ValueKey('room-composer')),
        'Hello all',
      );
      await tester.pump();
      await tester.tap(find.byKey(const ValueKey('room-send')));
      await settleScreen(tester);

      expect(
        FakeCompanion.body(companion.sent('POST /rooms/r1/messages').single),
        {'text': 'Hello all'},
      );
      expect(find.text('Hello all'), findsOneWidget);
    });

    testWidgets('delete asks, deletes and leaves the room', (tester) async {
      final companion = await pump(
        tester,
        (o) => {
          'messages': <Object?>[],
          'thinking': <String>[],
          'latestSeq': 0,
        },
        extra: {'DELETE /rooms/r1': (_) => null},
      );

      await tester.tap(find.byKey(const ValueKey('room-menu')));
      await settleScreen(tester);
      await tester.tap(find.text('Delete room'));
      await settleScreen(tester);
      expect(find.text('Delete Launch room?'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('room-delete-confirm')));
      await settleScreen(tester);

      expect(companion.sent('DELETE /rooms/r1'), hasLength(1));
      expect(find.text('chats'), findsOneWidget);
    });

    testWidgets('a room that cannot be read shows Try again', (tester) async {
      await pump(tester, (o) => refusal('room store down', status: 500));

      expect(find.text('Try again'), findsOneWidget);
      expect(find.textContaining('room store down'), findsNothing);
    });
  });
}
