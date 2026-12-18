import 'dart:math' as math;

import 'package:flutter/foundation.dart' show listEquals;
import 'package:material_ui/material_ui.dart';

import 'theme.dart';
import 'tokens.dart';

/// The mouths a bot's face can have. Eyes are always two dots; the mouth is
/// what tells faces apart. Stored on the companion as `face:<name>`.
enum DsFace {
  smile,
  flat,
  short,
  zigzag,
  oh,
  smirk,
  grin,
  wave;

  /// The `avatar` value the companion keeps for this face.
  String get avatar => 'face:$name';

  /// The face an `avatar` value names; null when it names none.
  static DsFace? fromAvatar(String? avatar) {
    if (avatar == null || !avatar.startsWith('face:')) return null;
    final name = avatar.substring(5);
    for (final f in values) {
      if (f.name == name) return f;
    }
    return null;
  }

  /// A stable face for a bot that never chose one.
  static DsFace forId(String id) {
    var h = 0;
    for (final c in id.codeUnits) {
      h = (h * 31 + c) & 0x7fffffff;
    }
    return values[h % values.length];
  }

  /// Any face but [current], for "Shuffle face".
  static DsFace shuffle(DsFace current, [math.Random? random]) {
    final r = random ?? math.Random();
    final others = values.where((f) => f != current).toList();
    return others[r.nextInt(others.length)];
  }
}

/// Parses `#RRGGBB`; null when it is not one.
Color? dsParseHex(String? hex) {
  if (hex == null) return null;
  final m = RegExp(r'^#([0-9A-Fa-f]{6})$').firstMatch(hex);
  if (m == null) return null;
  return Color(0xFF000000 | int.parse(m.group(1)!, radix: 16));
}

/// `#RRGGBB` of [color].
String dsHex(Color color) {
  final v = color.toARGB32() & 0xFFFFFF;
  return '#${v.toRadixString(16).padLeft(6, '0').toUpperCase()}';
}

/// A bot's face: its colour as a rounded square, two eyes and a mouth.
/// Decorative: the bot's name is always shown next to it.
class BotFace extends StatelessWidget {
  const BotFace({
    super.key,
    required this.color,
    required this.face,
    this.size = 44,
  });

  final Color color;
  final DsFace face;
  final double size;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: SizedBox.square(
      dimension: size,
      child: CustomPaint(painter: _FacePainter(color, face)),
    ),
  );
}

class _FacePainter extends CustomPainter {
  _FacePainter(this.color, this.face);

  final Color color;
  final DsFace face;

  @override
  void paint(Canvas canvas, Size size) {
    // Drawn on a 44-unit grid, like the design.
    final k = size.width / 44;
    canvas.scale(k);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(0, 0, 44, 44),
        const Radius.circular(DsRadius.face),
      ),
      Paint()..color = color,
    );
    dsPaintFeatures(canvas, face);
  }

  @override
  bool shouldRepaint(_FacePainter old) =>
      old.color != color || old.face != face;
}

/// A face's eyes and mouth in [DsBotColors.ink], on a 44-unit grid (scale the
/// canvas first). Shared by [BotFace] and the generated pictures.
void dsPaintFeatures(Canvas canvas, DsFace face) {
  final ink = Paint()..color = DsBotColors.ink;
  canvas.drawCircle(const Offset(16, 20), 3, ink);
  canvas.drawCircle(const Offset(28, 20), 3, ink);
  final stroke = Paint()
    ..color = DsBotColors.ink
    ..style = PaintingStyle.stroke
    ..strokeWidth = 2.5
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round;
  final path = Path();
  switch (face) {
    case DsFace.smile:
      path
        ..moveTo(16, 28)
        ..quadraticBezierTo(22, 33, 28, 28);
    case DsFace.flat:
      path
        ..moveTo(17, 29)
        ..lineTo(27, 29);
    case DsFace.short:
      path
        ..moveTo(19, 29)
        ..lineTo(25, 29);
    case DsFace.zigzag:
      path
        ..moveTo(15, 29)
        ..lineTo(18.5, 27)
        ..lineTo(22, 29)
        ..lineTo(25.5, 27)
        ..lineTo(29, 29);
    case DsFace.oh:
      canvas.drawCircle(const Offset(22, 29), 2.5, stroke..strokeWidth = 2.2);
      return;
    case DsFace.smirk:
      path
        ..moveTo(17, 29)
        ..lineTo(24, 29)
        ..quadraticBezierTo(27, 29, 28, 26.5);
    case DsFace.grin:
      canvas.drawPath(
        Path()
          ..moveTo(16, 27)
          ..lineTo(28, 27)
          ..quadraticBezierTo(28, 33, 22, 33)
          ..quadraticBezierTo(16, 33, 16, 27)
          ..close(),
        ink,
      );
      return;
    case DsFace.wave:
      path
        ..moveTo(16, 29)
        ..quadraticBezierTo(19, 26, 22, 29)
        ..quadraticBezierTo(25, 32, 28, 29);
  }
  canvas.drawPath(path, stroke);
}

/// A room's avatar: up to three of its members' colours as dots.
class RoomFace extends StatelessWidget {
  const RoomFace({super.key, required this.colors, this.size = 44});

  final List<Color> colors;
  final double size;

  @override
  Widget build(BuildContext context) {
    final p = DsPalette.of(context);
    final dots = colors.take(3).toList();
    const spots = [Offset(15, 17), Offset(29, 17), Offset(22, 29)];
    return ExcludeSemantics(
      child: SizedBox.square(
        dimension: size,
        child: CustomPaint(painter: _RoomPainter(p.surfaceRaised, dots, spots)),
      ),
    );
  }
}

class _RoomPainter extends CustomPainter {
  _RoomPainter(this.ground, this.dots, this.spots);
  final Color ground;
  final List<Color> dots;
  final List<Offset> spots;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 44);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(0, 0, 44, 44),
        const Radius.circular(DsRadius.face),
      ),
      Paint()..color = ground,
    );
    for (var i = 0; i < dots.length; i++) {
      canvas.drawCircle(spots[i], 6, Paint()..color = dots[i]);
    }
  }

  @override
  bool shouldRepaint(_RoomPainter old) =>
      old.ground != ground || !listEquals(old.dots, dots);
}
