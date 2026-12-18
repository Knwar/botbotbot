import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:botbotbot/data/background/bot_pictures.dart';
import 'package:botbotbot/data/remote/management.dart';
import 'package:botbotbot/data/remote/providers.dart';
import 'package:botbotbot/features/bots/application/bots_providers.dart';
import 'package:botbotbot/features/bots/application/notification_pictures.dart';
import 'package:companion_api/companion_api.dart' as api;
import 'package:dio/dio.dart' show Headers, ResponseBody;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../control/control_support.dart';

api.Bot bot(
  String id, {
  String color = '#E6D04A',
  String? seed,
  String? photo,
}) => api.Bot.fromJson({
  ...botJson(id, id, color: color),
  if (seed != null || photo != null)
    'appearance': {
      'avatar': {
        'kind': photo == null ? 'generated' : 'photo',
        'seed': seed ?? id,
        'imageId': ?photo,
      },
      'background': {'kind': 'none'},
      'chats': <Object>[],
    },
});

/// A real PNG [w]×[h] in one colour.
Future<Uint8List> png(int w, int h) async {
  final r = ui.PictureRecorder();
  ui.Canvas(r).drawColor(const ui.Color(0xFF3366FF), ui.BlendMode.src);
  final img = await r.endRecording().toImage(w, h);
  final b = await img.toByteData(format: ui.ImageByteFormat.png);
  return b!.buffer.asUint8List();
}

(int, int) pngSize(Uint8List b) {
  expect(b.sublist(1, 4), 'PNG'.codeUnits);
  final d = ByteData.sublistView(b);
  return (d.getUint32(16), d.getUint32(20));
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Directory dir;
  late BotPictureCache cache;

  setUp(() {
    dir = Directory.systemTemp.createTempSync('bot_pictures');
    cache = BotPictureCache(dir);
  });
  tearDown(() => dir.deleteSync(recursive: true));

  List<String> files() =>
      [for (final f in dir.listSync()) f.uri.pathSegments.last]..sort();

  group('the picture cache', () {
    test('draws each bot once and finds it by id', () async {
      final drawn = <String>[];
      Future<Uint8List> render(String id) async {
        drawn.add(id);
        return Uint8List.fromList(id.codeUnits);
      }

      expect(await cache.sync({'a': 'k1', 'b': 'k1'}, render), ['a', 'b']);
      expect(File(cache.pathFor('a')!).readAsStringSync(), 'a');
      expect(cache.pathFor('b'), isNotNull);
      expect(cache.pathFor('c'), isNull);

      // Nothing changed: nothing drawn again.
      drawn.clear();
      expect(await cache.sync({'a': 'k1', 'b': 'k1'}, render), isEmpty);
      expect(drawn, isEmpty);
    });

    test('a new look is drawn again and the old picture deleted', () async {
      await cache.sync({'a': 'k1'}, (_) async => Uint8List.fromList([1]));
      final old = cache.pathFor('a')!;

      await cache.sync({'a': 'k2'}, (_) async => Uint8List.fromList([2]));
      final now = cache.pathFor('a')!;
      expect(now, isNot(old));
      expect(File(old).existsSync(), isFalse);
      expect(File(now).readAsBytesSync(), [2]);
    });

    test('a bot that is gone loses its picture', () async {
      await cache.sync({
        'a': 'k',
        'b': 'k',
      }, (_) async => Uint8List.fromList([1]));
      await cache.sync({'a': 'k'}, (_) async => Uint8List.fromList([1]));

      expect(cache.pathFor('b'), isNull);
      expect(files(), [BotPictureCache.fileName('a', 'k'), 'index.json']);
    });

    test('a picture that cannot be drawn is left out, not fatal', () async {
      await cache.sync({'a': 'k', 'b': 'k', 'c': 'k'}, (id) async {
        if (id == 'a') throw StateError('no photo');
        if (id == 'b') return null;
        return Uint8List.fromList([1]);
      });
      expect(cache.pathFor('a'), isNull);
      expect(cache.pathFor('b'), isNull);
      expect(cache.pathFor('c'), isNotNull);
    });

    test('a deleted file or a broken index means no picture', () async {
      await cache.sync({'a': 'k'}, (_) async => Uint8List.fromList([1]));
      File(cache.pathFor('a')!).deleteSync();
      expect(cache.pathFor('a'), isNull);

      File('${dir.path}/index.json').writeAsStringSync('{not json');
      expect(cache.pathFor('a'), isNull);
      // And the next sync repairs it.
      await cache.sync({'a': 'k'}, (_) async => Uint8List.fromList([1]));
      expect(cache.pathFor('a'), isNotNull);
    });

    test('the index holds only bot ids and file names', () async {
      await cache.sync({'a': 'k'}, (_) async => Uint8List.fromList([1]));
      expect(
        File('${dir.path}/index.json').readAsStringSync(),
        '{"a":"${BotPictureCache.fileName('a', 'k')}"}',
      );
    });
  });

  group('drawing', () {
    test('the key changes with the look, and only then', () {
      final k = botPictureKey(bot('a'));
      expect(botPictureKey(bot('a')), k);
      expect(botPictureKey(bot('a', color: '#7FB2F0')), isNot(k));
      expect(botPictureKey(bot('a', seed: 'ff00aa')), isNot(k));
      expect(
        botPictureKey(bot('a', photo: 'img1')),
        isNot(botPictureKey(bot('a', photo: 'img2'))),
      );
    });

    testWidgets('a generated picture becomes a round PNG', (tester) async {
      final out = await tester.runAsync(() => renderBotPicture(bot('a')));
      expect(pngSize(out!), (botPictureSize, botPictureSize));
      final img = await tester.runAsync(() async {
        final codec = await ui.instantiateImageCodec(out);
        final frame = await codec.getNextFrame();
        final data = await frame.image.toByteData();
        return (data!, frame.image.width);
      });
      final (data, w) = img!;
      int alpha(int x, int y) => data.getUint8((y * w + x) * 4 + 3);
      // Round: the corners are clear, the middle is not.
      expect(alpha(0, 0), 0);
      expect(alpha(w - 1, w - 1), 0);
      expect(alpha(w ~/ 2, w ~/ 2), 255);
    });

    testWidgets('a photo is cropped square', (tester) async {
      final out = await tester.runAsync(() async {
        return renderBotPicture(
          bot('a', photo: 'img'),
          photo: await png(300, 120),
          size: 64,
        );
      });
      expect(pngSize(out!), (64, 64));
    });
  });

  group('keeping pictures up to date', () {
    test('draws every bot when the list arrives, again on a change', () async {
      var bots = [botJson('default', 'Hermes'), botJson('scout', 'Scout')];
      final photo = await png(40, 40);
      final c = FakeCompanion({
        'GET /bots': (_) => bots,
        'GET /bots/scout/images/img1': (_) => ResponseBody.fromBytes(
          photo,
          200,
          headers: {
            Headers.contentTypeHeader: ['image/png'],
          },
        ),
      });
      final container = ProviderContainer(
        overrides: [
          apiClientProvider.overrideWithValue(c.client),
          serverUrlProvider.overrideWith(() => FixedUrl('https://m1.test')),
          botPictureCacheProvider.overrideWith((ref) async => cache),
        ],
      );
      addTearDown(container.dispose);

      Future<void> settle() async {
        for (var i = 0; i < 20; i++) {
          await Future<void>.delayed(const Duration(milliseconds: 20));
        }
      }

      await container.read(serverUrlProvider.future);
      container.listen(botPictureSyncProvider, (_, _) {});
      await settle();
      final first = cache.pathFor('scout');
      expect(cache.pathFor('default'), isNotNull);
      expect(first, isNotNull);

      bots = [
        botJson('default', 'Hermes'),
        {
          ...botJson('scout', 'Scout'),
          'appearance': {
            'avatar': {'kind': 'photo', 'seed': 'scout', 'imageId': 'img1'},
            'background': {'kind': 'none'},
            'chats': <Object>[],
          },
        },
      ];
      container.invalidate(allBotsProvider);
      await settle();
      final second = cache.pathFor('scout');
      expect(second, isNotNull);
      expect(second, isNot(first));
      expect(File(first!).existsSync(), isFalse);
      expect(c.callsTo('GET /bots/scout/images/img1'), hasLength(1));
    });
  });
}
