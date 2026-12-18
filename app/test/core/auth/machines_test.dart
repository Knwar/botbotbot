import 'dart:convert';

import 'package:botbotbot/core/auth/device_session.dart';
import 'package:botbotbot/core/auth/device_token_store.dart';
import 'package:botbotbot/core/flavor/flavor.dart';
import 'package:botbotbot/core/push/push_providers.dart';
import 'package:botbotbot/data/remote/providers.dart';
import 'package:botbotbot/features/machine/application/machine_providers.dart';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../test_support/push_fakes.dart';
import '../support/fake_adapter.dart';
import '../../../test_support/memory_db.dart';

const a = 'https://a.test';
const b = 'https://b.test';

void main() {
  late Map<String, String> secure;

  void storage(Map<String, String> values) {
    secure = values;
    // ignore: invalid_use_of_visible_for_testing_member
    FlutterSecureStorage.setMockInitialValues(secure);
  }

  setUp(() => storage({}));

  List<Object?> listed() =>
      jsonDecode(secure[ServerStore.machinesKey]!) as List<Object?>;

  group('ServerStore', () {
    test(
      'a phone paired with one machine before keeps it, now listed',
      () async {
        storage({
          ServerStore.urlKey: a,
          ServerStore.deviceIdKey: 'dev1',
          DeviceTokenStore.key: 'bbb_a',
        });

        final machines = await ServerStore().machines();

        expect(machines.single.url, a);
        expect(machines.single.deviceId, 'dev1');
        expect(secure[DeviceTokenStore.keyFor(a)], 'bbb_a');
        expect(listed(), [
          {'url': a, 'deviceId': 'dev1'},
        ]);
        // Still the active machine, with its token where it was.
        expect(await ServerStore().readUrl(), a);
        expect(await DeviceTokenStore().read(), 'bbb_a');
        // Once: the list is read from now on.
        expect((await ServerStore().machines()).single.url, a);
      },
    );

    test('a phone never paired lists none', () async {
      expect(await ServerStore().machines(), isEmpty);
      expect(listed(), isEmpty);
    });

    test('the active machine reads its token from the old slot', () async {
      storage({ServerStore.urlKey: a, DeviceTokenStore.key: 'bbb_a'});
      expect(await DeviceTokenStore.forServer(a).read(), 'bbb_a');
      expect(await DeviceTokenStore.forServer(b).read(), isNull);
    });

    test('adding a second machine keeps the first', () async {
      final store = ServerStore();
      await store.addMachine(
        const PairedMachine(url: a, deviceId: 'dev1'),
        'bbb_a',
      );
      await store.setName(a, 'mac-mini');
      await store.addMachine(
        const PairedMachine(url: b, deviceId: 'dev7'),
        'bbb_b',
      );

      final machines = await store.machines();
      expect([for (final m in machines) m.url], [a, b]);
      expect(machines.first.name, 'mac-mini');
      expect(await DeviceTokenStore.forServer(a).read(), 'bbb_a');
      expect(await DeviceTokenStore.forServer(b).read(), 'bbb_b');

      // Pairing [a] again replaces its entry and keeps its name.
      await store.addMachine(
        const PairedMachine(url: a, deviceId: 'dev2'),
        'bbb_a2',
      );
      final again = await store.machines();
      expect(again, hasLength(2));
      expect(again.first.deviceId, 'dev2');
      expect(again.first.name, 'mac-mini');
      expect(await DeviceTokenStore.forServer(a).read(), 'bbb_a2');
    });

    test('removing the active machine clears the active slot', () async {
      final store = ServerStore();
      await store.addMachine(const PairedMachine(url: a), 'bbb_a');
      await store.addMachine(const PairedMachine(url: b), 'bbb_b');
      await store.write(url: a, deviceId: 'dev1');
      await DeviceTokenStore().write('bbb_a');

      await store.remove(a);

      expect([for (final m in await store.machines()) m.url], [b]);
      expect(await store.readUrl(), isNull);
      expect(await DeviceTokenStore().read(), isNull);
      expect(await DeviceTokenStore.forServer(a).read(), isNull);
      expect(await DeviceTokenStore.forServer(b).read(), 'bbb_b');
    });
  });

  group('auth loss', () {
    Future<(ServerStore, DeviceSession)> twoMachines() async {
      final store = ServerStore();
      await store.addMachine(const PairedMachine(url: a), 'bbb_a');
      await store.addMachine(const PairedMachine(url: b), 'bbb_b');
      await store.write(url: a, deviceId: 'dev1');
      final session = DeviceSession(DeviceTokenStore(), store);
      await session.storeToken('bbb_a');
      addTearDown(session.dispose);
      return (store, session);
    }

    test(
      'on another machine: only its token goes; the phone stays paired',
      () async {
        final (store, session) = await twoMachines();

        await session.authLost(server: b);

        expect(session.state, PairingState.paired);
        expect(session.lost, isFalse);
        expect(await DeviceTokenStore().read(), 'bbb_a');
        expect(await DeviceTokenStore.forServer(a).read(), 'bbb_a');
        expect(await DeviceTokenStore.forServer(b).read(), isNull);
        // Still listed, to pair again.
        expect(await store.machines(), hasLength(2));
      },
    );

    test(
      'on the active machine: back to pairing; the others keep theirs',
      () async {
        final (store, session) = await twoMachines();

        await session.authLost(revoked: true, server: a);

        expect(session.state, PairingState.unpaired);
        expect(session.revoked, isTrue);
        expect(await DeviceTokenStore().read(), isNull);
        expect(await DeviceTokenStore.forServer(a).read(), isNull);
        expect(await DeviceTokenStore.forServer(b).read(), 'bbb_b');
        expect(await store.machines(), hasLength(2));
      },
    );
  });

  group('switching machines', () {
    late FakeAdapter http;
    late ProviderContainer container;

    setUp(() async {
      final store = ServerStore();
      await store.addMachine(
        const PairedMachine(url: a, deviceId: 'dev1'),
        'bbb_a',
      );
      await store.addMachine(
        const PairedMachine(url: b, deviceId: 'dev7'),
        'bbb_b',
      );
      await store.write(url: a, deviceId: 'dev1');
      await DeviceTokenStore().write('bbb_a');
      http = FakeAdapter((o, _) => jsonBody(200, {'ok': true}));
      container = ProviderContainer(
        overrides: [
          memoryDatabaseOverride,
          flavorProvider.overrideWithValue(Flavor.foss),
          pushServiceProvider.overrideWithValue(fakePushService()),
          machineHttpAdapterProvider.overrideWithValue(http),
        ],
      );
      addTearDown(container.dispose);
    });

    Future<void> call() async {
      final dio = container.read(companionDioProvider)
        ..httpClientAdapter = http;
      await dio.get<Object?>('/machine');
    }

    test('changes the base URL and the token every request carries', () async {
      expect(await container.read(serverUrlProvider.future), a);
      await call();
      expect(http.requests.last.uri.toString(), '$a/machine');
      expect(http.sentHeaders.last['Authorization'], 'Bearer bbb_a');

      expect(await container.read(machineSwitcherProvider).activate(b), isTrue);

      expect(container.read(serverUrlProvider).value, b);
      await call();
      expect(http.requests.last.uri.toString(), '$b/machine');
      expect(http.sentHeaders.last['Authorization'], 'Bearer bbb_b');
      // The active slot (what the background handlers read) moved too.
      expect(await ServerStore().readUrl(), b);
      expect(await ServerStore().readDeviceId(), 'dev7');
      expect(await DeviceTokenStore().read(), 'bbb_b');
      expect(container.read(deviceSessionProvider).state, PairingState.paired);
    });

    test('a machine without its token cannot be made active', () async {
      await ServerStore().forgetToken(b);
      expect(
        await container.read(machineSwitcherProvider).activate(b),
        isFalse,
      );
      expect(await ServerStore().readUrl(), a);
    });

    test('a 401 from the active machine leaves the other paired', () async {
      await container.read(serverUrlProvider.future);
      final session = container.read(deviceSessionProvider);
      await session.load();
      http = FakeAdapter((o, _) => jsonBody(401, {'code': 'unauthorized'}));
      await expectLater(call(), throwsA(isA<DioException>()));
      await pumpEventQueue();

      expect(session.state, PairingState.unpaired);
      expect(await DeviceTokenStore.forServer(a).read(), isNull);
      expect(await DeviceTokenStore.forServer(b).read(), 'bbb_b');
      // The other machine can be picked up again without pairing.
      http = FakeAdapter((o, _) => jsonBody(200, {'ok': true}));
      expect(await container.read(machineSwitcherProvider).activate(b), isTrue);
      expect(session.state, PairingState.paired);
    });

    test(
      'forgetting the active machine revokes it there and moves on',
      () async {
        await container.read(serverUrlProvider.future);
        await container.read(machineSwitcherProvider).forget(a);

        expect(
          http.requests.any(
            (r) =>
                r.method == 'DELETE' && r.uri.toString() == '$a/devices/dev1',
          ),
          isTrue,
        );
        expect([for (final m in await ServerStore().machines()) m.url], [b]);
        expect(container.read(serverUrlProvider).value, b);
        expect(await DeviceTokenStore().read(), 'bbb_b');
      },
    );

    test('forgetting the last machine goes back to pairing', () async {
      await container.read(serverUrlProvider.future);
      final switcher = container.read(machineSwitcherProvider);
      await switcher.forget(b);
      await switcher.forget(a);

      expect(await ServerStore().machines(), isEmpty);
      expect(container.read(serverUrlProvider).value, isNull);
      expect(
        container.read(deviceSessionProvider).state,
        PairingState.unpaired,
      );
      expect(container.read(deviceSessionProvider).lost, isFalse);
    });
  });
}
