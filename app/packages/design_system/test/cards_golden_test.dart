// Goldens for every card state, light/dark x text scale 1.0/2.0.
// The Linux runner is the reference: regenerate there with
//   flutter test --update-goldens --tags golden
// The committed PNGs were first generated on macOS; pixel differences across
// platforms are possible until they are regenerated on Linux.
@Tags(['golden'])
library;

import 'package:design_system/design_system.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support.dart';

void main() {
  final now = DateTime(2026, 1, 1, 12);
  DateTime clock() => now;
  final soon = now.add(const Duration(minutes: 4, seconds: 30));

  DsApprovalCard approval({
    bool high = false,
    DsCardState state = DsCardState.pending,
    DateTime? expiresAt,
    bool busy = false,
    String? resolvedText,
  }) => DsApprovalCard(
    summary: 'Run a shell command',
    labels: labels,
    inputs: inputs,
    highRisk: high,
    state: state,
    expiresAt: expiresAt,
    busy: busy,
    resolvedText: resolvedText,
    onAllowOnce: () {},
    onAlwaysAllow: () {},
    onDeny: () {},
    onRetry: () {},
    onRunAsTask: () {},
    now: clock,
  );

  DsClarifyCard clarify({
    List<DsClarifyChoice> choices = const [],
    DsCardState state = DsCardState.pending,
    String? resolvedText,
  }) => DsClarifyCard(
    question: 'Which folder should I put the report in?',
    labels: clarifyLabels,
    choices: choices,
    state: state,
    resolvedText: resolvedText,
    onAnswer: (_) {},
    onChoice: (_) {},
    onRetry: () {},
    onRunAsTask: () {},
  );

  final cases = <String, Widget Function()>{
    'approval_pending': () => approval(expiresAt: soon),
    'approval_high_risk': () => approval(high: true, expiresAt: soon),
    'approval_busy': () => approval(busy: true, expiresAt: soon),
    'approval_expired': () => approval(state: DsCardState.expired),
    'approval_resolved': () =>
        approval(state: DsCardState.resolved, resolvedText: 'Allowed once'),
    'approval_unanswerable': () => approval(state: DsCardState.unanswerable),
    'clarify_free_text': () => clarify(),
    'clarify_chips': () => clarify(
      choices: const [
        DsClarifyChoice('a', 'Docs'),
        DsClarifyChoice('b', 'Source'),
        DsClarifyChoice('c', 'Somewhere else'),
      ],
    ),
    'clarify_expired': () => clarify(state: DsCardState.expired),
    'clarify_resolved': () =>
        clarify(state: DsCardState.resolved, resolvedText: 'Docs'),
    'clarify_unanswerable': () => clarify(state: DsCardState.unanswerable),
  };

  setUpAll(loadTestFonts);

  for (final entry in cases.entries) {
    for (final brightness in Brightness.values) {
      for (final scale in [1.0, 2.0]) {
        final name = '${entry.key}_${brightness.name}_x${scale.toInt()}';
        testWidgets('golden $name', (tester) async {
          tester.view.physicalSize = const Size(400, 1400);
          tester.view.devicePixelRatio = 1;
          addTearDown(tester.view.reset);
          final key = GlobalKey();
          final theme = brightness == Brightness.light
              ? DsTheme.light()
              : DsTheme.dark();
          await tester.pumpWidget(
            MaterialApp(
              debugShowCheckedModeBanner: false,
              theme: theme,
              builder: (context, child) => MediaQuery(
                data: MediaQuery.of(context)
                    .copyWith(textScaler: TextScaler.linear(scale)),
                child: child!,
              ),
              home: Align(
                alignment: Alignment.topCenter,
                child: RepaintBoundary(
                  key: key,
                  child: Material(
                    color: theme.colorScheme.surface,
                    child: Padding(
                      padding: const EdgeInsets.all(8),
                      child: SizedBox(
                        width: 384,
                        child: IntrinsicHeight(child: entry.value()),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          );
          expect(tester.takeException(), isNull);
          await expectLater(
            find.byKey(key),
            matchesGoldenFile('goldens/$name.png'),
          );
        });
      }
    }
  }
}
