import 'package:flutter/widgets.dart';

/// The palette of one brightness: a calm, near-neutral ground, soft text and
/// one warm accent. Screens read these through [DsPalette.of]; Material
/// widgets get them through the theme's [ColorScheme] (theme.dart).
@immutable
class DsPaletteData {
  const DsPaletteData({
    required this.background,
    required this.surface,
    required this.surfaceRaised,
    required this.userBubble,
    required this.border,
    required this.borderStrong,
    required this.text,
    required this.textMuted,
    required this.textFaint,
    required this.accent,
    required this.onAccent,
    required this.warn,
    required this.warnSurface,
    required this.warnBorder,
    required this.ok,
    required this.danger,
  });

  /// The screen.
  final Color background;

  /// Cards, the composer, sheets.
  final Color surface;

  /// Avatars, code, pressed states.
  final Color surfaceRaised;

  /// The user's own messages.
  final Color userBubble;
  final Color border;
  final Color borderStrong;
  final Color text;

  /// Secondary text (≥ 4.5:1 on [background]).
  final Color textMuted;

  /// Labels and timestamps (≥ 4.5:1 on [background]).
  final Color textFaint;

  /// The one accent: send, primary buttons, routine labels.
  final Color accent;
  final Color onAccent;

  /// Something waits on the user (approvals) or can't be undone.
  final Color warn;
  final Color warnSurface;
  final Color warnBorder;

  /// Online, done.
  final Color ok;

  /// Errors and failed sends.
  final Color danger;

  static const dark = DsPaletteData(
    background: Color(0xFF0E0E10),
    surface: Color(0xFF17171A),
    surfaceRaised: Color(0xFF1F1F23),
    userBubble: Color(0xFF232328),
    border: Color(0xFF26262B),
    borderStrong: Color(0xFF34343B),
    text: Color(0xFFEDEDEF),
    textMuted: Color(0xFFB4B4BC),
    textFaint: Color(0xFF8C8C95),
    accent: Color(0xFFE8C07A),
    onAccent: Color(0xFF0E0E10),
    warn: Color(0xFFFF9F5A),
    warnSurface: Color(0xFF1E1813),
    warnBorder: Color(0xFF3A2A1C),
    ok: Color(0xFF7FD69A),
    danger: Color(0xFFFF6B6B),
  );

  static const light = DsPaletteData(
    background: Color(0xFFFAFAF7),
    surface: Color(0xFFFFFFFF),
    surfaceRaised: Color(0xFFF1F0EC),
    userBubble: Color(0xFFEDECE7),
    border: Color(0xFFE4E2DC),
    borderStrong: Color(0xFFD2CFC7),
    text: Color(0xFF141416),
    textMuted: Color(0xFF4A4A52),
    textFaint: Color(0xFF66666E),
    accent: Color(0xFF8A5A0B),
    onAccent: Color(0xFFFFFFFF),
    warn: Color(0xFFB4530F),
    warnSurface: Color(0xFFFFF4EA),
    warnBorder: Color(0xFFF2D3B6),
    ok: Color(0xFF1F7A3E),
    danger: Color(0xFFC62828),
  );
}

/// Brand and semantic colours kept for components that predate the palette.
abstract final class DsColors {
  /// The accent of the dark palette.
  static const Color seed = Color(0xFFE8C07A);

  /// Warning accent for high-risk approvals (spec §8, `risk=high`).
  static const Color riskHigh = Color(0xFFD32F2F);
}

/// The bundled type families (fonts/, OFL).
abstract final class DsFonts {
  static const package = 'design_system';
  static const sans = 'Inter';

  /// Display headings only (greetings, screen titles).
  static const serif = 'InstrumentSerif';
  static const mono = 'JetBrainsMono';
}

/// Spacing scale, in logical pixels.
abstract final class DsSpacing {
  static const double xs = 4;
  static const double s = 8;
  static const double m = 16;
  static const double l = 24;
  static const double xl = 32;

  /// Side padding of a screen.
  static const double screen = 20;
}

/// Corner radii.
abstract final class DsRadius {
  static const double card = 20;
  static const double chip = 14;
  static const double bubble = 20;
  static const double sheet = 32;

  /// Pills: buttons, the composer.
  static const double pill = 28;
}
