import 'package:botbotbot/data/remote/app_gateway.dart';
import 'package:botbotbot/data/remote/providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

CapabilitiesDto _caps({bool runs = true, bool approvals = true}) =>
    CapabilitiesDto(
      apiVersion: 1,
      companionVersion: '1.0.0',
      chatTransport: ChatTransport.chatStream,
      runs: runs,
      approvals: approvals,
      clarify: false,
    );

void main() {
  test('features the server lacks are hidden; unknown ones stay shown', () {
    final container = ProviderContainer(
      overrides: [
        capabilitiesProvider.overrideWith((ref) async => _caps(runs: false)),
      ],
    );
    addTearDown(container.dispose);

    // Not loaded yet: shown.
    expect(container.read(serverFeatureProvider(ServerFeature.runs)), isTrue);
  });

  test('after capabilities load, runs and clarify follow the server', () async {
    final container = ProviderContainer(
      overrides: [
        capabilitiesProvider.overrideWith((ref) async => _caps(runs: false)),
      ],
    );
    addTearDown(container.dispose);
    await container.read(capabilitiesProvider.future);

    expect(container.read(serverFeatureProvider(ServerFeature.runs)), isFalse);
    expect(
      container.read(serverFeatureProvider(ServerFeature.approvals)),
      isTrue,
    );
    expect(
      container.read(serverFeatureProvider(ServerFeature.clarify)),
      isFalse,
    );
  });
}
