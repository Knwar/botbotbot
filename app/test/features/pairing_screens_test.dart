import 'dart:async';

import 'package:botbotbot/app/app.dart';
import 'package:botbotbot/app/router.dart';
import 'package:botbotbot/core/auth/device_session.dart';
import 'package:botbotbot/core/auth/device_token_store.dart';
import 'package:botbotbot/core/flavor/flavor.dart';
import 'package:botbotbot/core/push/push_providers.dart';
import 'package:botbotbot/data/remote/companion_gateway.dart';
import 'package:botbotbot/data/remote/device_directory.dart';
import 'package:botbotbot/data/remote/providers.dart';
import 'package:botbotbot/features/pairing/presentation/pairing_screen.dart';
import 'package:botbotbot/hermes/auth/hermes_credential.dart';
import 'package:botbotbot/hermes/hermes_errors.dart';
import 'package:botbotbot/hermes/hermes_providers.dart';
import 'package:botbotbot/features/pairing/presentation/qr_scanner.dart';
import 'package:botbotbot/hermes/push/push_relay_settings.dart';
import 'package:companion_api/companion_api.dart' show Device, Scope;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../test_support/push_fakes.dart';
import '../../test_support/memory_db.dart';
import '../hermes/support/fake_hermes.dart';

class _FakeDevices implements DeviceDirectory {
  List<Device> devices = [];
  Object? listError;
  Object? revokeError;
  final revoked = <String>[];

  @override
  Future<List<Device>> listDevices() async {
    final e = listError;
    if (e != null) throw e;
    return [
      for (final d in devices)
        if (revoked.contains(d.id)) _revokedCopy(d) else d,
    ];
  }

  @override
  Future<void> revokeDevice(String id) async {
    final e = revokeError;
    if (e != null) throw e;
    revoked.add(id);
  }

  Device _revokedCopy(Device d) => Device(
    id: d.id,
    name: d.name,
    platform: d.platform,
    scopes: d.scopes,
    createdAt: d.createdAt,
    lastSeenAt: d.lastSeenAt,
    rotatedAt: null,
    revokedAt: DateTime.utc(2026, 1, 2),
  );
}

Device _device(String id, String name, {String platform = 'android'}) => Device(
  id: id,
  name: name,
  platform: platform,
  scopes: const [Scope.chat],
  createdAt: DateTime.utc(2026, 1, 1),
  lastSeenAt: id == 'd2' ? null : DateTime.utc(2026, 1, 3),
  rotatedAt: null,
  revokedAt: null,
);

/// What deploy/setup.sh puts in a Caddy machine's QR code.
const setupLink =
    'botbotbot://hermes?u=https%3A%2F%2Fh.example.com'
    '&relay=https%3A%2F%2Frelay.example.com'
    '&ntfy=https%3A%2F%2Fntfy.example.com%2F'
    '&hermes_relay=http%3A%2F%2F127.0.0.1%3A8088&relay_token=tok-1';

void main() {
  late FakeHermes hermes;
  late FakeHermesAdapter adapter;
  late _FakeDevices devices;
  late List<Uri> opened;
  late ProviderContainer container;

  Future<void> pump(
    WidgetTester tester, {
    required bool paired,
    Map<String, String> stored = const {},
  }) async {
    // A phone screen (Pixel-sized), not the default 800x600.
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.75;
    addTearDown(tester.view.reset);
    // ignore: invalid_use_of_visible_for_testing_member
    FlutterSecureStorage.setMockInitialValues({
      if (paired) DeviceTokenStore.key: 'bbb_old',
      ...stored,
    });
    hermes = FakeHermes();
    adapter = FakeHermesAdapter(hermes);
    opened = [];
    devices = _FakeDevices()
      ..devices = [_device('d1', 'Pixel'), _device('d2', 'Old tablet')];
    container = ProviderContainer(
      overrides: [
        memoryDatabaseOverride,
        flavorProvider.overrideWithValue(Flavor.foss),
        pushServiceProvider.overrideWithValue(fakePushService()),
        hermesHttpAdapterProvider.overrideWithValue(adapter),
        // No socket in widget tests: the home screen's calls fail fast.
        hermesSocketConnectorProvider.overrideWithValue(
          (uri) async => throw const HermesUnreachable('no socket in tests'),
        ),
        hermesBrowserProvider.overrideWithValue((uri) async {
          opened.add(uri);
          throw const HermesSignInCancelled();
        }),
        deviceDirectoryProvider.overrideWith((ref) => devices),
        deviceIdProvider.overrideWith((ref) async => 'd1'),
        qrScannerBuilderProvider.overrideWithValue(
          (context, onCode) => Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextButton(
                  onPressed: () => onCode(
                    'botbotbot://hermes?u=https%3A%2F%2Fh.example.com',
                  ),
                  child: const Text('fake scan good'),
                ),
                TextButton(
                  onPressed: () => onCode(setupLink),
                  child: const Text('fake scan setup'),
                ),
                TextButton(
                  onPressed: () => onCode('hello'),
                  child: const Text('fake scan bad'),
                ),
              ],
            ),
          ),
        ),
      ],
    );
    addTearDown(container.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const BotbotbotApp(),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> enterAddress(
    WidgetTester tester, [
    String address = 'h.example.com',
  ]) async {
    await tester.enterText(
      find.byKey(const ValueKey('hermes-address')),
      address,
    );
    await tester.tap(find.widgetWithText(FilledButton, 'Continue'));
    await tester.pumpAndSettle();
  }

  Future<void> enterPassword(
    WidgetTester tester, {
    String username = 'admin',
    String password = 'secret-pw',
  }) async {
    await tester.enterText(
      find.byKey(const ValueKey('hermes-username')),
      username,
    );
    await tester.enterText(
      find.byKey(const ValueKey('hermes-password')),
      password,
    );
    await tester.tap(find.widgetWithText(FilledButton, 'Sign in'));
    await tester.pumpAndSettle();
  }

  Future<void> openScanner(WidgetTester tester) async {
    await tester.tap(find.text('Scan QR code'));
    await tester.pumpAndSettle();
  }

  /// Ends the test with the app gone, so the Hermes machine's socket and
  /// timers stop. Waits out the retry back-off of calls home made against
  /// the fake (up to a few seconds, with jitter).
  Future<void> leave(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    container.dispose();
    for (var i = 0; i < 30; i++) {
      await tester.pump(const Duration(seconds: 1));
    }
  }

  String location() => container
      .read(routerProvider)
      .routerDelegate
      .currentConfiguration
      .uri
      .path;

  group('add a Hermes machine', () {
    testWidgets('an unpaired phone lands on it; the scanner opens', (
      tester,
    ) async {
      await pump(tester, paired: false);
      expect(find.text('Add a Hermes machine'), findsOneWidget);
      expect(find.text('fake scan good'), findsNothing);
      await openScanner(tester);
      expect(find.text('fake scan good'), findsOneWidget);
      expect(find.text('You were signed out'), findsNothing);
    });

    testWidgets('an address leads to the sign-in Hermes offers', (
      tester,
    ) async {
      await pump(tester, paired: false);
      await enterAddress(tester);

      expect(find.text('Sign in to Hermes'), findsOneWidget);
      expect(find.text('h.example.com · Hermes 1.0.3'), findsOneWidget);
      expect(find.byKey(const ValueKey('hermes-username')), findsOneWidget);
      expect(find.text('Sign in with Company account'), findsOneWidget);
      expect(find.text('Use an access token instead'), findsOneWidget);
      expect(hermes.calls, ['GET /api/status', 'GET /api/auth/providers']);

      await tester.tap(find.text('Use another address'));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('hermes-address')), findsOneWidget);
    });

    testWidgets('signs in with a password and opens home', (tester) async {
      await pump(tester, paired: false);
      await enterAddress(tester);
      await enterPassword(tester);

      expect(location(), Routes.home);
      final machines = await ServerStore().machines();
      expect(machines.single.url, 'https://h.example.com');
      expect(machines.single.hermes, isTrue);
      expect(await ServerStore().readUrl(), 'https://h.example.com');
      final c = HermesCredential.decode(await DeviceTokenStore().read());
      expect(hermes.sessions.containsKey(c!.accessToken), isTrue);
      expect(container.read(deviceSessionProvider).state, PairingState.paired);
      await leave(tester);
    });

    testWidgets('a refused password is explained (error)', (tester) async {
      await pump(tester, paired: false);
      await enterAddress(tester);
      await enterPassword(tester, password: 'wrong');

      expect(
        find.text('Hermes did not accept that username and password.'),
        findsOneWidget,
      );
      expect(find.text('Something went wrong'), findsOneWidget);
      expect(await ServerStore().machines(), isEmpty);
    });

    testWidgets('empty fields are not sent', (tester) async {
      await pump(tester, paired: false);
      await enterAddress(tester);
      hermes.calls.clear();
      await enterPassword(tester, username: '', password: '');

      expect(find.text('Enter your username and password.'), findsOneWidget);
      expect(hermes.calls, isEmpty);
    });

    testWidgets('too many tries is explained', (tester) async {
      await pump(tester, paired: false);
      await enterAddress(tester);
      hermes.rateLimited = true;
      await enterPassword(tester);
      expect(
        find.text('Too many tries. Wait a minute and try again.'),
        findsOneWidget,
      );
    });

    testWidgets('signs in with an access token', (tester) async {
      await pump(tester, paired: false);
      await enterAddress(tester);
      await tester.tap(find.text('Use an access token instead'));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byKey(const ValueKey('hermes-token')),
        'wrong-token',
      );
      await tester.tap(find.widgetWithText(FilledButton, 'Sign in'));
      await tester.pumpAndSettle();
      expect(find.text('Hermes did not accept that token.'), findsOneWidget);

      await tester.enterText(
        find.byKey(const ValueKey('hermes-token')),
        hermes.deploymentToken,
      );
      await tester.tap(find.widgetWithText(FilledButton, 'Sign in'));
      await tester.pumpAndSettle();
      expect(location(), Routes.home);
      final c = HermesCredential.decode(await DeviceTokenStore().read());
      expect(c!.kind, HermesSignInKind.token);
      await leave(tester);
    });

    testWidgets('a browser sign-in that is not finished is explained', (
      tester,
    ) async {
      await pump(tester, paired: false);
      await enterAddress(tester);
      await tester.runAsync(() async {
        await tester.tap(find.text('Sign in with Company account'));
        for (var i = 0; i < 50 && opened.isEmpty; i++) {
          await Future<void>.delayed(const Duration(milliseconds: 10));
        }
        // The loopback listener closes (real I/O).
        await Future<void>.delayed(const Duration(milliseconds: 200));
      });
      await tester.pumpAndSettle();

      expect(opened.single.path, '/auth/native/authorize');
      expect(opened.single.queryParameters['provider'], 'oidc');
      expect(
        find.text('The sign-in in the browser was not finished. Try again.'),
        findsOneWidget,
      );
    });

    testWidgets('a scanned QR leads to sign-in', (tester) async {
      await pump(tester, paired: false);
      await openScanner(tester);
      await tester.tap(find.text('fake scan good'));
      await tester.pumpAndSettle();
      expect(find.text('h.example.com · Hermes 1.0.3'), findsOneWidget);
    });

    testWidgets('a setup QR keeps its relay and ntfy for the machine', (
      tester,
    ) async {
      await pump(tester, paired: false);
      await openScanner(tester);
      await tester.tap(find.text('fake scan setup'));
      await tester.pumpAndSettle();
      expect(find.text('h.example.com · Hermes 1.0.3'), findsOneWidget);
      // Nothing is kept before the sign-in.
      expect(
        (await PushRelaySettingsStore().read('https://h.example.com')).ntfy,
        'https://h.example.com:8443',
      );
      await enterPassword(tester);

      expect(location(), Routes.home);
      final s = await PushRelaySettingsStore().read('https://h.example.com');
      expect(s.phoneRelay, 'https://relay.example.com');
      expect(s.hermesRelay, 'http://127.0.0.1:8088');
      expect(s.ntfy, 'https://ntfy.example.com');
      expect(s.registerToken, 'tok-1');
      await leave(tester);
    });

    testWidgets('a setup link pasted as the address works like the QR', (
      tester,
    ) async {
      await pump(tester, paired: false);
      await enterAddress(tester, setupLink);
      expect(find.text('h.example.com · Hermes 1.0.3'), findsOneWidget);
      await enterPassword(tester);

      final s = await PushRelaySettingsStore().read('https://h.example.com');
      expect(s.ntfy, 'https://ntfy.example.com');
      await leave(tester);
    });

    testWidgets('a QR that holds no address is explained', (tester) async {
      await pump(tester, paired: false);
      await openScanner(tester);
      await tester.tap(find.text('fake scan bad'));
      await tester.pumpAndSettle();

      expect(
        find.text('That QR code does not hold a Hermes address.'),
        findsOneWidget,
      );
      expect(hermes.calls, isEmpty);
    });

    testWidgets('a failed QR is not tried again until Scan again', (
      tester,
    ) async {
      await pump(tester, paired: false);
      hermes.notHermes = true;
      await openScanner(tester);
      await tester.tap(find.text('fake scan good'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('fake scan good'));
      await tester.pumpAndSettle();
      expect(hermes.calls.where((c) => c == 'GET /api/status'), hasLength(1));
      await tester.tap(find.text('Scan again'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('fake scan good'));
      await tester.pumpAndSettle();
      expect(hermes.calls.where((c) => c == 'GET /api/status'), hasLength(2));
    });

    testWidgets('an address that is not Hermes is explained', (tester) async {
      await pump(tester, paired: false);
      hermes.notHermes = true;
      await enterAddress(tester);
      expect(
        find.text(
          'That address answered, but not as Hermes. Check the address, '
          'and that Web Access is on.',
        ),
        findsOneWidget,
      );
    });

    testWidgets('an old Hermes names its version', (tester) async {
      await pump(tester, paired: false);
      hermes.version = '0.9.1';
      await enterAddress(tester);
      expect(
        find.text(
          'This Hermes is version 0.9.1. The app needs 1.0.3 or newer.',
        ),
        findsOneWidget,
      );
    });

    testWidgets('no connection shows the offline state', (tester) async {
      await pump(tester, paired: false);
      adapter.offline = true;
      await enterAddress(tester);
      expect(find.text("You're offline"), findsOneWidget);
      expect(
        find.text(
          'Could not reach Hermes. Check the address and your connection.',
        ),
        findsOneWidget,
      );
    });

    testWidgets('shows a spinner while looking (loading)', (tester) async {
      await pump(tester, paired: false);
      final gate = adapter.gate = Completer<void>();
      await tester.enterText(
        find.byKey(const ValueKey('hermes-address')),
        'h.example.com',
      );
      await tester.tap(find.widgetWithText(FilledButton, 'Continue'));
      await tester.pump();

      expect(find.text('Looking for Hermes…'), findsOneWidget);
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      gate.complete();
      await tester.pumpAndSettle();
      expect(find.text('Sign in to Hermes'), findsOneWidget);
    });

    testWidgets('an invalid address is not sent', (tester) async {
      await pump(tester, paired: false);
      await enterAddress(tester, '');
      expect(
        find.text('Enter the address of your Hermes, like hermes.example.com.'),
        findsOneWidget,
      );
      expect(hermes.calls, isEmpty);
    });

    testWidgets('lists the machines added before: Use, or Sign in again', (
      tester,
    ) async {
      // The active machine's sign-in ended; another is still signed in.
      await pump(
        tester,
        paired: false,
        stored: {
          ServerStore.urlKey: 'https://a.example.com',
          ServerStore.machinesKey:
              '[{"url":"https://a.example.com","name":"mac-mini",'
              '"kind":"hermes"},'
              '{"url":"https://b.example.com","name":"studio"}]',
          DeviceTokenStore.keyFor('https://b.example.com'): 'bbb_b',
        },
      );

      expect(find.text('YOUR MACHINES'), findsOneWidget);
      expect(find.text('mac-mini'), findsOneWidget);
      expect(find.text('Signed out · sign in again'), findsOneWidget);
      expect(find.text('studio'), findsOneWidget);
      expect(find.text('ADD A MACHINE'), findsOneWidget);

      // Sign in again goes to the sign-in for its address.
      await tester.tap(find.widgetWithText(FilledButton, 'Sign in again'));
      await tester.pumpAndSettle();
      expect(find.text('a.example.com · Hermes 1.0.3'), findsOneWidget);
      await tester.tap(find.text('Use another address'));
      await tester.pumpAndSettle();

      // Use switches to the other machine, without signing in.
      await tester.tap(find.widgetWithText(FilledButton, 'Use'));
      await tester.pumpAndSettle();
      expect(location(), Routes.home);
      expect(await DeviceTokenStore().read(), 'bbb_b');
      expect(await ServerStore().readUrl(), 'https://b.example.com');
    });

    testWidgets('a lost sign-in returns here with a banner', (tester) async {
      await pump(tester, paired: true);
      expect(location(), Routes.home);

      await container.read(deviceSessionProvider).authLost();
      await tester.pumpAndSettle();

      expect(find.text('You were signed out'), findsOneWidget);
      expect(find.text('Sign in again to continue.'), findsOneWidget);
    });

    testWidgets('a revoked companion phone keeps its own banner', (
      tester,
    ) async {
      await pump(tester, paired: true);
      await container.read(deviceSessionProvider).authLost(revoked: true);
      await tester.pumpAndSettle();
      expect(find.text('This phone was removed'), findsOneWidget);
    });

    testWidgets('the guide says what the machine needs', (tester) async {
      await pump(tester, paired: false);
      await tester.tap(find.text('No Hermes yet? Read the setup guide'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Turn on Web Access'), findsOneWidget);
    });
  });

  group('devices screen', () {
    Future<void> openDevices(WidgetTester tester) async {
      await tester.tap(find.text('Settings'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Devices'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Devices'));
      await tester.pumpAndSettle();
    }

    testWidgets('lists devices and marks this phone', (tester) async {
      await pump(tester, paired: true);
      await openDevices(tester);

      expect(find.text('Pixel (This phone)'), findsOneWidget);
      expect(find.text('Old tablet'), findsOneWidget);
      expect(find.text('Never seen'), findsNothing);
      expect(find.textContaining('android · Never seen'), findsOneWidget);
      expect(find.text('Revoke'), findsNWidgets(2));
    });

    testWidgets('revokes another device after confirming', (tester) async {
      await pump(tester, paired: true);
      await openDevices(tester);

      await tester.tap(
        find.descendant(
          of: find.byKey(const ValueKey('device-d2')),
          matching: find.text('Revoke'),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Revoke Old tablet?'), findsOneWidget);
      await tester.tap(find.widgetWithText(FilledButton, 'Revoke'));
      await tester.pumpAndSettle();

      expect(devices.revoked, ['d2']);
      expect(find.text('Revoked'), findsOneWidget);
      expect(find.text('Pixel (This phone)'), findsOneWidget);
    });

    testWidgets('cancel keeps the device', (tester) async {
      await pump(tester, paired: true);
      await openDevices(tester);
      await tester.tap(
        find.descendant(
          of: find.byKey(const ValueKey('device-d2')),
          matching: find.text('Revoke'),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(devices.revoked, isEmpty);
    });

    testWidgets('revoking this phone goes back to pairing', (tester) async {
      await pump(tester, paired: true);
      await openDevices(tester);
      await tester.tap(
        find.descendant(
          of: find.byKey(const ValueKey('device-d1')),
          matching: find.text('Revoke'),
        ),
      );
      await tester.pumpAndSettle();
      expect(
        find.text('This phone is signed out and goes back to pairing.'),
        findsOneWidget,
      );
      await tester.tap(find.widgetWithText(FilledButton, 'Revoke'));
      await tester.pumpAndSettle();

      expect(devices.revoked, ['d1']);
      expect(find.text('This phone was removed'), findsOneWidget);
      expect(
        container.read(deviceSessionProvider).state,
        PairingState.unpaired,
      );
    });

    testWidgets('a failed revoke says so and keeps the list', (tester) async {
      await pump(tester, paired: true);
      await openDevices(tester);
      devices.revokeError = const TransientError();
      await tester.tap(
        find.descendant(
          of: find.byKey(const ValueKey('device-d2')),
          matching: find.text('Revoke'),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Revoke'));
      await tester.pumpAndSettle();

      expect(
        find.text('Could not revoke the device. Try again.'),
        findsOneWidget,
      );
      expect(find.text('Old tablet'), findsOneWidget);
    });

    testWidgets('empty list', (tester) async {
      await pump(tester, paired: true);
      devices.devices = [];
      await openDevices(tester);
      expect(find.text('No devices'), findsOneWidget);
    });

    testWidgets('error then retry', (tester) async {
      await pump(tester, paired: true);
      devices.listError = const TransientError();
      await openDevices(tester);
      expect(find.text('Something went wrong'), findsOneWidget);

      devices.listError = null;
      await tester.tap(find.text('Try again'));
      await tester.pumpAndSettle();
      expect(find.text('Old tablet'), findsOneWidget);
    });

    testWidgets('offline state', (tester) async {
      await pump(tester, paired: true);
      devices.listError = const OfflineError();
      await openDevices(tester);
      expect(find.text("You're offline"), findsOneWidget);
    });
  });
}
