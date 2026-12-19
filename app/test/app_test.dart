import 'package:botbotbot/app/app.dart';
import 'package:botbotbot/core/auth/device_token_store.dart';
import 'package:botbotbot/core/flavor/flavor.dart';
import 'package:botbotbot/core/push/push_providers.dart';
import 'package:botbotbot/features/pairing/presentation/qr_scanner.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../test_support/push_fakes.dart';

Future<void> pumpApp(
  WidgetTester tester,
  Flavor flavor, {
  bool paired = true,
}) async {
  // ignore: invalid_use_of_visible_for_testing_member
  FlutterSecureStorage.setMockInitialValues({
    if (paired) DeviceTokenStore.key: 'bbb_test',
  });
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        flavorProvider.overrideWithValue(flavor),
        pushServiceProvider.overrideWithValue(fakePushService()),
        qrScannerBuilderProvider.overrideWithValue(
          (context, onCode) => const SizedBox.expand(),
        ),
      ],
      child: const BotbotbotApp(),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('Chats shows the not-paired empty state from ARB strings', (
    tester,
  ) async {
    await pumpApp(tester, Flavor.foss);

    expect(find.text('Chats'), findsWidgets);
    expect(find.text('No bot yet'), findsOneWidget);
    expect(find.text('Add your Hermes machine'), findsOneWidget);
  });

  testWidgets('an unpaired phone starts on pairing', (tester) async {
    await pumpApp(tester, Flavor.foss, paired: false);

    expect(find.text('Add a Hermes machine'), findsOneWidget);
    expect(find.text('Scan QR code'), findsOneWidget);
    expect(find.text('No bot yet'), findsNothing);
  });

  testWidgets('the pair button opens pairing', (tester) async {
    await pumpApp(tester, Flavor.foss);

    await tester.tap(find.text('Add your Hermes machine'));
    await tester.pumpAndSettle();

    expect(find.text('Add a Hermes machine'), findsOneWidget);
  });

  for (final (flavor, build, push) in [
    (Flavor.dev, 'Development', 'Off'),
    (Flavor.foss, 'Free software (F-Droid)', 'Off'),
    (Flavor.store, 'Store', 'Not available yet in this build'),
  ]) {
    testWidgets('settings shows the ${flavor.name} build and its push', (
      tester,
    ) async {
      await pumpApp(tester, flavor);

      await tester.tap(find.text('Settings'));
      await tester.pumpAndSettle();

      expect(find.text(build), findsOneWidget);
      expect(find.text(push), findsOneWidget);
    });
  }

  testWidgets('only the dev build shows the debug banner', (tester) async {
    await pumpApp(tester, Flavor.dev);
    expect(find.byType(CheckedModeBanner), findsOneWidget);

    await pumpApp(tester, Flavor.foss);
    expect(find.byType(CheckedModeBanner), findsNothing);
  });
}
