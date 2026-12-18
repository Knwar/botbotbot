import 'dart:async';

import 'package:botbotbot/app/app.dart';
import 'package:botbotbot/app/router.dart';
import 'package:botbotbot/core/auth/device_session.dart';
import 'package:botbotbot/core/auth/device_token_store.dart';
import 'package:botbotbot/core/auth/pairing_link.dart';
import 'package:botbotbot/core/flavor/flavor.dart';
import 'package:botbotbot/core/push/push_providers.dart';
import 'package:botbotbot/core/network/failure.dart';
import 'package:botbotbot/data/remote/companion_gateway.dart';
import 'package:botbotbot/data/remote/device_directory.dart';
import 'package:botbotbot/data/remote/providers.dart';
import 'package:botbotbot/features/pairing/data/pairing_service.dart';
import 'package:botbotbot/features/pairing/presentation/qr_scanner.dart';
import 'package:companion_api/companion_api.dart' show Device, Scope;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../test_support/push_fakes.dart';
import '../../test_support/memory_db.dart';

class _FakePairing implements PairingService {
  _FakePairing(this.session);
  final DeviceSession session;
  Future<PairingOutcome> Function(PairingLink link)? handler;
  final links = <PairingLink>[];
  final names = <String>[];

  @override
  Future<PairingOutcome> pair(
    PairingLink link, {
    required String deviceName,
    required String platform,
  }) async {
    links.add(link);
    names.add(deviceName);
    final h = handler;
    if (h != null) return h(link);
    await session.storeToken('bbb_new');
    return const Paired();
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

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

void main() {
  late _FakePairing pairing;
  late _FakeDevices devices;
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
    devices = _FakeDevices()
      ..devices = [_device('d1', 'Pixel'), _device('d2', 'Old tablet')];
    container = ProviderContainer(
      overrides: [
        memoryDatabaseOverride,
        flavorProvider.overrideWithValue(Flavor.foss),
        pushServiceProvider.overrideWithValue(fakePushService()),
        pairingServiceProvider.overrideWith(
          (ref) => pairing = _FakePairing(ref.watch(deviceSessionProvider)),
        ),
        deviceDirectoryProvider.overrideWith((ref) => devices),
        deviceIdProvider.overrideWith((ref) async => 'd1'),
        qrScannerBuilderProvider.overrideWithValue(
          (context, onCode) => Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextButton(
                  onPressed: () => onCode(
                    'botbotbot://pair?u=https%3A%2F%2Fbots.example.com&c=QR-CODE',
                  ),
                  child: const Text('fake scan good'),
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
    container.read(pairingServiceProvider); // builds the fake
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const BotbotbotApp(),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> enterForm(
    WidgetTester tester, {
    String url = 'bots.example.com',
    String code = 'AB-CD',
  }) async {
    await tester.enterText(
      find.widgetWithText(TextField, 'Companion address'),
      url,
    );
    await tester.enterText(
      find.widgetWithText(TextField, 'Pairing code'),
      code,
    );
    await tester.tap(find.widgetWithText(FilledButton, 'Connect'));
  }

  Future<void> openScanner(WidgetTester tester) async {
    await tester.tap(find.text('Scan pairing code'));
    await tester.pumpAndSettle();
  }

  String location() => container
      .read(routerProvider)
      .routerDelegate
      .currentConfiguration
      .uri
      .path;

  group('pairing screen', () {
    testWidgets('an unpaired phone lands on Connect; the scanner opens', (
      tester,
    ) async {
      await pump(tester, paired: false);
      expect(find.text('Connect your Hermes'), findsOneWidget);
      expect(find.text('fake scan good'), findsNothing);
      await openScanner(tester);
      expect(find.text('fake scan good'), findsOneWidget);
      expect(find.text('This phone was removed'), findsNothing);
    });

    testWidgets('pastes URL and code, pairs and opens home', (tester) async {
      await pump(tester, paired: false);
      await enterForm(tester);
      await tester.pumpAndSettle();

      expect(pairing.links.single.baseUrl, 'https://bots.example.com');
      expect(pairing.links.single.code, 'ABCD');
      expect(pairing.names.single, 'My phone');
      // Pairing leads into push setup; skipping it opens home.
      expect(find.text('Do this later'), findsOneWidget);
      await tester.tap(find.text('Do this later'));
      await tester.pumpAndSettle();
      expect(location(), Routes.home);
    });

    testWidgets('lists the machines paired before: Use, or Pair again', (
      tester,
    ) async {
      // The active machine's token was refused; another is still paired.
      await pump(
        tester,
        paired: false,
        stored: {
          ServerStore.urlKey: 'https://a.example.com',
          ServerStore.machinesKey:
              '[{"url":"https://a.example.com","name":"mac-mini"},'
              '{"url":"https://b.example.com","name":"studio"}]',
          DeviceTokenStore.keyFor('https://b.example.com'): 'bbb_b',
        },
      );

      expect(find.text('YOUR MACHINES'), findsOneWidget);
      expect(find.text('mac-mini'), findsOneWidget);
      expect(find.text('Signed out · pair again'), findsOneWidget);
      expect(find.text('studio'), findsOneWidget);
      expect(find.text('ADD A MACHINE'), findsOneWidget);

      // Pair again fills in its address for a new code.
      await tester.tap(find.widgetWithText(FilledButton, 'Pair again'));
      await tester.pumpAndSettle();
      expect(find.text('https://a.example.com'), findsWidgets);

      // Use switches to the other machine, without pairing.
      await tester.tap(find.widgetWithText(FilledButton, 'Use'));
      await tester.pumpAndSettle();
      expect(location(), Routes.home);
      expect(pairing.links, isEmpty);
      expect(await DeviceTokenStore().read(), 'bbb_b');
      expect(await ServerStore().readUrl(), 'https://b.example.com');
    });

    testWidgets('a scanned QR pairs', (tester) async {
      await pump(tester, paired: false);
      await openScanner(tester);
      await tester.tap(find.text('fake scan good'));
      await tester.pumpAndSettle();

      expect(pairing.links.single.code, 'QR-CODE'.replaceAll('-', ''));
      await tester.tap(find.text('Do this later'));
      await tester.pumpAndSettle();
      expect(location(), Routes.home);
    });

    testWidgets('a QR that is not a pairing code is explained', (tester) async {
      await pump(tester, paired: false);
      await openScanner(tester);
      await tester.tap(find.text('fake scan bad'));
      await tester.pumpAndSettle();

      expect(
        find.text('That QR code is not a botbotbot pairing code.'),
        findsOneWidget,
      );
      expect(pairing.links, isEmpty);
    });

    testWidgets('empty fields are not sent', (tester) async {
      await pump(tester, paired: false);
      await enterForm(tester, url: '', code: '');
      await tester.pumpAndSettle();

      expect(
        find.text('Enter the server address and the pairing code.'),
        findsOneWidget,
      );
      expect(pairing.links, isEmpty);
    });

    testWidgets('shows a spinner while pairing (loading)', (tester) async {
      await pump(tester, paired: false);
      final c = Completer<PairingOutcome>();
      pairing.handler = (_) => c.future;
      await enterForm(tester);
      await tester.pump();

      expect(find.text('Pairing…'), findsOneWidget);
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      c.complete(const UpdateNeeded());
      await tester.pumpAndSettle();
    });

    for (final (code, text) in [
      (
        'pairing_code_invalid',
        'That code is not right. Check it and try again.',
      ),
      (
        'pairing_code_used',
        'That code was already used. Ask your server for a new one.',
      ),
      (
        'pairing_code_expired',
        'That code has expired. Ask your server for a new one.',
      ),
    ]) {
      testWidgets('$code shows its message (error)', (tester) async {
        await pump(tester, paired: false);
        pairing.handler = (_) async => throw Unknown(code: code);
        await enterForm(tester);
        await tester.pumpAndSettle();
        expect(find.text(text), findsOneWidget);
        expect(find.text('Something went wrong'), findsOneWidget);
      });
    }

    testWidgets('a refused QR is not submitted again until Scan again', (
      tester,
    ) async {
      await pump(tester, paired: false);
      pairing.handler = (_) async =>
          throw const Unknown(code: 'pairing_code_used');
      await openScanner(tester);
      await tester.tap(find.text('fake scan good'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('fake scan good'));
      await tester.pumpAndSettle();
      expect(pairing.links, hasLength(1));
      await tester.tap(find.text('Scan again'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('fake scan good'));
      await tester.pumpAndSettle();
      expect(pairing.links, hasLength(2));
    });

    testWidgets('no connection shows the offline state', (tester) async {
      await pump(tester, paired: false);
      pairing.handler = (_) async => throw const Offline();
      await enterForm(tester);
      await tester.pumpAndSettle();
      expect(find.text("You're offline"), findsOneWidget);
    });

    testWidgets('too many tries is explained', (tester) async {
      await pump(tester, paired: false);
      pairing.handler = (_) async => throw const Busy();
      await enterForm(tester);
      await tester.pumpAndSettle();
      expect(
        find.text('Too many tries. Wait a minute and try again.'),
        findsOneWidget,
      );
    });

    testWidgets('update needed names the version', (tester) async {
      await pump(tester, paired: false);
      pairing.handler = (_) async => const UpdateNeeded(minAppVersion: '2.0.0');
      await enterForm(tester);
      await tester.pumpAndSettle();

      expect(find.text('Update needed'), findsOneWidget);
      expect(
        find.text(
          'This server needs app version 2.0.0 or newer. Update the app and pair again.',
        ),
        findsOneWidget,
      );
      await tester.tap(find.text('Try again'));
      await tester.pumpAndSettle();
      expect(find.text('Companion address'), findsOneWidget);
    });

    testWidgets('a revoked token returns to pairing with a banner', (
      tester,
    ) async {
      await pump(tester, paired: true);
      expect(location(), Routes.home);

      await container.read(deviceSessionProvider).authLost(revoked: true);
      await tester.pumpAndSettle();

      expect(find.text('This phone was removed'), findsOneWidget);
      expect(find.text('Pair again to keep using your bots.'), findsOneWidget);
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
