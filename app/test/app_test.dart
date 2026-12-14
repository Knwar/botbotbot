import 'package:botbotbot/app/app.dart';
import 'package:botbotbot/core/flavor/flavor.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

Future<void> pumpApp(WidgetTester tester, Flavor flavor) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [flavorProvider.overrideWithValue(flavor)],
      child: const BotbotbotApp(),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('home shows the not-paired empty state from ARB strings', (
    tester,
  ) async {
    await pumpApp(tester, Flavor.foss);

    expect(find.text('botbotbot'), findsOneWidget);
    expect(find.text('No bot yet'), findsOneWidget);
    expect(find.text('Pair with your server'), findsOneWidget);
  });

  testWidgets('the pair button opens pairing', (tester) async {
    await pumpApp(tester, Flavor.foss);

    await tester.tap(find.text('Pair with your server'));
    await tester.pumpAndSettle();

    expect(find.text('Pair'), findsOneWidget);
  });

  for (final (flavor, build, push) in [
    (Flavor.dev, 'Development', 'UnifiedPush, not set up yet'),
    (Flavor.foss, 'Free software (F-Droid)', 'UnifiedPush, not set up yet'),
    (Flavor.store, 'Store', 'Not available yet in this build'),
  ]) {
    testWidgets('settings shows the ${flavor.name} build and its push', (
      tester,
    ) async {
      await pumpApp(tester, flavor);

      await tester.tap(find.byTooltip('Settings'));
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
