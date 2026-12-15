import 'dart:async';

import 'package:botbotbot/data/db/app_database.dart' show InboxItem, Run;
import 'package:botbotbot/features/inbox/application/inbox_providers.dart';
import 'package:botbotbot/features/inbox/presentation/inbox_screen.dart';
import 'package:botbotbot/data/providers.dart';
import 'package:botbotbot/data/remote/companion_gateway.dart';
import 'package:botbotbot/data/remote/providers.dart';
import 'package:botbotbot/features/bots/presentation/home_screen.dart';
import 'package:botbotbot/features/runs/presentation/runs_screen.dart';
import 'package:botbotbot/l10n/gen/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

/// Loading, empty, error and offline for the screens that fetch (spec §8),
/// and that a raw exception's text never reaches the screen.
void main() {
  Future<void> pump(
    WidgetTester tester,
    Widget home,
    List<Override> overrides,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: overrides,
        // Riverpod retries a failed provider by default; a test of the error
        // state wants the error itself.
        retry: (_, _) => null,
        child: MaterialApp(
          localizationsDelegates: const [AppLocalizations.delegate],
          supportedLocales: AppLocalizations.supportedLocales,
          home: home,
        ),
      ),
    );
    await tester.pump();
    await tester.pump();
  }

  const secret = 'SECRET-STACK-TRACE';
  final runsOn = capabilitiesProvider.overrideWith(
    (ref) async => const CapabilitiesDto(
      apiVersion: 1,
      companionVersion: '1.0.0',
      chatTransport: ChatTransport.runs,
      runs: true,
    ),
  );

  testWidgets('the home screen has an inbox entry', (tester) async {
    await pump(tester, const HomeScreen(), []);
    expect(find.byKey(const ValueKey('home-inbox')), findsOneWidget);
  });

  group('inbox', () {
    const screen = InboxScreen();

    testWidgets('loading', (tester) async {
      final never = StreamController<List<InboxItem>>();
      addTearDown(never.close);
      await pump(tester, screen, [
        openInboxProvider.overrideWith((ref) => never.stream),
      ]);
      expect(find.text('Loading…'), findsOneWidget);
    });

    testWidgets('empty', (tester) async {
      await pump(tester, screen, [
        openInboxProvider.overrideWith((ref) => Stream.value([])),
      ]);
      expect(find.byIcon(Icons.inbox_outlined), findsOneWidget);
    });

    testWidgets('offline error shows the offline view', (tester) async {
      await pump(tester, screen, [
        openInboxProvider.overrideWith(
          (ref) => Stream.error(const OfflineError()),
        ),
      ]);
      expect(find.text("You're offline"), findsOneWidget);
    });

    testWidgets('error shows no raw exception, and retries', (tester) async {
      var calls = 0;
      await pump(tester, screen, [
        openInboxProvider.overrideWith((ref) {
          calls++;
          return Stream.error(StateError(secret));
        }),
      ]);
      expect(find.textContaining(secret), findsNothing);
      await tester.tap(find.text('Try again'));
      await tester.pump();
      await tester.pump();
      expect(calls, 2);
    });
  });

  group('runs', () {
    const screen = RunsScreen(botId: 'default', sessionId: 's');

    testWidgets('loading', (tester) async {
      final never = StreamController<List<Run>>();
      addTearDown(never.close);
      await pump(tester, screen, [
        runsOn,
        botRunsProvider('default').overrideWith((ref) => never.stream),
      ]);
      expect(find.text('Loading tasks…'), findsOneWidget);
    });

    testWidgets('offline: the banner shows over the list', (tester) async {
      await pump(tester, screen, [
        capabilitiesProvider.overrideWith(
          (ref) async => throw const OfflineError(),
        ),
        botRunsProvider('default').overrideWith((ref) => Stream.value([])),
      ]);
      expect(find.textContaining('You are offline'), findsOneWidget);
      expect(find.text('No tasks yet'), findsOneWidget);
    });

    testWidgets('error shows no raw exception, and retries', (tester) async {
      var calls = 0;
      await pump(tester, screen, [
        runsOn,
        botRunsProvider('default').overrideWith((ref) {
          calls++;
          return Stream.error(StateError(secret));
        }),
      ]);
      expect(find.text('Could not load tasks'), findsOneWidget);
      expect(find.textContaining(secret), findsNothing);
      await tester.tap(find.text('Try again'));
      await tester.pump();
      await tester.pump();
      expect(calls, 2);
    });
  });
}
