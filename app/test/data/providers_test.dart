import 'package:botbotbot/core/flavor/flavor.dart';
import 'package:botbotbot/core/sse/background_stream_guard.dart';
import 'package:botbotbot/core/sse/sse_client.dart';
import 'package:botbotbot/data/remote/companion_gateway.dart';
import 'package:botbotbot/data/remote/providers.dart';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _RecordingGuard extends BackgroundStreamGuard {
  final registered = <SseClient>[];

  @override
  void register(SseClient client) {
    registered.add(client);
    super.register(client);
  }
}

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
  test('the production gateway hands every stream to the background guard', () {
    final guard = _RecordingGuard();
    final dio = Dio(BaseOptions(baseUrl: 'http://127.0.0.1:1'));
    final container = ProviderContainer(
      overrides: [
        companionDioProvider.overrideWithValue(dio),
        backgroundStreamGuardProvider.overrideWithValue(guard),
        flavorProvider.overrideWithValue(Flavor.foss),
      ],
    );
    addTearDown(container.dispose);

    final gateway = container.read(companionGatewayProvider);
    gateway.events();
    gateway.runEvents('default', 'r1');

    expect(guard.registered, hasLength(2));
  });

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
