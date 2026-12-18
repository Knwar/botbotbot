import 'dart:ui' show ImageFilter;

import 'package:companion_api/companion_api.dart' as api;
import 'package:design_system/design_system.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../bots/application/appearance_providers.dart';

/// The least a photo background is faded into the screen colour, so text
/// stays readable whatever the photo; `dim` adds to it.
const minPhotoFade = 0.45;

/// How far a photo is faded into the screen colour for [dim] (0 to 0.9).
double photoFade(num? dim) =>
    (minPhotoFade + (dim ?? 0).clamp(0, 0.9) * (1 - minPhotoFade)).toDouble();

/// A conversation over its [background] (none, a drawn preset, or a photo
/// faded and blurred). Bot replies, which have no bubble, get one while a
/// background shows ([ChatBackdropScope]).
class ChatBackdrop extends StatelessWidget {
  const ChatBackdrop({
    super.key,
    required this.botId,
    required this.background,
    required this.child,
  });

  final String botId;
  final api.ChatBackground? background;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final b = background;
    final Widget? layer = switch (b?.kind) {
      api.ChatBackgroundKind.preset => switch (DsBackdrop.byId(b!.preset)) {
        final preset? => DsBackdropView(backdrop: preset),
        null => null,
      },
      api.ChatBackgroundKind.photo when b!.imageId != null => PhotoBackdrop(
        botId: botId,
        imageId: b.imageId!,
        dim: b.dim ?? 0.3,
        blur: b.blur ?? 0,
      ),
      _ => null,
    };
    if (layer == null) return child;
    return Stack(
      fit: StackFit.expand,
      children: [
        Positioned.fill(child: layer),
        ChatBackdropScope(child: child),
      ],
    );
  }
}

/// A photo as a background: covering the box, blurred by [blur] (0 to 1)
/// and faded into the screen colour by [photoFade] of [dim]. The screen
/// colour shows while it loads.
class PhotoBackdrop extends ConsumerWidget {
  const PhotoBackdrop({
    super.key,
    required this.botId,
    required this.imageId,
    required this.dim,
    required this.blur,
  });

  final String botId;
  final String imageId;
  final num dim;
  final num blur;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = DsPalette.of(context);
    final bytes = ref
        .watch(botImageProvider((botId: botId, imageId: imageId)))
        .value;
    if (bytes == null) return ColoredBox(color: p.background);
    final sigma = blur.toDouble().clamp(0.0, 1.0) * 24;
    Widget photo = Image.memory(
      bytes,
      fit: BoxFit.cover,
      gaplessPlayback: true,
      width: double.infinity,
      height: double.infinity,
    );
    if (sigma > 0) {
      photo = ImageFiltered(
        imageFilter: ImageFilter.blur(
          sigmaX: sigma,
          sigmaY: sigma,
          tileMode: TileMode.clamp,
        ),
        child: photo,
      );
    }
    return ExcludeSemantics(
      child: Stack(
        fit: StackFit.expand,
        children: [
          ClipRect(child: photo),
          ColoredBox(color: p.background.withValues(alpha: photoFade(dim))),
        ],
      ),
    );
  }
}

/// Tells the messages under it that a background shows behind them.
class ChatBackdropScope extends InheritedWidget {
  const ChatBackdropScope({super.key, required super.child});

  /// Whether a background shows behind [context].
  static bool of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<ChatBackdropScope>() != null;

  @override
  bool updateShouldNotify(ChatBackdropScope oldWidget) => false;
}

/// A bot reply's backing over a background: the screen colour, mostly
/// opaque, so its text reads as on the plain screen.
class BackdropBubble extends StatelessWidget {
  const BackdropBubble({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (!ChatBackdropScope.of(context)) return child;
    final p = DsPalette.of(context);
    return DecoratedBox(
      key: const ValueKey('backdrop-bubble'),
      decoration: BoxDecoration(
        color: p.background.withValues(alpha: 0.88),
        borderRadius: BorderRadius.circular(DsRadius.bubble),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        child: child,
      ),
    );
  }
}
