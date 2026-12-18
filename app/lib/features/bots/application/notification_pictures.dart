import 'dart:async';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:companion_api/companion_api.dart' as api;
import 'package:design_system/design_system.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../data/background/bot_pictures.dart';
import '../../../data/background/local_notifier.dart' show notificationIdFor;
import '../../../data/remote/providers.dart';
import '../../shared/bot_avatar.dart' show legacyFaceOf;
import 'appearance_providers.dart';
import 'bots_providers.dart';

/// How wide a notification picture is drawn, in pixels.
const botPictureSize = 192;

/// Bump when the drawing changes, so every cached picture is drawn again.
const _drawingVersion = 1;

/// A key that changes whenever what [bot]'s picture looks like does.
String botPictureKey(api.Bot bot) {
  final a = bot.appearance?.avatar;
  final look = [
    _drawingVersion,
    botPictureSize,
    bot.color,
    bot.avatar ?? '',
    bot.appearance == null ? '-' : '+',
    a?.seed ?? '',
    photoIdOf(bot) ?? '',
  ].join('|');
  return notificationIdFor(look).toRadixString(16);
}

/// The photo [bot] uses as its picture, or null for a generated one.
String? photoIdOf(api.Bot bot) {
  final a = bot.appearance?.avatar;
  return a?.kind == api.BotAvatarKind.photo ? a?.imageId : null;
}

/// Draws [bot]'s picture as a round PNG [size] pixels wide: [photo] (image
/// bytes) when given, else its generated picture, as [BotAvatar] does.
Future<Uint8List?> renderBotPicture(
  api.Bot bot, {
  Uint8List? photo,
  int size = botPictureSize,
}) async {
  final s = size.toDouble();
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder, Rect.fromLTWH(0, 0, s, s));
  canvas.clipPath(Path()..addOval(Rect.fromLTWH(0, 0, s, s)));
  if (photo != null) {
    final codec = await ui.instantiateImageCodec(photo);
    final image = (await codec.getNextFrame()).image;
    codec.dispose();
    // Cover: the middle square of the photo.
    final w = image.width.toDouble();
    final h = image.height.toDouble();
    final side = w < h ? w : h;
    canvas.drawImageRect(
      image,
      Rect.fromLTWH((w - side) / 2, (h - side) / 2, side, side),
      Rect.fromLTWH(0, 0, s, s),
      Paint()..filterQuality = FilterQuality.medium,
    );
    image.dispose();
  } else {
    final color = dsParseHex(bot.color) ?? DsBotColors.yellow;
    final seed = avatarSeedOf(bot);
    // Drawn larger than the circle, so the round crop shows no corners.
    const bleed = 0.12;
    canvas.translate(-s * bleed, -s * bleed);
    dsPaintGeneratedAvatar(
      canvas,
      Size.square(s * (1 + 2 * bleed)),
      color,
      DsAvatarSpec.fromSeed(seed, base: color, face: legacyFaceOf(bot, seed)),
    );
  }
  final picture = recorder.endRecording();
  final image = await picture.toImage(size, size);
  picture.dispose();
  try {
    final png = await image.toByteData(format: ui.ImageByteFormat.png);
    return png?.buffer.asUint8List();
  } finally {
    image.dispose();
  }
}

/// Where notification pictures are kept. Overridden in tests.
final botPictureCacheProvider = FutureProvider<BotPictureCache>(
  (ref) => BotPictureCache.open(),
);

/// Draws every bot's picture for notifications whenever the app has the
/// bot list (start, a bot made or edited, `appearance.changed` from another
/// phone), and drops pictures that are out of date. The app watches this
/// at its root.
final botPictureSyncProvider = Provider<void>((ref) {
  if (ref.watch(serverUrlProvider).value == null) return;
  var running = Future<void>.value();
  List<api.Bot>? latest;

  Future<void> run(List<api.Bot> bots) async {
    final cache = await ref.read(botPictureCacheProvider.future);
    final byId = {for (final b in bots) b.id: b};
    await cache.sync({for (final b in bots) b.id: botPictureKey(b)}, (
      id,
    ) async {
      final bot = byId[id]!;
      final photoId = photoIdOf(bot);
      final photo = photoId == null
          ? null
          : await ref.read(
              botImageProvider((botId: id, imageId: photoId)).future,
            );
      return renderBotPicture(bot, photo: photo);
    });
  }

  ref.listen(allBotsProvider, (_, next) {
    final bots = next.value;
    if (bots == null || next.isLoading) return;
    latest = bots;
    // One at a time, and only the newest list once the last one is done.
    running = running.then((_) async {
      final now = latest;
      if (now == null) return;
      latest = null;
      try {
        await run(now);
      } on Object {
        // No pictures this time: notifications show without them.
      }
    });
  }, fireImmediately: true);
});
