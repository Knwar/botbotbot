import 'package:botbotbot/app/router.dart';
import 'package:botbotbot/core/auth/device_session.dart';
import 'package:botbotbot/core/auth/device_token_store.dart';
import 'package:botbotbot/data/remote/companion_gateway.dart';
import 'package:botbotbot/core/network/interceptors.dart';
import 'package:botbotbot/data/remote/dio_companion_gateway.dart';
import 'package:botbotbot/features/pairing/data/hermes_connect.dart';
import 'package:botbotbot/hermes/auth/hermes_credential.dart';
import 'package:botbotbot/hermes/hermes_errors.dart';
import 'package:botbotbot/hermes/hermes_machine.dart';
import 'package:botbotbot/hermes/hermes_providers.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';

import '../hermes/support/fake_hermes.dart';

// No testWidgets here: it would install the test binding, which answers
// every real HTTP request with a fake 400.
void main() {
  late FakeHermesServer server;
  late DeviceSession session;
  late ServerStore store;
  late HermesMachineRegistry registry;
  late HermesConnect connect;
  final signedIn = <String>[];
  String? urlSet;

  setUp(() async {
    server = await FakeHermesServer.start();
    // ignore: invalid_use_of_visible_for_testing_member
    FlutterSecureStorage.setMockInitialValues({});
    store = ServerStore();
    session = DeviceSession(DeviceTokenStore(), store);
    await session.load();
    registry = HermesMachineRegistry();
    signedIn.clear();
    urlSet = null;
    connect = HermesConnect(
      session: session,
      store: store,
      registry: registry,
      onUrl: (u) async => urlSet = u,
      onSignedIn: signedIn.add,
    );
  });
  tearDown(() async {
    session.dispose();
    await server.close();
  });

  Future<void> signIn([String? address]) => connect.withPassword(
    address ?? server.address,
    username: 'admin',
    password: 'secret-pw',
  );

  test('a phone with no sign-in starts unpaired and is sent to Connect', () {
    expect(session.state, PairingState.unpaired);
    expect(pairingRedirect(session.state, Routes.home), Routes.pair);
    expect(pairingRedirect(session.state, Routes.pair), isNull);
  });

  test('discover refuses a Hermes older than the tested one', () async {
    server.hermes.version = '0.9.0';
    await expectLater(
      connect.discover(server.address),
      throwsA(isA<HermesTooOld>().having((e) => e.version, 'v', '0.9.0')),
    );
    server.hermes.version = '1.0.3';
    expect((await connect.discover(server.address)).version, '1.0.3');
  });

  test('signs in, keeps the sign-in, makes the machine active', () async {
    await signIn();
    expect(session.state, PairingState.paired);
    final machines = await store.machines();
    expect(machines.single.url, server.address);
    expect(machines.single.hermes, isTrue);
    expect(registry.isHermes(server.address), isTrue);
    expect(await store.readUrl(), server.address);
    expect(urlSet, server.address);
    expect(signedIn, [server.address]);
    final c = await HermesCredentialStore(server.address).read();
    expect(server.hermes.sessions[c!.accessToken], c.refreshToken);
    // The active slot holds the same sign-in.
    expect(await DeviceTokenStore().read(), c.encode());
  });

  test('a refused password stores nothing', () async {
    await expectLater(
      connect.withPassword(server.address, username: 'admin', password: 'x'),
      throwsA(isA<HermesSignInRefused>()),
    );
    expect(session.state, PairingState.unpaired);
    expect(await store.machines(), isEmpty);
  });

  test('a token signs in too', () async {
    await connect.withToken(server.address, server.hermes.deploymentToken);
    final c = await HermesCredentialStore(server.address).read();
    expect(c!.kind, HermesSignInKind.token);
    expect(session.state, PairingState.paired);
  });

  test('an unreachable address is HermesUnreachable', () async {
    await expectLater(
      connect.discover('http://127.0.0.1:1'),
      throwsA(isA<HermesUnreachable>()),
    );
  });

  test('a second machine keeps the first; the new one is active', () async {
    final second = await FakeHermesServer.start();
    addTearDown(second.close);
    await signIn();
    await connect.withPassword(
      second.address,
      username: 'admin',
      password: 'secret-pw',
    );
    final machines = await store.machines();
    expect([for (final m in machines) m.url], [server.address, second.address]);
    expect(await HermesCredentialStore(server.address).read(), isNotNull);
    expect(await store.readUrl(), second.address);
    expect(urlSet, second.address);
  });

  group('after signing in', () {
    late HermesMachine machine;
    late DioCompanionGateway gateway;

    setUp(() async {
      await signIn();
      machine = HermesMachine(
        address: server.address,
        onSignedOut: () => session.authLost(server: server.address).ignore(),
      );
      final dio = createCompanionDio(
        baseUrl: server.address,
        tokens: null,
        adapter: machine.adapter,
      );
      gateway = DioCompanionGateway(dio);
      addTearDown(() async {
        dio.close(force: true);
        await machine.close();
      });
    });

    test('capabilities come from Hermes', () async {
      final c = await gateway.getCapabilities();
      expect(c.apiVersion, 1);
      expect(c.companionVersion, 'hermes-direct');
      expect(c.approvals, isTrue);
      expect(c.hermesUnavailable, isEmpty);
    });

    test('a call not moved yet is a 501, not fake data', () async {
      await expectLater(
        gateway.listDevices(),
        throwsA(
          isA<RejectedError>()
              .having((e) => e.code, 'code', 'not_moved_yet')
              .having((e) => e.status, 'status', 501),
        ),
      );
    });

    test('Hermes ending the sign-in returns the app to Connect', () async {
      server.hermes.revokeAll();
      await expectLater(gateway.getCapabilities(), throwsA(isA<AuthError>()));
      await Future<void>.delayed(Duration.zero);
      expect(session.state, PairingState.unpaired);
      expect(session.lost, isTrue);
      expect(session.revoked, isFalse);
      expect(pairingRedirect(session.state, Routes.home), Routes.pair);
    });

    test('signing out revokes on Hermes and forgets the sign-in', () async {
      await machine.signOut();
      expect(server.hermes.sessions, isEmpty);
      expect(await HermesCredentialStore(server.address).read(), isNull);
    });
  });
}
