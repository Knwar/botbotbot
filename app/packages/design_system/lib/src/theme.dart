import 'package:flutter/foundation.dart'
    show LicenseEntryWithLineBreaks, LicenseRegistry;
import 'package:flutter/services.dart' show rootBundle;
import 'package:material_ui/material_ui.dart';

import 'tokens.dart';

/// The palette as a theme extension, so any widget can read it.
class DsPalette extends ThemeExtension<DsPalette> {
  const DsPalette(this.data);

  final DsPaletteData data;

  /// The palette of the current theme (dark when none is set).
  static DsPaletteData of(BuildContext context) =>
      Theme.of(context).extension<DsPalette>()?.data ?? DsPaletteData.dark;

  @override
  DsPalette copyWith({DsPaletteData? data}) => DsPalette(data ?? this.data);

  @override
  DsPalette lerp(DsPalette? other, double t) =>
      t < 0.5 || other == null ? this : other;
}

/// The app's light and dark themes, built from [DsPaletteData].
abstract final class DsTheme {
  static ThemeData light({DsAccent accent = DsAccent.gold}) =>
      _build(Brightness.light, DsPaletteData.light.withAccent(accent));

  /// [black]: the true black screen ([DsPaletteData.black]).
  static ThemeData dark({
    DsAccent accent = DsAccent.gold,
    bool black = false,
  }) => _build(
    Brightness.dark,
    (black ? DsPaletteData.black : DsPaletteData.dark).withAccent(accent),
  );

  /// Adds the bundled fonts' licences to the app's licence page. Call once
  /// at start-up.
  static void registerFontLicenses() {
    LicenseRegistry.addLicense(() async* {
      for (final (family, file) in [
        ('Inter', 'OFL-Inter.txt'),
        ('Space Grotesk', 'OFL-SpaceGrotesk.txt'),
        ('JetBrains Mono', 'OFL-JetBrainsMono.txt'),
      ]) {
        final text = await rootBundle.loadString(
          'packages/${DsFonts.package}/fonts/$file',
        );
        yield LicenseEntryWithLineBreaks([family], text);
      }
    });
  }

  /// A display heading in Space Grotesk: screen titles (30), bot names,
  /// stat numbers.
  static TextStyle display(
    BuildContext context, {
    double size = 30,
    FontWeight weight = FontWeight.w700,
  }) => TextStyle(
    fontFamily: DsFonts.display,
    package: DsFonts.package,
    fontSize: size,
    height: 1.15,
    fontWeight: weight,
    letterSpacing: size >= 24 ? -0.5 : -0.1,
    color: DsPalette.of(context).text,
  );

  /// A section label: small, upper case, spaced ("TASKS", "SETUP").
  static TextStyle sectionLabel(BuildContext context) => TextStyle(
    fontFamily: DsFonts.sans,
    package: DsFonts.package,
    fontSize: 12,
    height: 1.3,
    fontWeight: FontWeight.w600,
    letterSpacing: 0.6,
    color: DsPalette.of(context).textMuted,
  );

  /// Commands and code.
  static TextStyle mono(
    BuildContext context, {
    double size = 13,
    FontWeight weight = FontWeight.w400,
  }) => TextStyle(
    fontFamily: DsFonts.mono,
    package: DsFonts.package,
    fontSize: size,
    height: 1.55,
    fontWeight: weight,
    color: DsPalette.of(context).text,
  );

  static ThemeData _build(Brightness brightness, DsPaletteData p) {
    final scheme = ColorScheme(
      brightness: brightness,
      primary: p.accent,
      onPrimary: p.onAccent,
      primaryContainer: p.surfaceRaised,
      onPrimaryContainer: p.text,
      secondary: p.textMuted,
      onSecondary: p.background,
      secondaryContainer: p.surfaceRaised,
      onSecondaryContainer: p.text,
      tertiary: p.warn,
      onTertiary: p.background,
      error: p.danger,
      onError: p.background,
      errorContainer: p.warnSurface,
      onErrorContainer: p.text,
      surface: p.background,
      onSurface: p.text,
      onSurfaceVariant: p.textMuted,
      surfaceContainerLowest: p.background,
      surfaceContainerLow: p.surface,
      surfaceContainer: p.surface,
      surfaceContainerHigh: p.surfaceRaised,
      surfaceContainerHighest: p.userBubble,
      outline: p.borderStrong,
      outlineVariant: p.border,
      inverseSurface: p.text,
      onInverseSurface: p.background,
      inversePrimary: p.accent,
      shadow: const Color(0xFF000000),
      scrim: const Color(0xFF000000),
    );
    final base = ThemeData(
      colorScheme: scheme,
      brightness: brightness,
      fontFamily: DsFonts.sans,
      package: DsFonts.package,
    );
    final text = base.textTheme.apply(
      bodyColor: p.text,
      displayColor: p.text,
      fontFamily: DsFonts.sans,
      package: DsFonts.package,
    );
    const pill = StadiumBorder();
    return base.copyWith(
      scaffoldBackgroundColor: p.background,
      canvasColor: p.background,
      extensions: [DsPalette(p)],
      // Inter is set tight already: Material's tracking would space it out.
      textTheme: text.copyWith(
        bodyLarge: text.bodyLarge?.copyWith(
          fontSize: 16,
          height: 1.5,
          letterSpacing: -0.1,
        ),
        bodyMedium: text.bodyMedium?.copyWith(
          fontSize: 15,
          height: 1.45,
          letterSpacing: -0.05,
        ),
        bodySmall: text.bodySmall?.copyWith(letterSpacing: 0),
        titleMedium: text.titleMedium?.copyWith(letterSpacing: -0.1),
        titleSmall: text.titleSmall?.copyWith(letterSpacing: 0),
        labelLarge: text.labelLarge?.copyWith(letterSpacing: 0),
        labelMedium: text.labelMedium?.copyWith(letterSpacing: 0),
        labelSmall: text.labelSmall?.copyWith(
          fontSize: 12,
          color: p.textFaint,
          letterSpacing: 0,
        ),
      ),
      dividerTheme: DividerThemeData(color: p.border, thickness: 1, space: 1),
      cardTheme: CardThemeData(
        margin: EdgeInsets.zero,
        elevation: 0,
        color: p.surface,
        shape: RoundedRectangleBorder(
          borderRadius: const BorderRadius.all(Radius.circular(DsRadius.card)),
          side: BorderSide(color: p.border),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: p.surface,
        side: BorderSide(color: p.border),
        labelStyle: TextStyle(
          fontFamily: DsFonts.sans,
          package: DsFonts.package,
          color: p.textMuted,
          fontSize: 13,
        ),
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(DsRadius.chip)),
        ),
      ),
      appBarTheme: AppBarTheme(
        centerTitle: false,
        elevation: 0,
        scrolledUnderElevation: 0,
        backgroundColor: p.background,
        foregroundColor: p.text,
        titleTextStyle: TextStyle(
          fontFamily: DsFonts.display,
          package: DsFonts.package,
          fontSize: 20,
          fontWeight: FontWeight.w600,
          color: p.text,
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: p.accent,
          foregroundColor: p.onAccent,
          minimumSize: const Size(64, 44),
          padding: const EdgeInsets.symmetric(horizontal: 18),
          shape: pill,
          textStyle: const TextStyle(
            fontFamily: DsFonts.sans,
            package: DsFonts.package,
            fontSize: 15,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: p.text,
          minimumSize: const Size(64, 44),
          padding: const EdgeInsets.symmetric(horizontal: 18),
          side: BorderSide(color: p.border),
          shape: pill,
          textStyle: const TextStyle(
            fontFamily: DsFonts.sans,
            package: DsFonts.package,
            fontSize: 15,
            fontWeight: FontWeight.w500,
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: p.accent,
          minimumSize: const Size(44, 44),
          textStyle: const TextStyle(
            fontFamily: DsFonts.sans,
            package: DsFonts.package,
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: p.surface,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 13,
        ),
        labelStyle: TextStyle(
          fontFamily: DsFonts.sans,
          package: DsFonts.package,
          color: p.textMuted,
          fontSize: 13,
          fontWeight: FontWeight.w500,
        ),
        hintStyle: TextStyle(
          fontFamily: DsFonts.sans,
          package: DsFonts.package,
          color: p.textFaint,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(DsRadius.field),
          borderSide: BorderSide(color: p.border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(DsRadius.field),
          borderSide: BorderSide(color: p.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(DsRadius.field),
          borderSide: BorderSide(color: p.accent),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(DsRadius.field),
          borderSide: BorderSide(color: p.danger),
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: p.surface,
        modalBackgroundColor: p.surface,
        showDragHandle: true,
        dragHandleColor: p.borderStrong,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(DsRadius.sheet),
          ),
        ),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? p.onAccent : p.text,
        ),
        trackColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? p.accent : p.borderStrong,
        ),
        trackOutlineColor: WidgetStateProperty.all(const Color(0x00000000)),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: p.surfaceRaised,
        contentTextStyle: TextStyle(
          fontFamily: DsFonts.sans,
          package: DsFonts.package,
          color: p.text,
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
      listTileTheme: ListTileThemeData(
        iconColor: p.textMuted,
        textColor: p.text,
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: p.accent,
        linearTrackColor: p.surfaceRaised,
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: p.chrome,
        surfaceTintColor: const Color(0x00000000),
        indicatorColor: const Color(0x00000000),
        elevation: 0,
        height: 64,
        labelTextStyle: WidgetStateProperty.resolveWith(
          (s) => TextStyle(
            fontFamily: DsFonts.sans,
            package: DsFonts.package,
            fontSize: 12,
            fontWeight: s.contains(WidgetState.selected)
                ? FontWeight.w600
                : FontWeight.w500,
            color: s.contains(WidgetState.selected) ? p.accent : p.textMuted,
          ),
        ),
        iconTheme: WidgetStateProperty.resolveWith(
          (s) => IconThemeData(
            size: 22,
            color: s.contains(WidgetState.selected) ? p.accent : p.textMuted,
          ),
        ),
      ),
    );
  }
}
