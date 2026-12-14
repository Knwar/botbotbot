import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../flavor/flavor.dart';

/// Where a build's push notifications come from.
enum PushStatus {
  /// UnifiedPush (dev, foss); the distributor is chosen during pairing.
  unifiedPushNotSetUp,

  /// The store build's push: a stub in phase 1.
  storeNotAvailable,
}

/// Delivers push notifications to the app. The UnifiedPush implementation
/// arrives with the notifications card; this is the seam the flavors plug into.
abstract interface class PushProvider {
  PushStatus get status;
}

/// UnifiedPush via the user's ntfy (ADR-4). Placeholder until registration is
/// built; it has no Google dependency, so it is the foss provider.
class UnifiedPushProvider implements PushProvider {
  const UnifiedPushProvider();

  @override
  PushStatus get status => PushStatus.unifiedPushNotSetUp;
}

/// The store flavor's push provider: "not available yet". It holds no relay
/// client and no payment code (spec §8, phase 1).
class StorePushProvider implements PushProvider {
  const StorePushProvider();

  @override
  PushStatus get status => PushStatus.storeNotAvailable;
}

final pushProviderProvider = Provider<PushProvider>(
  (ref) => switch (ref.watch(flavorProvider)) {
    Flavor.dev || Flavor.foss => const UnifiedPushProvider(),
    Flavor.store => const StorePushProvider(),
  },
);
