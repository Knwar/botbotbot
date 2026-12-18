import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'bot_face.dart';
import 'tokens.dart';

/// A 32-bit FNV-1a hash of [seed]'s UTF-16 code units: the same on every
/// platform, so a seed draws the same picture on every phone.
int dsSeedHash(String seed) {
  var h = 0x811c9dc5;
  for (final c in seed.codeUnits) {
    h ^= c;
    h = (h * 0x01000193) & 0xffffffff;
  }
  return h;
}

/// What a generated picture has on it behind the face.
enum DsAvatarPattern { plain, dots, stripes, rings, waves, grid, orb }

/// A generated bot picture, drawn from a seed: a two-colour gradient (the
/// bot's colour into a partner), a soft pattern and a face.
@immutable
class DsAvatarSpec {
  const DsAvatarSpec({
    required this.partner,
    required this.angle,
    required this.pattern,
    required this.face,
  });

  /// The pastels a gradient runs into: light enough for the face's ink.
  static const partners = [
    Color(0xFFE6D04A),
    Color(0xFF7FB2F0),
    Color(0xFFF0A04B),
    Color(0xFFB79CF2),
    Color(0xFF6FCF8E),
    Color(0xFFF2A0C4),
    Color(0xFF7DD8CF),
    Color(0xFFF2937E),
    Color(0xFFBFE07A),
    Color(0xFF9FD3F5),
  ];

  /// The picture [seed] draws for a bot of colour [base]; [face] overrides
  /// the mouth (a face the bot chose before pictures had seeds).
  factory DsAvatarSpec.fromSeed(String seed, {Color? base, DsFace? face}) {
    var x = dsSeedHash(seed) | 1;
    int next(int n) {
      // xorshift32: a few independent picks from one hash.
      x ^= (x << 13) & 0xffffffff;
      x ^= x >> 17;
      x ^= (x << 5) & 0xffffffff;
      return x % n;
    }

    var partner = partners[next(partners.length)];
    if (base != null && partner.toARGB32() == base.toARGB32()) {
      partner = partners[(partners.indexOf(partner) + 3) % partners.length];
    }
    return DsAvatarSpec(
      partner: partner,
      angle: next(4),
      pattern: DsAvatarPattern.values[next(DsAvatarPattern.values.length)],
      face: face ?? DsFace.values[next(DsFace.values.length)],
    );
  }

  /// A fresh seed for "Shuffle".
  static String randomSeed([math.Random? random]) {
    final r = random ?? math.Random();
    return [
      for (var i = 0; i < 6; i++)
        r.nextInt(256).toRadixString(16).padLeft(2, '0'),
    ].join();
  }

  final Color partner;

  /// Which way the gradient runs: 0 ↘, 1 ↙, 2 ↓, 3 →.
  final int angle;
  final DsAvatarPattern pattern;
  final DsFace face;

  @override
  bool operator ==(Object other) =>
      other is DsAvatarSpec &&
      other.partner == partner &&
      other.angle == angle &&
      other.pattern == pattern &&
      other.face == face;

  @override
  int get hashCode => Object.hash(partner, angle, pattern, face);
}

/// A bot's generated picture (decorative: its name is always shown with it).
class GeneratedAvatar extends StatelessWidget {
  const GeneratedAvatar({
    super.key,
    required this.color,
    required this.seed,
    this.face,
    this.size = 44,
  });

  /// The bot's colour: where the gradient starts.
  final Color color;
  final String seed;

  /// Overrides the seed's mouth.
  final DsFace? face;
  final double size;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: SizedBox.square(
      dimension: size,
      child: CustomPaint(
        painter: _AvatarPainter(
          color,
          DsAvatarSpec.fromSeed(seed, base: color, face: face),
        ),
      ),
    ),
  );
}

/// A photo as a bot's picture, in the same rounded square.
class PhotoAvatar extends StatelessWidget {
  const PhotoAvatar({super.key, required this.image, this.size = 44});

  final ImageProvider image;
  final double size;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: ClipRRect(
      borderRadius: BorderRadius.circular(DsRadius.face * size / 44),
      child: Image(
        image: image,
        width: size,
        height: size,
        fit: BoxFit.cover,
        gaplessPlayback: true,
        filterQuality: FilterQuality.medium,
      ),
    ),
  );
}

/// Paints the generated picture [spec] draws for a bot of colour [color],
/// [size] wide, on [canvas] (what [GeneratedAvatar] shows; also drawn off
/// screen, for notification pictures).
void dsPaintGeneratedAvatar(
  Canvas canvas,
  Size size,
  Color color,
  DsAvatarSpec spec,
) => _AvatarPainter(color, spec).paint(canvas, size);

class _AvatarPainter extends CustomPainter {
  _AvatarPainter(this.color, this.spec);

  final Color color;
  final DsAvatarSpec spec;

  static const _ink = Color(0x24111312);
  static const _light = Color(0x40FFFFFF);

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    _paint(canvas, size);
    canvas.restore();
  }

  void _paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 44);
    const box = Rect.fromLTWH(0, 0, 44, 44);
    final shape = RRect.fromRectAndRadius(
      box,
      const Radius.circular(DsRadius.face),
    );
    canvas.save();
    canvas.clipRRect(shape);
    final (from, to) = switch (spec.angle) {
      0 => (Alignment.topLeft, Alignment.bottomRight),
      1 => (Alignment.topRight, Alignment.bottomLeft),
      2 => (Alignment.topCenter, Alignment.bottomCenter),
      _ => (Alignment.centerLeft, Alignment.centerRight),
    };
    canvas.drawRect(
      box,
      Paint()
        ..shader = LinearGradient(
          begin: from,
          end: to,
          colors: [color, spec.partner],
        ).createShader(box),
    );
    _pattern(canvas);
    canvas.restore();
    dsPaintFeatures(canvas, spec.face);
  }

  void _pattern(Canvas canvas) {
    final fill = Paint()..color = _ink;
    final line = Paint()
      ..color = _ink
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.5
      ..strokeCap = StrokeCap.round;
    switch (spec.pattern) {
      case DsAvatarPattern.plain:
        return;
      case DsAvatarPattern.dots:
        for (var y = 5.0; y < 44; y += 9) {
          for (var x = 5.0; x < 44; x += 9) {
            canvas.drawCircle(Offset(x, y), 1.6, fill);
          }
        }
      case DsAvatarPattern.stripes:
        for (var d = -44.0; d < 44; d += 9) {
          canvas.drawLine(Offset(d, 44), Offset(d + 44, 0), line);
        }
      case DsAvatarPattern.rings:
        for (var r = 9.0; r < 64; r += 9) {
          canvas.drawCircle(const Offset(44, 44), r, line);
        }
      case DsAvatarPattern.waves:
        for (var y = 6.0; y < 48; y += 12) {
          final p = Path()..moveTo(-2, y);
          for (var x = -2.0; x < 46; x += 12) {
            p
              ..quadraticBezierTo(x + 3, y - 4, x + 6, y)
              ..quadraticBezierTo(x + 9, y + 4, x + 12, y);
          }
          canvas.drawPath(p, line);
        }
      case DsAvatarPattern.grid:
        final thin = line..strokeWidth = 1.5;
        for (var v = 11.0; v < 44; v += 11) {
          canvas.drawLine(Offset(v, 0), Offset(v, 44), thin);
          canvas.drawLine(Offset(0, v), Offset(44, v), thin);
        }
      case DsAvatarPattern.orb:
        canvas.drawCircle(const Offset(38, 6), 16, Paint()..color = _light);
        canvas.drawCircle(const Offset(4, 42), 10, fill);
    }
  }

  @override
  bool shouldRepaint(_AvatarPainter old) =>
      old.color != color || old.spec != spec;
}
