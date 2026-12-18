import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'theme.dart';
import 'tokens.dart';

/// The conversation backgrounds the app draws (no image needed). Each is
/// mostly the screen's own colour, so text and bubbles keep their contrast,
/// and follows light and dark. Stored on the companion by [id].
enum DsBackdrop {
  dusk(Color(0xFF6B5BD6), Color(0xFF2F7FD8)),
  ocean(Color(0xFF2F7FD8), Color(0xFF1FA39A)),
  meadow(Color(0xFF3FA764), Color(0xFFC9B83A)),
  ember(Color(0xFFE0703A), Color(0xFFD2507A)),
  dots(null, null),
  grid(null, null),
  waves(null, null),
  diagonal(null, null);

  const DsBackdrop(this.from, this.to);

  /// A gradient's two hues; null for the patterns.
  final Color? from;
  final Color? to;

  String get id => name;

  bool get isGradient => from != null;

  /// The backdrop [id] names; null when none does.
  static DsBackdrop? byId(String? id) {
    for (final b in values) {
      if (b.id == id) return b;
    }
    return null;
  }
}

/// Paints [backdrop] in the current palette, filling its box.
class DsBackdropView extends StatelessWidget {
  const DsBackdropView({super.key, required this.backdrop});

  final DsBackdrop backdrop;

  @override
  Widget build(BuildContext context) {
    final p = DsPalette.of(context);
    return ExcludeSemantics(
      child: CustomPaint(
        painter: _BackdropPainter(backdrop, p),
        child: const SizedBox.expand(),
      ),
    );
  }
}

class _BackdropPainter extends CustomPainter {
  _BackdropPainter(this.backdrop, this.p);

  final DsBackdrop backdrop;
  final DsPaletteData p;

  @override
  void paint(Canvas canvas, Size size) {
    final box = Offset.zero & size;
    final dark = p.isDark;
    if (backdrop.isGradient) {
      // A wash of the hues over the screen colour, never strong enough to
      // compete with the text.
      final t = dark ? 0.2 : 0.16;
      canvas.drawRect(
        box,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Color.lerp(p.background, backdrop.from, t)!,
              Color.lerp(p.background, backdrop.to, t)!,
            ],
          ).createShader(box),
      );
      return;
    }
    canvas.drawRect(
      box,
      Paint()..color = Color.lerp(p.background, p.accent, 0.04)!,
    );
    final motif = p.text.withValues(alpha: dark ? 0.07 : 0.08);
    final fill = Paint()..color = motif;
    final line = Paint()
      ..color = motif
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;
    switch (backdrop) {
      case DsBackdrop.dots:
        for (var y = 12.0; y < size.height; y += 24) {
          for (var x = 12.0; x < size.width; x += 24) {
            canvas.drawCircle(Offset(x, y), 1.8, fill);
          }
        }
      case DsBackdrop.grid:
        for (var x = 0.0; x < size.width; x += 32) {
          canvas.drawLine(Offset(x, 0), Offset(x, size.height), line);
        }
        for (var y = 0.0; y < size.height; y += 32) {
          canvas.drawLine(Offset(0, y), Offset(size.width, y), line);
        }
      case DsBackdrop.waves:
        for (var y = 20.0; y < size.height + 20; y += 28) {
          final path = Path()..moveTo(0, y);
          for (var x = 0.0; x < size.width; x += 4) {
            path.lineTo(x, y + 5 * math.sin(x / 18));
          }
          canvas.drawPath(path, line);
        }
      case DsBackdrop.diagonal:
        final h = size.height;
        for (var d = -h; d < size.width; d += 22) {
          canvas.drawLine(Offset(d, h), Offset(d + h, 0), line);
        }
      default:
        return;
    }
  }

  @override
  bool shouldRepaint(_BackdropPainter old) =>
      old.backdrop != backdrop || old.p != p;
}
