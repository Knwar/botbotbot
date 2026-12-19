import 'package:botbotbot/features/settings/presentation/devices_screen.dart';
import 'package:botbotbot/hermes/hermes_errors.dart';
import 'package:botbotbot/hermes/hermes_machine.dart';
import 'package:botbotbot/hermes/push/push_pairing_store.dart';
import 'package:botbotbot/hermes/push/push_registrar.dart';
import 'package:botbotbot/l10n/gen/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../hermes/support/fake_hermes.dart';
import '../hermes/support/fake_hermes_extras.dart';

const _address = 'https://h.example.com';

PushPairing _pairing(String bot) => PushPairing(
  address: _address,
  bot: bot,
  installKey: 'key-$bot',
  installId: 'id-$bot',
  previewKey: 'preview-$bot',
  relay: 'https://h.example.com:8444',
  endpoint: 'https://h.example.com:8443/upabc?up=1',
);

void main() {
  late FakeHermes hermes;
  late FakeRelay relay;
  late HermesMachine machine;

  Future<void> pump(WidgetTester tester) async {
    // ignore: invalid_use_of_visible_for_testing_member
    FlutterSecureStorage.setMockInitialValues({});
    hermes = FakeHermes();
    relay = FakeRelay();
    machine = HermesMachine(
      address: _address,
      httpAdapter: FakeHermesAdapter(hermes),
      connect: (uri) async => throw const HermesUnreachable('no socket'),
    );
    machine.context.cache.put(relayAdapterKey, relay);
    await tester.runAsync(() async {
      await machine.credentials.write(
        await machine.signIn.withPassword(
          username: 'admin',
          password: 'secret-pw',
        ),
      );
      final store = PushPairingStore();
      await store.put(_pairing('default'));
      await store.put(_pairing('scout'));
    });
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          home: HermesSignInScreen(machine: machine),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('shows this phone: how it signed in, who, and its push', (
    tester,
  ) async {
    await pump(tester);
    expect(
      find.textContaining('Hermes keeps no list of phones'),
      findsOneWidget,
    );
    final tile = find.byKey(const ValueKey('hermes-this-phone'));
    expect(
      find.descendant(
        of: tile,
        matching: find.textContaining('username and password'),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(of: tile, matching: find.textContaining('As admin')),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: tile,
        matching: find.textContaining('Notifications from 2 bots'),
      ),
      findsOneWidget,
    );
    expect(find.textContaining('To sign out another phone'), findsOneWidget);
  });

  testWidgets('sign out asks first; cancel keeps the sign-in', (tester) async {
    await pump(tester);
    await tester.tap(find.byKey(const ValueKey('hermes-sign-out')));
    await tester.pumpAndSettle();
    expect(find.text('Sign this phone out?'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(hermes.calls, isNot(contains('POST /auth/logout')));
    expect(relay.calls, isEmpty);
  });

  testWidgets('sign out takes this phone off the relay and ends the sign-in', (
    tester,
  ) async {
    await pump(tester);
    await tester.tap(find.byKey(const ValueKey('hermes-sign-out')));
    await tester.pumpAndSettle();
    await tester.runAsync(() async {
      await tester.tap(find.byKey(const ValueKey('hermes-sign-out-confirm')));
      await Future<void>.delayed(const Duration(milliseconds: 300));
    });
    await tester.pumpAndSettle();
    expect(
      relay.calls.map((c) => c.path),
      everyElement(endsWith('/unregister')),
    );
    expect(relay.calls, hasLength(2));
    expect(hermes.calls, contains('POST /auth/logout'));
    await tester.runAsync(() async {
      expect(await machine.credentials.read(), isNull);
      expect(await PushPairingStore().of(_address), isEmpty);
    });
  });
}
