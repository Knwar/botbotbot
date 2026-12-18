import 'package:botbotbot/core/flavor/flavor.dart';
import 'package:botbotbot/core/push/push_provider.dart';
import 'package:botbotbot/core/push/push_service.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('the store build says push is not available', () {
    final container = ProviderContainer(
      overrides: [flavorProvider.overrideWithValue(Flavor.store)],
    );
    addTearDown(container.dispose);
    expect(container.read(pushStatusProvider), PushStatus.storeNotAvailable);
  });

  test('UnifiedPush status follows its setup, not a fixed label', () {
    expect(pushStatusOf(const PushSetupState()), PushStatus.off);
    expect(
      pushStatusOf(const PushSetupState(distributor: 'ntfy')),
      PushStatus.connecting,
    );
    expect(
      pushStatusOf(
        const PushSetupState(distributor: 'ntfy', registration: PushStep.done),
      ),
      PushStatus.on,
    );
    expect(
      pushStatusOf(
        const PushSetupState(
          distributor: 'ntfy',
          registration: PushStep.failed,
        ),
      ),
      PushStatus.failed,
    );
  });

  test('only dev logs network traffic', () {
    expect(Flavor.dev.logNetwork, isTrue);
    expect(Flavor.foss.logNetwork, isFalse);
    expect(Flavor.store.logNetwork, isFalse);
  });
}
