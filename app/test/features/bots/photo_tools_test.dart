import 'dart:typed_data';

import 'package:botbotbot/features/bots/application/photo_tools.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;

Uint8List jpeg(int w, int h) => img.encodeJpg(
  img.Image(width: w, height: h)..clear(img.ColorRgb8(200, 80, 40)),
);

void main() {
  group('visibleSquare', () {
    const photo = Size(2000, 1000);

    test('centred and not zoomed: the middle square of the short side', () {
      // Covering a 300 px square, the 2000 x 1000 photo is laid out at
      // 600 x 300, and centred by moving it 150 px left.
      final r = visibleSquare(
        image: photo,
        viewport: 300,
        transform: Matrix4.translationValues(-150, 0, 0),
      );
      expect(r, const Rect.fromLTWH(500, 0, 1000, 1000));
    });

    test('zoomed in twice at the top left: a quarter of the side', () {
      final r = visibleSquare(
        image: photo,
        viewport: 300,
        transform: Matrix4.diagonal3Values(2, 2, 1),
      );
      expect(r, const Rect.fromLTWH(0, 0, 500, 500));
    });

    test('never runs past the photo', () {
      final r = visibleSquare(
        image: photo,
        viewport: 300,
        transform: Matrix4.translationValues(-5000, 400, 0),
      );
      expect(r.left, 1000);
      expect(r.top, 0);
      expect(r.width, 1000);
    });
  });

  group('the isolate processor', () {
    const processor = IsolatePhotoProcessor();

    test('prepare keeps a small photo and reads its size', () async {
      final p = await processor.prepare(jpeg(640, 480));
      expect(p!.size, const Size(640, 480));
    });

    test('prepare shrinks a big photo and refuses what is no image', () async {
      final p = await processor.prepare(jpeg(4000, 1000));
      expect(p!.size, const Size(2048, 512));
      expect(await processor.prepare(Uint8List.fromList([1, 2, 3])), isNull);
    });

    test('picture crops a square and shrinks it to 512 px', () async {
      final out = await processor.picture(
        jpeg(1600, 1200),
        const Rect.fromLTWH(100, 100, 1000, 1000),
      );
      final decoded = img.decodeJpg(out)!;
      expect((decoded.width, decoded.height), (pictureSide, pictureSide));
    });

    test('picture keeps a small crop as it is', () async {
      final out = await processor.picture(
        jpeg(300, 300),
        const Rect.fromLTWH(0, 0, 300, 300),
      );
      expect(img.decodeJpg(out)!.width, 300);
    });

    test('background fits the long side to 1600 px', () async {
      final out = await processor.background(jpeg(1000, 2400));
      final decoded = img.decodeJpg(out)!;
      expect(decoded.height, backgroundSide);
      expect(decoded.width, closeTo(667, 1));
    });
  });
}
