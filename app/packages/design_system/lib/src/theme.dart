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
  static ThemeData light() => _build(Brightness.light, DsPaletteData.light);

  static ThemeData dark() => _build(Brightness.dark, DsPaletteData.dark);

  /// Adds the bundled fonts' licences to the app's licence page. Call once
  /// at start-up.
  static void registerFontLicenses() {
    LicenseRegistry.addLicense(() async* {
      for (final (family, file) in [
        ('Inter', 'OFL-Inter.txt'),
        ('Instrument Serif', 'OFL-InstrumentSerif.txt'),
        ('JetBrains Mono', 'OFL-JetBrainsMono.txt'),
      ]) {
        final text = await rootBundle.loadString(
          'packages/${DsFonts.package}/fonts/$file',
        );
        yield LicenseEntryWithLineBreaks([family], text);
      }
    });
  }

  /// A display heading in the serif (greetings, screen titles).
  static TextStyle display(BuildContext context, {double size = 40}) =>
      TextStyle(
        fontFamily: DsFonts.serif,
        package: DsFonts.package,
        fontSize: size,
        height: 1.1,
        fontWeight: FontWeight.w400,
        letterSpacing: -0.2,
        color: DsPalette.of(context).text,
      );

  /// Commands and code.
  static TextStyle mono(BuildContext context, {double size = 13}) => TextStyle(
    fontFamily: DsFonts.mono,
    package: DsFonts.package,
    fontSize: size,
    height: 1.55,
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
          fontFamily: DsFonts.sans,
          package: DsFonts.package,
          fontSize: 17,
          fontWeight: FontWeight.w600,
          color: p.text,
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: p.accent,
          foregroundColor: p.onAccent,
          minimumSize: const Size(64, 52),
          shape: pill,
          textStyle: const TextStyle(
            fontFamily: DsFonts.sans,
            package: DsFonts.package,
            fontSize: 16,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: p.text,
          minimumSize: const Size(64, 52),
          side: BorderSide(color: p.borderStrong),
          shape: pill,
          textStyle: const TextStyle(
            fontFamily: DsFonts.sans,
            package: DsFonts.package,
            fontSize: 16,
            fontWeight: FontWeight.w500,
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: p.textMuted,
          minimumSize: const Size(44, 44),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: p.surface,
        hintStyle: TextStyle(
          fontFamily: DsFonts.sans,
          package: DsFonts.package,
          color: p.textFaint,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: p.border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: p.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: p.borderStrong),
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
          (s) => s.contains(WidgetState.selected) ? p.onAccent : p.textFaint,
        ),
        trackColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? p.accent : p.surfaceRaised,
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
      progressIndicatorTheme: ProgressIndicatorThemeData(color: p.accent),
    );
  }
}
