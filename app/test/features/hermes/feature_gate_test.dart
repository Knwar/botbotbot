import 'package:botbotbot/data/remote/companion_gateway.dart';
import 'package:botbotbot/data/remote/providers.dart';
import 'package:botbotbot/features/hermes/presentation/hermes_feature_gate.dart';
import 'package:botbotbot/features/integrations/presentation/integrations_screen.dart';
import 'package:botbotbot/features/library/presentation/library_screen.dart';
import 'package:botbotbot/features/usage/presentation/usage_screen.dart';
import 'package:botbotbot/features/webhooks/presentation/webhooks_screen.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../control/control_support.dart';

/// Screens added next to "Your Hermes" (Library, Usage, Webhooks,
/// Integrations; the router puts each behind a HermesFeatureGate) say when
/// the Hermes behind the server lacks them, instead of failing to load.
Object caps(Map<String, String> unavailable) =>
    capabilitiesProvider.overrideWith(
      (ref) async => CapabilitiesDto(
        apiVersion: 1,
        companionVersion: '1.0.0',
        chatTransport: ChatTransport.chatStream,
        hermesUnavailable: unavailable,
      ),
    );

void main() {
  final screens = <(String, Widget)>[
    ('library', const LibraryScreen()),
    ('usage', const UsageScreen()),
    ('webhooks', const WebhooksScreen()),
    ('integrations', const IntegrationsScreen()),
  ];

  for (final (feature, screen) in screens) {
    testWidgets('$feature: off on this Hermes says why, asks nothing, and '
        'leads to Your Hermes', (tester) async {
      final c = FakeCompanion({});
      await pumpControl(
        tester,
        HermesFeatureGate(feature: feature, child: screen),
        companion: c,
        overrides: [
          caps({feature: 'not signed in to Hermes'}),
        ],
        routes: [
          GoRoute(
            path: '/settings/hermes',
            builder: (context, state) => const Text('your-hermes'),
          ),
        ],
      );
      expect(find.byKey(ValueKey('feature-off-$feature')), findsOneWidget);
      expect(
        find.text('Not available on this Hermes: not signed in to Hermes'),
        findsOneWidget,
      );
      expect(c.calls, isEmpty);
      await tester.tap(find.text('Your Hermes'));
      await tester.pumpAndSettle();
      expect(find.text('your-hermes'), findsOneWidget);
    });
  }

  testWidgets('another feature being off leaves the screen alone', (
    tester,
  ) async {
    final c = FakeCompanion({
      'GET /usage': (_) => {
        'days': 30,
        'currency': 'USD',
        'totals': {
          'inputTokens': 0,
          'outputTokens': 0,
          'cacheReadTokens': 0,
          'reasoningTokens': 0,
          'sessions': 0,
          'costUsd': 0,
          'estimated': false,
        },
        'daily': <Object>[],
        'byBot': <Object>[],
        'byModel': <Object>[],
      },
    });
    await pumpControl(
      tester,
      const HermesFeatureGate(feature: 'usage', child: UsageScreen()),
      companion: c,
      overrides: [
        caps({'webhooks': 'this Hermes version does not have it'}),
      ],
    );
    expect(find.byKey(const ValueKey('feature-off-usage')), findsNothing);
  });
}
