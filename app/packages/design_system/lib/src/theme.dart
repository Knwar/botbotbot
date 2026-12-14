import 'package:material_ui/material_ui.dart';

import 'tokens.dart';

/// The app's light and dark themes, built from [DsColors.seed].
abstract final class DsTheme {
  static ThemeData light() => _build(Brightness.light);

  static ThemeData dark() => _build(Brightness.dark);

  static ThemeData _build(Brightness brightness) {
    final scheme = ColorScheme.fromSeed(
      seedColor: DsColors.seed,
      brightness: brightness,
    );
    return ThemeData(
      colorScheme: scheme,
      cardTheme: const CardThemeData(
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(DsRadius.card)),
        ),
      ),
      chipTheme: const ChipThemeData(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(DsRadius.chip)),
        ),
      ),
      appBarTheme: const AppBarTheme(centerTitle: false),
    );
  }
}
