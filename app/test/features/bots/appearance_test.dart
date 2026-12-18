import 'dart:async';
import 'dart:typed_data';

import 'package:botbotbot/features/bots/application/appearance_providers.dart';
import 'package:botbotbot/features/bots/application/photo_tools.dart';
import 'package:botbotbot/features/bots/presentation/appearance_sheets.dart'
    show pictureChoices;
import 'package:botbotbot/features/bots/presentation/bot_profile_screen.dart';
import 'package:botbotbot/features/chat/presentation/chat_backdrop.dart';
import 'package:botbotbot/features/shared/bot_avatar.dart';
import 'package:companion_api/companion_api.dart' as api;
import 'package:design_system/design_system.dart';
import 'package:dio/dio.dart' show Headers, ResponseBody;
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/support/fake_adapter.dart' show jsonBody;
import '../chats/bot_profile_screen_test.dart' show setupJson;
import '../chats/chats_test_support.dart';

/// A 1 x 1 PNG.
final png = Uint8List.fromList([
  0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A, 0x00, 0x00, 0x00, 0x0D, //
  0x49, 0x48, 0x44, 0x52, 0x00, 0x00, 0x00, 0x01, 0x00, 0x00, 0x00, 0x01,
  0x08, 0x06, 0x00, 0x00, 0x00, 0x1F, 0x15, 0xC4, 0x89, 0x00, 0x00, 0x00,
  0x0D, 0x49, 0x44, 0x41, 0x54, 0x78, 0x9C, 0x63, 0xF8, 0xCF, 0xC0, 0xF0,
  0x1F, 0x00, 0x05, 0x00, 0x01, 0xFF, 0x89, 0x99, 0x3D, 0x1D, 0x00, 0x00,
  0x00, 0x00, 0x49, 0x45, 0x4E, 0x44, 0xAE, 0x42, 0x60, 0x82,
]);

const imageA = 'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa';
const imageB = 'bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb';

Map<String, Object?> look({
  Map<String, Object?> avatar = const {'kind': 'generated', 'seed': 'scout'},
  Map<String, Object?> background = const {'kind': 'none'},
  List<Map<String, Object?>> chats = const [],
}) => {'avatar': avatar, 'background': background, 'chats': chats};

Map<String, Object?> lookingBot(
  String id,
  String name,
  Map<String, Object?> l,
) => {...botJson(id: id, name: name), 'appearance': l};

/// The phone's photo library, faked.
class FakePhotos implements PhotoSource {
  FakePhotos(this.photo);
  final Uint8List? photo;
  int picked = 0;

  @override
  Future<Uint8List?> pick() async {
    picked++;
    return photo;
  }
}

/// Image work without an isolate: fixed sizes and bytes.
class FakeProcessor implements PhotoProcessor {
  Rect? cropped;
  var backgrounds = 0;

  @override
  Future<PreparedPhoto?> prepare(Uint8List bytes) async =>
      bytes.isEmpty ? null : (bytes: png, size: const Size(800, 600));

  @override
  Future<Uint8List> picture(Uint8List photo, Rect crop) async {
    cropped = crop;
    return Uint8List.fromList([0xFF, 0xD8, 0xFF, 1]);
  }

  @override
  Future<Uint8List> background(Uint8List photo) async {
    backgrounds++;
    return Uint8List.fromList([0xFF, 0xD8, 0xFF, 2]);
  }
}

ResponseBody imageBody() => ResponseBody.fromBytes(
  png,
  200,
  headers: {
    Headers.contentTypeHeader: ['image/png'],
  },
);

void main() {
  group('backgroundFor', () {
    api.Bot withLook(Map<String, Object?> l) =>
        api.Bot.fromJson(lookingBot('scout', 'Scout', l));

    test('a side chat has its own, else the bot\'s; none is null', () {
      final b = withLook(
        look(
          background: {'kind': 'preset', 'preset': 'dusk'},
          chats: [
            {
              'sessionId': 's1',
              'background': {'kind': 'preset', 'preset': 'grid'},
            },
            {
              'sessionId': 's2',
              'background': {'kind': 'none'},
            },
          ],
        ),
      );
      expect(backgroundFor(b, null)?.preset, 'dusk');
      expect(backgroundFor(b, 's1')?.preset, 'grid');
      expect(backgroundFor(b, 's2'), isNull);
      expect(backgroundFor(b, 'other')?.preset, 'dusk');
      expect(hasOwnBackground(b, 's1'), isTrue);
      expect(hasOwnBackground(b, 'other'), isFalse);
      expect(backgroundFor(bot('x', 'X'), null), isNull);
      expect(backgroundFor(null, null), isNull);
    });

    test('the photo fade never drops below its floor', () {
      expect(photoFade(0), minPhotoFade);
      expect(photoFade(null), minPhotoFade);
      expect(photoFade(0.9), closeTo(0.945, 0.001));
      expect(photoFade(5), photoFade(0.9));
    });
  });

  group('BotAvatar', () {
    Future<void> pumpAvatar(WidgetTester tester, api.Bot b) async {
      final companion = FakeCompanion({
        'GET /bots/scout/images/$imageA': (_) => imageBody(),
      });
      await pumpChatsApp(
        tester,
        overrides: [companion.override],
        home: Scaffold(body: BotAvatar(bot: b, size: 96)),
      );
    }

    testWidgets('draws the picture its seed names', (tester) async {
      await pumpAvatar(
        tester,
        api.Bot.fromJson(
          lookingBot(
            'scout',
            'Scout',
            look(avatar: {'kind': 'generated', 'seed': 'feed42'}),
          ),
        ),
      );
      final g = tester.widget<GeneratedAvatar>(find.byType(GeneratedAvatar));
      expect(g.seed, 'feed42');
      expect(g.face, isNull);
      expect(g.size, 96);
    });

    testWidgets('a bot that never had a seed keeps the face it chose', (
      tester,
    ) async {
      await pumpAvatar(
        tester,
        api.Bot.fromJson({...botJson(id: 'scout'), 'avatar': 'face:grin'}),
      );
      final g = tester.widget<GeneratedAvatar>(find.byType(GeneratedAvatar));
      expect(g.seed, 'scout');
      expect(g.face, DsFace.grin);
    });

    testWidgets('shows the photo once it loads', (tester) async {
      await pumpAvatar(
        tester,
        api.Bot.fromJson(
          lookingBot(
            'scout',
            'Scout',
            look(avatar: {'kind': 'photo', 'seed': 's', 'imageId': imageA}),
          ),
        ),
      );
      expect(find.byType(PhotoAvatar), findsOneWidget);
      expect(find.byType(GeneratedAvatar), findsNothing);
    });
  });

  group('ChatBackdrop', () {
    Future<void> pumpBackdrop(
      WidgetTester tester,
      api.ChatBackground? b,
    ) async {
      final companion = FakeCompanion({
        'GET /bots/scout/images/$imageA': (_) => imageBody(),
      });
      await pumpChatsApp(
        tester,
        overrides: [companion.override],
        home: Scaffold(
          body: ChatBackdrop(
            botId: 'scout',
            background: b,
            child: const BackdropBubble(child: SizedBox(width: 10, height: 10)),
          ),
        ),
      );
    }

    testWidgets('no background: replies stay bare', (tester) async {
      await pumpBackdrop(tester, null);
      expect(find.byKey(const ValueKey('backdrop-bubble')), findsNothing);
      expect(find.byType(DsBackdropView), findsNothing);
    });

    testWidgets('a preset paints behind, and replies get a backing', (
      tester,
    ) async {
      await pumpBackdrop(
        tester,
        const api.ChatBackground(
          kind: api.ChatBackgroundKind.preset,
          preset: 'waves',
        ),
      );
      expect(
        tester.widget<DsBackdropView>(find.byType(DsBackdropView)).backdrop,
        DsBackdrop.waves,
      );
      expect(find.byKey(const ValueKey('backdrop-bubble')), findsOneWidget);
    });

    testWidgets('an unknown preset shows nothing', (tester) async {
      await pumpBackdrop(
        tester,
        const api.ChatBackground(
          kind: api.ChatBackgroundKind.preset,
          preset: 'from-the-future',
        ),
      );
      expect(find.byKey(const ValueKey('backdrop-bubble')), findsNothing);
    });

    testWidgets('a photo is faded by its dim and blurred', (tester) async {
      await pumpBackdrop(
        tester,
        const api.ChatBackground(
          kind: api.ChatBackgroundKind.photo,
          imageId: imageA,
          dim: 0.5,
          blur: 0.5,
        ),
      );
      expect(find.byType(ImageFiltered), findsOneWidget);
      final fades = tester
          .widgetList<ColoredBox>(
            find.descendant(
              of: find.byType(PhotoBackdrop),
              matching: find.byType(ColoredBox),
            ),
          )
          .map((b) => b.color.a);
      expect(fades, contains(closeTo(photoFade(0.5), 0.01)));
      expect(find.byKey(const ValueKey('backdrop-bubble')), findsOneWidget);
    });
  });

  group('the profile\'s Appearance', () {
    late GoRouter router;
    late Map<String, Object?> current;
    late FakePhotos photos;
    late FakeProcessor processor;

    Future<FakeCompanion> pump(
      WidgetTester tester, {
      Map<String, Object?>? start,
      Uint8List? photo,
    }) async {
      current = start ?? look();
      photos = FakePhotos(photo ?? png);
      processor = FakeProcessor();
      final companion = FakeCompanion({
        'GET /bots': (_) => [
          botJson(id: 'default', name: 'Hermes'),
          lookingBot('scout', 'Scout', current),
        ],
        'GET /bots/scout/setup': (_) => setupJson('scout', 'Scout'),
        'GET /tasks': (_) => <Object?>[],
        'GET /activity': (_) => {
          'running': <Object?>[],
          'upNext': <Object?>[],
          'recent': <Object?>[],
          'webhookRuns': <Object?>[],
        },
        'GET /bots/scout/images/$imageA': (_) => imageBody(),
        'GET /bots/scout/images/$imageB': (_) => imageBody(),
        'POST /bots/scout/images': (_) =>
            jsonBody(201, {'id': imageB, 'type': 'image/jpeg', 'size': 4}),
        'PUT /bots/scout/appearance': (o) {
          final body = FakeCompanion.body(o);
          current = {
            ...current,
            if (body['avatar'] != null) 'avatar': body['avatar'],
            if (body['background'] != null) 'background': body['background'],
          };
          return current;
        },
      });
      router = testRouter('/', {
        '/': (_) => const Scaffold(body: Text('chats')),
        '/bots/:id/profile': (s) =>
            BotProfileScreen(botId: s.pathParameters['id']!),
      });
      await pumpChatsApp(
        tester,
        overrides: [
          companion.override,
          photoSourceProvider.overrideWithValue(photos),
          photoProcessorProvider.overrideWithValue(processor),
        ],
        router: router,
      );
      unawaited(router.push('/bots/scout/profile'));
      await settleScreen(tester);
      return companion;
    }

    Future<void> open(WidgetTester tester, String row) async {
      final f = find.byKey(ValueKey(row));
      await tester.scrollUntilVisible(f, 200);
      await tester.ensureVisible(f);
      await tester.pump();
      await tester.tap(f);
      await settleScreen(tester);
    }

    Map<String, Object?> lastPut(FakeCompanion c) =>
        FakeCompanion.body(c.sent('PUT /bots/scout/appearance').last);

    testWidgets('picking another generated picture saves its seed', (
      tester,
    ) async {
      final companion = await pump(tester);
      expect(find.text('Generated'), findsOneWidget);
      await open(tester, 'bot-picture');
      expect(find.text("Scout's picture"), findsOneWidget);
      // The current picture comes first, then fresh ones.
      final choices = tester
          .widgetList<GeneratedBotAvatar>(find.byType(GeneratedBotAvatar))
          .map((g) => g.seed)
          .whereType<String>()
          .toList();
      expect(choices, hasLength(pictureChoices));
      expect(choices.first, 'scout');

      await tester.tap(find.byKey(const ValueKey('picture-choice-2')));
      await settleScreen(tester);
      expect(lastPut(companion), {
        'avatar': {'kind': 'generated', 'seed': choices[2]},
      });

      await tester.tap(find.byKey(const ValueKey('picture-shuffle')));
      await settleScreen(tester);
      final again = tester
          .widgetList<GeneratedBotAvatar>(find.byType(GeneratedBotAvatar))
          .map((g) => g.seed)
          .whereType<String>()
          .toList();
      expect(again.first, choices[2]);
      expect(again.skip(1), isNot(contains(choices[3])));
    });

    testWidgets('Choose photo frames, uploads and sets it; Remove takes it '
        'back', (tester) async {
      final companion = await pump(tester);
      await open(tester, 'bot-picture');
      await tester.tap(find.byKey(const ValueKey('picture-choose-photo')));
      await settleScreen(tester);
      expect(find.text('Frame the picture'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('crop-use')));
      await settleScreen(tester);

      // An 800 x 600 photo, untouched: the middle 600 px square.
      final crop = processor.cropped!;
      expect(
        [crop.left, crop.top, crop.width, crop.height],
        [
          closeTo(100, 0.01),
          closeTo(0, 0.01),
          closeTo(600, 0.01),
          closeTo(600, 0.01),
        ],
      );
      final upload = companion.sent('POST /bots/scout/images').single;
      expect(upload.data, [0xFF, 0xD8, 0xFF, 1]);
      expect(upload.contentType, 'application/octet-stream');
      expect(lastPut(companion), {
        'avatar': {'kind': 'photo', 'seed': 'scout', 'imageId': imageB},
      });
      expect(find.byType(PhotoAvatar), findsWidgets);

      await tester.tap(find.byKey(const ValueKey('picture-remove-photo')));
      await settleScreen(tester);
      expect(lastPut(companion), {
        'avatar': {'kind': 'generated', 'seed': 'scout'},
      });
    });

    testWidgets('backing out of the photo picker changes nothing', (
      tester,
    ) async {
      final companion = await pump(tester);
      await open(tester, 'bot-picture');
      await tester.tap(find.byKey(const ValueKey('picture-choose-photo')));
      await settleScreen(tester);
      await tester.tap(find.byType(CloseButton));
      await settleScreen(tester);
      expect(companion.sent('POST /bots/scout/images'), isEmpty);
      expect(companion.sent('PUT /bots/scout/appearance'), isEmpty);
    });

    testWidgets('a file that is no image is said so', (tester) async {
      final companion = await pump(tester, photo: Uint8List(0));
      await open(tester, 'bot-picture');
      await tester.tap(find.byKey(const ValueKey('picture-choose-photo')));
      await settleScreen(tester);
      expect(
        find.text('That file is not a photo the app can use.'),
        findsOneWidget,
      );
      expect(companion.sent('POST /bots/scout/images'), isEmpty);
    });

    testWidgets('a drawn background is previewed, then saved', (tester) async {
      final companion = await pump(tester);
      expect(find.text('None'), findsOneWidget);
      await open(tester, 'bot-background');
      expect(find.text("Scout's background"), findsOneWidget);
      expect(find.byKey(const ValueKey('background-inherit')), findsNothing);

      await tester.tap(find.byKey(const ValueKey('background-ember')));
      await settleScreen(tester);
      // The preview shows it with a sample reply on a backing.
      expect(find.byKey(const ValueKey('backdrop-bubble')), findsWidgets);
      expect(companion.sent('PUT /bots/scout/appearance'), isEmpty);

      await tester.tap(find.byKey(const ValueKey('background-save')));
      await settleScreen(tester);
      expect(lastPut(companion), {
        'background': {'kind': 'preset', 'preset': 'ember'},
      });
      expect(find.text('Ember'), findsOneWidget);
    });

    testWidgets('a photo background is shrunk, uploaded, dimmed and saved', (
      tester,
    ) async {
      final companion = await pump(tester);
      await open(tester, 'bot-background');
      final tile = find.byKey(const ValueKey('background-photo'));
      await tester.ensureVisible(tile);
      await tester.pump();
      await tester.tap(tile);
      await settleScreen(tester);
      expect(processor.backgrounds, 1);
      expect(companion.sent('POST /bots/scout/images'), hasLength(1));
      await settleScreen(tester);

      final dim = find.descendant(
        of: find.byKey(const ValueKey('background-dim')),
        matching: find.byType(Slider),
      );
      await tester.ensureVisible(dim);
      await tester.pump();
      await tester.tap(dim);
      await settleScreen(tester);

      final save = find.byKey(const ValueKey('background-save'));
      await tester.ensureVisible(save);
      await tester.pump();
      await tester.tap(save);
      await settleScreen(tester);
      final sent = lastPut(companion)['background']! as Map<String, Object?>;
      expect(sent['kind'], 'photo');
      expect(sent['imageId'], imageB);
      expect(sent['dim'] as num, closeTo(0.45, 0.05));
      expect(sent['blur'], 0);
    });
  });
}
