import 'dart:convert';

import 'package:botbotbot/core/auth/device_session.dart';
import 'package:botbotbot/core/auth/device_token_store.dart';
import 'package:botbotbot/core/flavor/flavor.dart';
import 'package:botbotbot/core/push/push_providers.dart';
import 'package:botbotbot/data/remote/providers.dart';
import 'package:botbotbot/features/machine/application/machine_providers.dart';
import 'package:botbotbot/hermes/auth/hermes_credential.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../test_support/memory_db.dart';
import '../../../test_support/push_fakes.dart';

const a = 'https://a.test';
const b = 'https://b.test';

/// A deployment-token sign-in: signing out of it calls nothing.
String _signIn(String token) =>
    HermesCredential(kind: HermesSignInKind.token, accessToken: token).encode();

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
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
      'a phone from the single-machine days keeps it, as a companion machine',
      () async {
        storage({
          ServerStore.urlKey: a,
          ServerStore.deviceIdKey: 'dev1',
          DeviceTokenStore.key: 'bbb_a',
        });

        final machines = await ServerStore().machines();

        expect(machines.single.url, a);
        expect(machines.single.companion, isTrue);
        expect(secure[DeviceTokenStore.keyFor(a)], 'bbb_a');
        expect(listed(), [
          {'url': a},
        ]);
        // Once: the list is read from now on.
        expect((await ServerStore().machines()).single.url, a);
      },
    );

    test('a phone with no machine lists none', () async {
      expect(await ServerStore().machines(), isEmpty);
      expect(listed(), isEmpty);
    });

    test('a machine saved by an older app keeps its fields', () async {
      storage({
        ServerStore.machinesKey: jsonEncode([
          {'url': a, 'deviceId': 'dev1', 'name': 'mac-mini'},
          {'url': b, 'kind': 'hermes'},
        ]),
      });
      final machines = await ServerStore().machines();
      expect(machines.first.companion, isTrue);
      expect(machines.first.name, 'mac-mini');
      expect(machines.last.hermes, isTrue);
    });

    test('the active machine reads its sign-in from the old slot', () async {
      storage({ServerStore.urlKey: a, DeviceTokenStore.key: 'x'});
      expect(await DeviceTokenStore.forServer(a).read(), 'x');
      expect(await DeviceTokenStore.forServer(b).read(), isNull);
    });

    test('adding a second machine keeps the first', () async {
      final store = ServerStore();
      await store.addMachine(
        const PairedMachine(url: a, hermes: true),
        _signIn('a'),
      );
      await store.setName(a, 'mac-mini');
      await store.addMachine(
        const PairedMachine(url: b, hermes: true),
        _signIn('b'),
      );

      final machines = await store.machines();
      expect([for (final m in machines) m.url], [a, b]);
      expect(machines.first.name, 'mac-mini');
      expect(await DeviceTokenStore.forServer(b).read(), _signIn('b'));

      // Adding [a] again replaces its entry and keeps its name.
      await store.addMachine(
        const PairedMachine(url: a, hermes: true),
        _signIn('a2'),
      );
      final again = await store.machines();
      expect(again, hasLength(2));
      expect(again.first.name, 'mac-mini');
      expect(await DeviceTokenStore.forServer(a).read(), _signIn('a2'));
    });

    test('removing the active machine clears the active slot', () async {
      final store = ServerStore();
      await store.addMachine(
        const PairedMachine(url: a, hermes: true),
        _signIn('a'),
      );
      await store.addMachine(
        const PairedMachine(url: b, hermes: true),
        _signIn('b'),
      );
      await store.write(url: a);
      await DeviceTokenStore().write(_signIn('a'));

      await store.remove(a);

      expect([for (final m in await store.machines()) m.url], [b]);
      expect(await store.readUrl(), isNull);
      expect(await DeviceTokenStore().read(), isNull);
      expect(await DeviceTokenStore.forServer(a).read(), isNull);
      expect(await DeviceTokenStore.forServer(b).read(), _signIn('b'));
    });
  });

  group('signed out', () {
    Future<(ServerStore, DeviceSession)> twoMachines() async {
      final store = ServerStore();
      await store.addMachine(
        const PairedMachine(url: a, hermes: true),
        _signIn('a'),
      );
      await store.addMachine(
        const PairedMachine(url: b, hermes: true),
        _signIn('b'),
      );
      await store.write(url: a);
      final session = DeviceSession(DeviceTokenStore(), store);
      await session.storeToken(_signIn('a'));
      addTearDown(session.dispose);
      return (store, session);
    }

    test('on another machine: only its sign-in goes', () async {
      final (store, session) = await twoMachines();

      await session.authLost(server: b);

      expect(session.state, PairingState.paired);
      expect(session.lost, isFalse);
      expect(await DeviceTokenStore().read(), _signIn('a'));
      expect(await DeviceTokenStore.forServer(b).read(), isNull);
      // Still listed, to sign in again.
      expect(await store.machines(), hasLength(2));
    });

    test(
      'on the active machine: back to sign-in; the others keep theirs',
      () async {
        final (store, session) = await twoMachines();

        await session.authLost(server: a);

        expect(session.state, PairingState.unpaired);
        expect(session.lost, isTrue);
        expect(await DeviceTokenStore().read(), isNull);
        expect(await DeviceTokenStore.forServer(a).read(), isNull);
        expect(await DeviceTokenStore.forServer(b).read(), _signIn('b'));
        expect(await store.machines(), hasLength(2));
      },
    );
  });

  ProviderContainer container() {
    final c = ProviderContainer(
      overrides: [
        memoryDatabaseOverride,
        flavorProvider.overrideWithValue(Flavor.foss),
        pushServiceProvider.overrideWithValue(fakePushService()),
      ],
    );
    addTearDown(c.dispose);
    return c;
  }

  group('switching machines', () {
    late ProviderContainer c;

    setUp(() async {
      final store = ServerStore();
      await store.addMachine(
        const PairedMachine(url: a, hermes: true),
        _signIn('a'),
      );
      await store.addMachine(
        const PairedMachine(url: b, hermes: true),
        _signIn('b'),
      );
      await store.write(url: a);
      await DeviceTokenStore().write(_signIn('a'));
      c = container();
    });

    test('moves the address, the machine and the active slot', () async {
      expect(await c.read(serverUrlProvider.future), a);
      expect(c.read(activeHermesMachineProvider)?.address, a);
      expect(c.read(apiDioProvider).options.baseUrl, a);

      expect(await c.read(machineSwitcherProvider).activate(b), isTrue);

      expect(c.read(serverUrlProvider).value, b);
      expect(c.read(activeHermesMachineProvider)?.address, b);
      expect(c.read(apiDioProvider).options.baseUrl, b);
      // The active slot (what the background handlers read) moved too.
      expect(await ServerStore().readUrl(), b);
      expect(await DeviceTokenStore().read(), _signIn('b'));
      expect(c.read(deviceSessionProvider).state, PairingState.paired);
    });

    test('a machine without its sign-in cannot be made active', () async {
      await ServerStore().forgetToken(b);
      expect(await c.read(machineSwitcherProvider).activate(b), isFalse);
      expect(await ServerStore().readUrl(), a);
    });

    test('forgetting the active machine signs out and moves on', () async {
      await c.read(serverUrlProvider.future);
      await c.read(machineSwitcherProvider).forget(a);

      expect([for (final m in await ServerStore().machines()) m.url], [b]);
      expect(c.read(serverUrlProvider).value, b);
      expect(await DeviceTokenStore().read(), _signIn('b'));
      expect(await DeviceTokenStore.forServer(a).read(), isNull);
    });

    test('forgetting the last machine goes back to adding one', () async {
      await c.read(serverUrlProvider.future);
      final switcher = c.read(machineSwitcherProvider);
      await switcher.forget(b);
      await switcher.forget(a);

      expect(await ServerStore().machines(), isEmpty);
      expect(c.read(serverUrlProvider).value, isNull);
      expect(c.read(deviceSessionProvider).state, PairingState.unpaired);
      expect(c.read(deviceSessionProvider).lost, isFalse);
    });
  });

  group('a companion machine saved by an older app', () {
    setUp(() {
      storage({
        ServerStore.machinesKey: jsonEncode([
          {'url': a, 'deviceId': 'dev1', 'name': 'mac-mini'},
        ]),
        ServerStore.urlKey: a,
        ServerStore.deviceIdKey: 'dev1',
        DeviceTokenStore.key: 'bbb_a',
        DeviceTokenStore.keyFor(a): 'bbb_a',
      });
    });

    test('is not active: the app goes to adding a machine', () async {
      final c = container();
      final session = c.read(deviceSessionProvider);
      await session.load();

      expect(session.state, PairingState.unpaired);
      expect(session.lost, isFalse);
      expect(await c.read(serverUrlProvider.future), isNull);
      expect(c.read(activeHermesMachineProvider), isNull);
    });

    test('cannot be made active, and is probed as "add it again"', () async {
      final c = container();
      expect(await c.read(machineSwitcherProvider).activate(a), isFalse);
      expect(
        (await c.read(machineProbeProvider(a).future)).reach,
        MachineReach.companion,
      );
    });

    test('is forgotten on the phone only', () async {
      final c = container();
      await c.read(machineSwitcherProvider).forget(a);

      expect(await ServerStore().machines(), isEmpty);
      expect(await ServerStore().readUrl(), isNull);
      expect(secure[DeviceTokenStore.key], isNull);
      expect(secure[DeviceTokenStore.keyFor(a)], isNull);
    });

    test('stays listed next to a Hermes machine added after', () async {
      final store = ServerStore();
      await store.addMachine(
        const PairedMachine(url: b, hermes: true),
        _signIn('b'),
      );
      await store.write(url: b);
      final c = container();
      final session = c.read(deviceSessionProvider);
      await session.load();
      expect(session.state, PairingState.paired);
      expect(await c.read(serverUrlProvider.future), b);
      final machines = await c.read(pairedMachinesProvider.future);
      expect([for (final m in machines) m.companion], [true, false]);
    });
  });
}
