import 'package:flutter/widgets.dart';

/// Brand and semantic colours. Components read colours from the theme's
/// [ColorScheme]; these are the seeds it is built from.
abstract final class DsColors {
  /// The brand seed the light and dark colour schemes are generated from.
  static const Color seed = Color(0xFF3D5AFE);

  /// Warning accent for high-risk approvals (spec §8, `risk=high`).
  static const Color riskHigh = Color(0xFFD32F2F);
}

/// Spacing scale, in logical pixels.
abstract final class DsSpacing {
  static const double xs = 4;
  static const double s = 8;
  static const double m = 16;
  static const double l = 24;
  static const double xl = 32;
}

/// Corner radii.
abstract final class DsRadius {
  static const double card = 16;
  static const double chip = 8;
  static const double bubble = 20;
}
