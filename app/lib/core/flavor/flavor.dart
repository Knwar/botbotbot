import 'package:flutter_riverpod/flutter_riverpod.dart';

/// The app's build flavors (spec §8). Each matches an Android product flavor
/// and has its own entry point, `lib/main_<flavor>.dart`.
enum Flavor {
  /// Debug banner and network logging.
  dev(showDebugBanner: true, logNetwork: true),

  /// UnifiedPush only; no Google libraries.
  foss(showDebugBanner: false, logNetwork: false),

  /// The same app with a stubbed store push provider (phase 1).
  store(showDebugBanner: false, logNetwork: false);

  const Flavor({required this.showDebugBanner, required this.logNetwork});

  final bool showDebugBanner;

  /// Read by the networking layer to add a logging interceptor.
  final bool logNetwork;
}

/// The running flavor. Set by `bootstrap` from the entry point; reading it
/// without an override is a programming error.
final flavorProvider = Provider<Flavor>(
  (ref) => throw UnimplementedError(
    'flavorProvider must be overridden in bootstrap()',
  ),
);
