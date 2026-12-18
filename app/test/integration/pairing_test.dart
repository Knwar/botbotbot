import 'package:botbotbot/app/router.dart';
import 'package:botbotbot/core/auth/device_session.dart';
import 'package:botbotbot/core/auth/device_token_store.dart';
import 'package:botbotbot/core/auth/pairing_link.dart';
import 'package:botbotbot/core/network/failure.dart';
import 'package:botbotbot/core/network/interceptors.dart';
import 'package:botbotbot/data/remote/companion_gateway.dart';
import 'package:botbotbot/data/remote/dio_companion_gateway.dart';
import 'package:botbotbot/features/pairing/data/pairing_service.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../test_support/mock_companion/fixtures.dart';
import '../../test_support/mock_companion/mock_companion.dart';

// No testWidgets here: it would install the test binding, which answers
// every real HTTP request with a fake 400.
void main() {
  late MockCompanion mock;
  late DeviceSession session;
  late ServerStore store;
  String? urlSet;

  PairingService service({String app = '0.0.1'}) => PairingService(
    session: session,
    store: store,
    onUrl: (u) async => urlSet = u,
    app: app,
  );

  PairingLink link(String code) =>
      PairingLink(baseUrl: mock.baseUrl, code: code);

  setUp(() async {
    mock = MockCompanion(Fixtures.fromEnvironment());
    await mock.start();
    // ignore: invalid_use_of_visible_for_testing_member
    FlutterSecureStorage.setMockInitialValues({});
    session = DeviceSession(DeviceTokenStore());
    await session.load();
    store = ServerStore();
    urlSet = null;
  });
  tearDown(() async {
    session.dispose();
    await mock.close();
  });

  test('a phone with no token starts unpaired and is sent to pairing', () {
    expect(session.state, PairingState.unpaired);
    expect(pairingRedirect(session.state, Routes.home), Routes.pair);
  });

  test('pairs with the pasted URL and code, then stores the token', () async {
    final outcome = await service().pair(
      link(MockCompanion.pairingCode),
      deviceName: 'Pixel',
      platform: 'android',
    );
    expect(outcome, isA<Paired>());
    expect(session.state, PairingState.paired);
    expect(await DeviceTokenStore().read(), startsWith('bbb_paired'));
    expect(await store.readUrl(), mock.baseUrl);
    expect(await store.readDeviceId(), 'dev1');
    expect(urlSet, mock.baseUrl);
    expect(mock.pairingAttempts.single, containsPair('deviceName', 'Pixel'));
  });

  test('pairs from the QR text', () async {
    final qr = PairingLink.fromQr(
      'botbotbot://pair?u=${Uri.encodeComponent(mock.baseUrl)}'
      '&c=${MockCompanion.pairingCode}',
    )!;
    expect(
      await service().pair(qr, deviceName: 'P', platform: 'android'),
      isA<Paired>(),
    );
  });

  for (final (code, expected) in [
    ('WRONG', 'pairing_code_invalid'),
    (MockCompanion.usedCode, 'pairing_code_used'),
    (MockCompanion.expiredCode, 'pairing_code_expired'),
  ]) {
    test('a $expected code fails and stores nothing', () async {
      await expectLater(
        service().pair(link(code), deviceName: 'P', platform: 'android'),
        throwsA(isA<Failure>().having((f) => f.code, 'code', expected)),
      );
      expect(session.state, PairingState.unpaired);
      expect(await DeviceTokenStore().read(), isNull);
    });
  }

  test('an unreachable server is Offline', () async {
    await mock.stop();
    await expectLater(
      service().pair(
        link(MockCompanion.pairingCode),
        deviceName: 'P',
        platform: 'android',
      ),
      throwsA(isA<Offline>()),
    );
  });

  test('update needed: server wants a newer app, token is not kept', () async {
    mock.minAppVersion = '9.0.0';
    final outcome = await service().pair(
      link(MockCompanion.pairingCode),
      deviceName: 'P',
      platform: 'android',
    );
    expect(outcome, isA<UpdateNeeded>());
    expect((outcome as UpdateNeeded).minAppVersion, '9.0.0');
    expect(session.state, PairingState.unpaired);
    expect(await DeviceTokenStore().read(), isNull);
    // The unused device is revoked again on the server.
    expect(mock.devices.last.revokedAt, isNotNull);
  });

  test(
    'pairing a second machine keeps the first; the new one is active',
    () async {
      final second = MockCompanion(
        Fixtures.fromEnvironment(),
        token: 'bbb_two',
      );
      await second.start();
      addTearDown(second.close);

      await service().pair(
        link(MockCompanion.pairingCode),
        deviceName: 'Pixel',
        platform: 'android',
      );
      final firstToken = await DeviceTokenStore().read();
      final outcome = await service().pair(
        PairingLink(baseUrl: second.baseUrl, code: MockCompanion.pairingCode),
        deviceName: 'Pixel',
        platform: 'android',
      );

      expect(outcome, isA<Paired>());
      final machines = await store.machines();
      expect([for (final m in machines) m.url], [mock.baseUrl, second.baseUrl]);
      // Each keeps its own token; the second is the active one.
      expect(await DeviceTokenStore.forServer(mock.baseUrl).read(), firstToken);
      final secondToken = await DeviceTokenStore.forServer(second.baseUrl)
          .read();
      expect(secondToken, startsWith('bbb_paired'));
      expect(await DeviceTokenStore().read(), secondToken);
      expect(await store.readUrl(), second.baseUrl);
      expect(urlSet, second.baseUrl);
      expect(session.state, PairingState.paired);
    },
  );

  group('after pairing', () {
    late DioCompanionGateway gateway;

    setUp(() async {
      await service().pair(
        link(MockCompanion.pairingCode),
        deviceName: 'Pixel',
        platform: 'android',
      );
      final dio = createCompanionDio(
        baseUrl: mock.baseUrl,
        tokens: DeviceTokenStore(),
        onAuthLost: ({required revoked}) =>
            session.authLost(revoked: revoked).ignore(),
      );
      gateway = DioCompanionGateway(dio);
      addTearDown(() => dio.close(force: true));
    });

    test('capabilities say what the server lacks', () async {
      mock.featureRuns = false;
      mock.featureClarify = false;
      final c = await gateway.getCapabilities();
      expect(c.runs, isFalse);
      expect(c.clarify, isFalse);
      expect(c.approvals, isTrue);
      expect(c.minAppVersion, '0.0.1');
    });

    test('lists devices and revokes another one', () async {
      final devices = await gateway.listDevices();
      expect(devices.map((d) => d.name), ['Test phone', 'Pixel']);
      await gateway.revokeDevice('dev0');
      final after = await gateway.listDevices();
      expect(after.first.revokedAt, isNotNull);
      expect(session.state, PairingState.paired);
    });

    test('a revoked token returns the app to pairing', () async {
      mock.revokeDevice('dev1'); // this phone
      await expectLater(
        gateway.getCapabilities(),
        throwsA(isA<AuthError>().having((e) => e.revoked, 'revoked', isTrue)),
      );
      await Future<void>.delayed(Duration.zero);
      expect(session.state, PairingState.unpaired);
      expect(session.revoked, isTrue);
      expect(await DeviceTokenStore().read(), isNull);
      expect(pairingRedirect(session.state, Routes.home), Routes.pair);
    });

    test('revoking this phone itself ends the same way', () async {
      await gateway.revokeDevice('dev1');
      await expectLater(gateway.listDevices(), throwsA(isA<AuthError>()));
      await Future<void>.delayed(Duration.zero);
      expect(session.state, PairingState.unpaired);
      expect(session.revoked, isTrue);
    });
  });
}
