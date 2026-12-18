import 'dart:math' as math;
import 'dart:typed_data';

import 'package:design_system/design_system.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../l10n/gen/app_localizations.dart';
import '../application/photo_tools.dart';

/// Opens [CropScreen] on [photo]; pops the cropped [pictureSide] px JPEG,
/// or null when the user backs out.
Future<Uint8List?> cropPicture(BuildContext context, PreparedPhoto photo) =>
    Navigator.of(context).push(
      MaterialPageRoute<Uint8List>(
        fullscreenDialog: true,
        builder: (_) => CropScreen(photo: photo),
      ),
    );

/// Frame a photo for a bot's picture: drag and pinch it under a
/// window the shape of a bot's picture, then "Use photo".
class CropScreen extends ConsumerStatefulWidget {
  const CropScreen({super.key, required this.photo});

  final PreparedPhoto photo;

  @override
  ConsumerState<CropScreen> createState() => _CropScreenState();
}

class _CropScreenState extends ConsumerState<CropScreen> {
  final _transform = TransformationController();
  double? _viewport;
  var _busy = false;

  @override
  void dispose() {
    _transform.dispose();
    super.dispose();
  }

  /// The photo laid out to cover the [side] square, centred.
  Size _cover(double side) {
    final s = widget.photo.size;
    final k = side / math.min(s.width, s.height);
    return Size(s.width * k, s.height * k);
  }

  void _centre(double side) {
    if (_viewport == side) return;
    _viewport = side;
    final c = _cover(side);
    _transform.value = Matrix4.translationValues(
      -(c.width - side) / 2,
      -(c.height - side) / 2,
      0,
    );
  }

  Future<void> _use() async {
    final side = _viewport;
    if (side == null) return;
    setState(() => _busy = true);
    final crop = visibleSquare(
      image: widget.photo.size,
      viewport: side,
      transform: _transform.value,
    );
    final out = await ref
        .read(photoProcessorProvider)
        .picture(widget.photo.bytes, crop);
    if (mounted) Navigator.pop(context, out);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final p = DsPalette.of(context);
    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.appearanceCropTitle),
        actions: [
          TextButton(
            key: const ValueKey('crop-use'),
            onPressed: _busy ? null : _use,
            child: Text(l10n.appearanceCropUse),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: LayoutBuilder(
                builder: (context, box) {
                  final side = math.min(box.maxWidth, box.maxHeight) - 32;
                  _centre(side);
                  final cover = _cover(side);
                  return Center(
                    child: SizedBox.square(
                      dimension: side,
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          ClipRect(
                            child: InteractiveViewer(
                              transformationController: _transform,
                              constrained: false,
                              minScale: 1,
                              maxScale: 6,
                              child: Image.memory(
                                widget.photo.bytes,
                                width: cover.width,
                                height: cover.height,
                                fit: BoxFit.fill,
                                gaplessPlayback: true,
                              ),
                            ),
                          ),
                          IgnorePointer(
                            child: CustomPaint(
                              painter: _RoundWindow(
                                p.background.withValues(alpha: 0.6),
                                p.text,
                              ),
                            ),
                          ),
                          if (_busy)
                            const Center(child: CircularProgressIndicator()),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 16),
              child: Text(
                l10n.appearanceCropHint,
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 13, color: p.textMuted),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Shades all but the part the picture keeps.
class _RoundWindow extends CustomPainter {
  _RoundWindow(this.shade, this.ring);

  final Color shade;
  final Color ring;

  @override
  void paint(Canvas canvas, Size size) {
    final box = Offset.zero & size;
    // The shape bot pictures are shown in.
    final circle = Path()
      ..addRRect(
        RRect.fromRectAndRadius(
          box.deflate(1),
          Radius.circular(DsRadius.face * size.width / 44),
        ),
      );
    canvas.drawPath(
      Path.combine(PathOperation.difference, Path()..addRect(box), circle),
      Paint()..color = shade,
    );
    canvas.drawPath(
      circle,
      Paint()
        ..color = ring
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5,
    );
  }

  @override
  bool shouldRepaint(_RoundWindow old) =>
      old.shade != shade || old.ring != ring;
}
