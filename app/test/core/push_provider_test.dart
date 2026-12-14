import 'package:botbotbot/core/flavor/flavor.dart';
import 'package:botbotbot/core/push/push_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  PushProvider pushFor(Flavor flavor) {
    final container = ProviderContainer(
      overrides: [flavorProvider.overrideWithValue(flavor)],
    );
    addTearDown(container.dispose);
    return container.read(pushProviderProvider);
  }

  test('dev and foss use UnifiedPush', () {
    expect(pushFor(Flavor.dev), isA<UnifiedPushProvider>());
    expect(pushFor(Flavor.foss), isA<UnifiedPushProvider>());
  });

  test('store uses the stub that is not available yet', () {
    final push = pushFor(Flavor.store);
    expect(push, isA<StorePushProvider>());
    expect(push.status, PushStatus.storeNotAvailable);
  });

  test('only dev logs network traffic', () {
    expect(Flavor.dev.logNetwork, isTrue);
    expect(Flavor.foss.logNetwork, isFalse);
    expect(Flavor.store.logNetwork, isFalse);
  });
}
