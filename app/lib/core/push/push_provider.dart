import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../flavor/flavor.dart';
import 'push_providers.dart';
import 'push_service.dart';

/// Whether this phone gets push notifications now, for Settings.
enum PushStatus {
  /// Registered with the machine through a UnifiedPush distributor.
  on,

  /// Asking the distributor for an endpoint, or telling the machine.
  connecting,

  /// The last registration failed; push setup says why and retries.
  failed,

  /// No distributor chosen yet.
  off,

  /// The store build has no push yet (phase 1, spec §8).
  storeNotAvailable,
}

/// [PushStatus] of a UnifiedPush setup.
PushStatus pushStatusOf(PushSetupState s) => switch (s.registration) {
  PushStep.done => PushStatus.on,
  PushStep.working => PushStatus.connecting,
  PushStep.failed => PushStatus.failed,
  PushStep.idle =>
    s.distributor == null ? PushStatus.off : PushStatus.connecting,
};

/// The live [PushStatus]: follows push setup as it changes.
final pushStatusProvider = Provider<PushStatus>((ref) {
  if (ref.watch(flavorProvider) == Flavor.store) {
    return PushStatus.storeNotAvailable;
  }
  final service = ref.watch(pushServiceProvider);
  void changed() => ref.invalidateSelf();
  service.addListener(changed);
  ref.onDispose(() => service.removeListener(changed));
  return pushStatusOf(service.state);
});
