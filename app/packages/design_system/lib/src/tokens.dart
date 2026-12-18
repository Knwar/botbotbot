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
    required this.chrome,
    required this.userBubble,
    required this.border,
    required this.divider,
    required this.borderStrong,
    required this.text,
    required this.textMuted,
    required this.textFaint,
    required this.accent,
    required this.onAccent,
    required this.accentSurface,
    required this.warn,
    required this.warnSurface,
    required this.warnBorder,
    required this.ok,
    required this.okSurface,
    required this.danger,
    required this.dangerSurface,
    required this.dangerBorder,
  });

  /// The screen.
  final Color background;

  /// Cards, search fields, list tiles, stat tiles.
  final Color surface;

  /// Avatars of rooms, segmented tracks, pressed states.
  final Color surfaceRaised;

  /// The tab bar and the composer: a step above the screen.
  final Color chrome;

  /// The user's own messages.
  final Color userBubble;
  final Color border;

  /// Hairlines between rows of a list.
  final Color divider;

  /// The off track of a switch; borders that must stand out.
  final Color borderStrong;
  final Color text;

  /// Secondary text (≥ 4.5:1 on [background]).
  final Color textMuted;

  /// Labels and timestamps (≥ 4.5:1 on [background]).
  final Color textFaint;

  /// The one accent: send, primary buttons, selected tabs, unread times.
  final Color accent;
  final Color onAccent;

  /// Behind accent text: a selected chip.
  final Color accentSurface;

  /// Something waits on the user (approvals) or can't be undone.
  final Color warn;
  final Color warnSurface;
  final Color warnBorder;

  /// Online, running, done.
  final Color ok;
  final Color okSurface;

  /// Errors, failed runs, deleting.
  final Color danger;
  final Color dangerSurface;
  final Color dangerBorder;

  static const dark = DsPaletteData(
    background: Color(0xFF111312),
    surface: Color(0xFF1A1D1B),
    surfaceRaised: Color(0xFF232724),
    chrome: Color(0xFF151816),
    userBubble: Color(0xFF2C312D),
    border: Color(0xFF2C312D),
    divider: Color(0xFF232724),
    borderStrong: Color(0xFF3A403B),
    text: Color(0xFFEDEEE9),
    textMuted: Color(0xFFA9ADA3),
    textFaint: Color(0xFF8B9086),
    accent: Color(0xFFE6D04A),
    onAccent: Color(0xFF15170F),
    accentSurface: Color(0xFF2A2812),
    warn: Color(0xFFF0A04B),
    warnSurface: Color(0xFF1F1A12),
    warnBorder: Color(0xFFF0A04B),
    ok: Color(0xFF6FCF8E),
    okSurface: Color(0xFF16261C),
    danger: Color(0xFFF0766A),
    dangerSurface: Color(0xFF1F1514),
    dangerBorder: Color(0xFF5A2F2B),
  );

  /// Dark with a true black screen (OLED): the same text and accents, the
  /// surfaces a step down.
  static const black = DsPaletteData(
    background: Color(0xFF000000),
    surface: Color(0xFF0F110F),
    surfaceRaised: Color(0xFF1A1D1B),
    chrome: Color(0xFF080908),
    userBubble: Color(0xFF232724),
    border: Color(0xFF232724),
    divider: Color(0xFF171917),
    borderStrong: Color(0xFF363C37),
    text: Color(0xFFEDEEE9),
    textMuted: Color(0xFFA9ADA3),
    textFaint: Color(0xFF8B9086),
    accent: Color(0xFFE6D04A),
    onAccent: Color(0xFF15170F),
    accentSurface: Color(0xFF221F0A),
    warn: Color(0xFFF0A04B),
    warnSurface: Color(0xFF17130C),
    warnBorder: Color(0xFFF0A04B),
    ok: Color(0xFF6FCF8E),
    okSurface: Color(0xFF0F1D14),
    danger: Color(0xFFF0766A),
    dangerSurface: Color(0xFF180F0E),
    dangerBorder: Color(0xFF5A2F2B),
  );

  static const light = DsPaletteData(
    background: Color(0xFFF6F6F2),
    surface: Color(0xFFFFFFFF),
    surfaceRaised: Color(0xFFECEDE7),
    chrome: Color(0xFFEFF0EA),
    userBubble: Color(0xFFE4E6DF),
    border: Color(0xFFDCDED6),
    divider: Color(0xFFE7E8E2),
    borderStrong: Color(0xFFC3C7BC),
    text: Color(0xFF161816),
    textMuted: Color(0xFF4C5049),
    textFaint: Color(0xFF5F635B),
    accent: Color(0xFF6E5F00),
    onAccent: Color(0xFFFFFFFF),
    accentSurface: Color(0xFFF4EDC2),
    warn: Color(0xFFA2520A),
    warnSurface: Color(0xFFFFF3E6),
    warnBorder: Color(0xFFE3A15E),
    ok: Color(0xFF1C7340),
    okSurface: Color(0xFFE3F3E8),
    danger: Color(0xFFB3261E),
    dangerSurface: Color(0xFFFCEDEB),
    dangerBorder: Color(0xFFE8B3AD),
  );
}

/// The palette with another accent: its colour in this brightness, the text
/// on it, and the tint behind accent text.
extension DsPaletteAccent on DsPaletteData {
  bool get isDark => background.computeLuminance() < 0.5;

  DsPaletteData withAccent(DsAccent a) {
    if (a == DsAccent.gold) return this;
    final c = isDark ? a.dark : a.light;
    return DsPaletteData(
      background: background,
      surface: surface,
      surfaceRaised: surfaceRaised,
      chrome: chrome,
      userBubble: userBubble,
      border: border,
      divider: divider,
      borderStrong: borderStrong,
      text: text,
      textMuted: textMuted,
      textFaint: textFaint,
      accent: c,
      onAccent: isDark ? const Color(0xFF15170F) : const Color(0xFFFFFFFF),
      accentSurface: Color.lerp(
        isDark ? background : const Color(0xFFFFFFFF),
        c,
        isDark ? 0.16 : 0.14,
      )!,
      warn: warn,
      warnSurface: warnSurface,
      warnBorder: warnBorder,
      ok: ok,
      okSurface: okSurface,
      danger: danger,
      dangerSurface: dangerSurface,
      dangerBorder: dangerBorder,
    );
  }
}

/// The accents the user can pick (Settings, Appearance). Each has a light
/// colour for dark screens and a deep one for light screens, both readable
/// as text on their screen and under their own text (>= 4.5:1).
enum DsAccent {
  gold(Color(0xFFE6D04A), Color(0xFF6E5F00)),
  blue(Color(0xFF7FB2F0), Color(0xFF1F5FA8)),
  green(Color(0xFF6FCF8E), Color(0xFF1E6E45)),
  purple(Color(0xFFB79CF2), Color(0xFF6741B5)),
  coral(Color(0xFFF0907A), Color(0xFFA63A24)),
  teal(Color(0xFF5FCFC4), Color(0xFF0F6B64));

  const DsAccent(this.dark, this.light);

  /// On the dark palettes.
  final Color dark;

  /// On the light palette.
  final Color light;
}

/// The colours a bot can wear (New bot's swatches). A bot's own colour is
/// the face's fill; its features are drawn in [DsBotColors.ink].
abstract final class DsBotColors {
  static const yellow = Color(0xFFE6D04A);
  static const blue = Color(0xFF7FB2F0);
  static const orange = Color(0xFFF0A04B);
  static const purple = Color(0xFFB79CF2);
  static const green = Color(0xFF6FCF8E);

  static const swatches = [yellow, blue, orange, purple, green];

  /// Eyes and mouth on every fill above.
  static const ink = Color(0xFF111312);
}

/// Brand and semantic colours kept for components that predate the palette.
abstract final class DsColors {
  /// The accent of the dark palette.
  static const Color seed = Color(0xFFE6D04A);

  /// Warning accent for high-risk approvals (spec §8, `risk=high`).
  static const Color riskHigh = Color(0xFFD32F2F);
}

/// The bundled type families (fonts/, OFL).
abstract final class DsFonts {
  static const package = 'design_system';
  static const sans = 'Inter';

  /// Headings: screen titles, bot names, numbers.
  static const display = 'SpaceGrotesk';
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
  static const double card = 16;
  static const double chip = 17;
  static const double bubble = 18;
  static const double sheet = 28;

  /// Inputs, list cards, segmented controls.
  static const double field = 12;

  /// A bot's face, per 44 px of its size.
  static const double face = 14;

  /// Pills: buttons, the composer.
  static const double pill = 28;
}
