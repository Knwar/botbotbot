import 'package:design_system/design_system.dart';

import 'support.dart';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

Future<void> pump(
  WidgetTester tester,
  Widget card, {
  Brightness brightness = Brightness.light,
  double textScale = 1.0,
}) {
  tester.view.physicalSize = const Size(400, 900);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  return tester.pumpWidget(
    MaterialApp(
      theme: brightness == Brightness.light ? DsTheme.light() : DsTheme.dark(),
      home: MediaQuery(
        data: MediaQueryData(
          size: const Size(400, 900),
          textScaler: TextScaler.linear(textScale),
        ),
        child: Scaffold(
          body: SingleChildScrollView(
            padding: const EdgeInsets.all(8),
            child: card,
          ),
        ),
      ),
    ),
  );
}

void main() {
  var clock = DateTime(2026, 1, 1, 12);
  setUp(() => clock = DateTime(2026, 1, 1, 12));

  DsApprovalCard approval({
    bool high = false,
    DsCardState state = DsCardState.pending,
    DateTime? expiresAt,
    bool busy = false,
    VoidCallback? onAllowOnce,
    VoidCallback? onAlways,
    VoidCallback? onDeny,
    VoidCallback? onRetry,
    VoidCallback? onRunAsTask,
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
    onAllowOnce: onAllowOnce ?? () {},
    onAlwaysAllow: onAlways ?? () {},
    onDeny: onDeny ?? () {},
    onRetry: onRetry,
    onRunAsTask: onRunAsTask,
    now: () => clock,
  );

  group('ApprovalCard', () {
    testWidgets('low risk: no warning, three answers', (tester) async {
      await pump(
        tester,
        approval(expiresAt: clock.add(const Duration(minutes: 5))),
      );
      expect(find.text('High risk'), findsNothing);
      expect(find.text('Allow once'), findsOneWidget);
      expect(find.text('Always allow'), findsOneWidget);
      expect(find.text('Deny'), findsOneWidget);
      expect(find.text('rm -rf build/'), findsOneWidget);
      expect(find.text('Expires in 5:00'), findsOneWidget);
    });

    testWidgets('high risk shows the warning', (tester) async {
      await pump(tester, approval(high: true));
      expect(find.text('High risk'), findsOneWidget);
      expect(find.text('This can change or delete things.'), findsOneWidget);
    });

    testWidgets('Allow once and Deny call back', (tester) async {
      final calls = <String>[];
      await pump(
        tester,
        approval(
          onAllowOnce: () => calls.add('once'),
          onDeny: () => calls.add('deny'),
        ),
      );
      await tester.tap(find.text('Allow once'));
      await tester.tap(find.text('Deny'));
      expect(calls, ['once', 'deny']);
    });

    testWidgets('Always allow asks first, and cancel does nothing', (
      tester,
    ) async {
      var always = 0;
      await pump(tester, approval(onAlways: () => always++));
      await tester.tap(find.text('Always allow'));
      await tester.pumpAndSettle();
      expect(find.text('This creates a lasting rule.'), findsOneWidget);
      expect(always, 0);

      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(always, 0);

      await tester.tap(find.text('Always allow'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Create rule'));
      await tester.pumpAndSettle();
      expect(always, 1);
    });

    testWidgets('busy turns the answers off', (tester) async {
      var calls = 0;
      await pump(tester, approval(busy: true, onAllowOnce: () => calls++));
      await tester.tap(find.text('Allow once'), warnIfMissed: false);
      expect(calls, 0);
    });

    testWidgets('the countdown ticks and the card expires by itself', (
      tester,
    ) async {
      await pump(
        tester,
        approval(expiresAt: clock.add(const Duration(seconds: 3))),
      );
      expect(find.text('Expires in 0:03'), findsOneWidget);

      clock = clock.add(const Duration(seconds: 1));
      await tester.pump(const Duration(seconds: 1));
      expect(find.text('Expires in 0:02'), findsOneWidget);

      clock = clock.add(const Duration(seconds: 2));
      await tester.pump(const Duration(seconds: 2));
      expect(find.text('Expired'), findsOneWidget);
      expect(find.text('Allow once'), findsNothing);
    });

    testWidgets('expired shows Retry', (tester) async {
      var retried = 0;
      await pump(
        tester,
        approval(state: DsCardState.expired, onRetry: () => retried++),
      );
      expect(find.text('Expired'), findsOneWidget);
      expect(find.text('Allow once'), findsNothing);
      await tester.tap(find.text('Retry'));
      expect(retried, 1);
    });

    testWidgets('already past expiresAt starts expired', (tester) async {
      await pump(
        tester,
        approval(expiresAt: clock.subtract(const Duration(minutes: 1))),
      );
      expect(find.text('Expired'), findsOneWidget);
    });

    testWidgets('resolved shows the outcome, no buttons', (tester) async {
      await pump(
        tester,
        approval(state: DsCardState.resolved, resolvedText: 'Allowed once'),
      );
      expect(find.text('Allowed once'), findsOneWidget);
      expect(find.text('Allow once'), findsNothing);
    });

    testWidgets('unanswerable explains and offers Run as task', (tester) async {
      var ran = 0;
      await pump(
        tester,
        approval(state: DsCardState.unanswerable, onRunAsTask: () => ran++),
      );
      expect(find.text('Answer this on your server.'), findsOneWidget);
      expect(find.text('Allow once'), findsNothing);
      await tester.tap(find.text('Run as task'));
      expect(ran, 1);
    });
  });

  group('ClarifyCard', () {
    testWidgets('free text reply', (tester) async {
      String? answer;
      await pump(
        tester,
        DsClarifyCard(
          question: 'Which folder?',
          labels: clarifyLabels,
          onAnswer: (a) => answer = a,
        ),
      );
      await tester.enterText(find.byType(TextField), '  docs  ');
      await tester.tap(find.text('Send'));
      expect(answer, 'docs');
    });

    testWidgets('an empty reply is not sent', (tester) async {
      var sent = 0;
      await pump(
        tester,
        DsClarifyCard(
          question: 'Which folder?',
          labels: clarifyLabels,
          onAnswer: (_) => sent++,
        ),
      );
      await tester.tap(find.text('Send'));
      expect(sent, 0);
    });

    testWidgets('choice chips answer by id', (tester) async {
      String? choice;
      await pump(
        tester,
        DsClarifyCard(
          question: 'Which folder?',
          labels: clarifyLabels,
          choices: const [
            DsClarifyChoice('a', 'Docs'),
            DsClarifyChoice('b', 'Src'),
          ],
          onChoice: (c) => choice = c,
        ),
      );
      expect(find.byType(TextField), findsNothing);
      await tester.tap(find.text('Src'));
      expect(choice, 'b');
    });

    testWidgets('expired, resolved and unanswerable', (tester) async {
      Future<void> show(DsCardState s) => pump(
        tester,
        DsClarifyCard(
          question: 'Which folder?',
          labels: clarifyLabels,
          state: s,
          resolvedText: 'Docs',
          onRetry: () {},
          onRunAsTask: () {},
        ),
      );
      await show(DsCardState.expired);
      expect(find.text('Expired'), findsOneWidget);
      expect(find.text('Retry'), findsOneWidget);
      await show(DsCardState.resolved);
      expect(find.text('Docs'), findsOneWidget);
      await show(DsCardState.unanswerable);
      expect(find.text('Run as task'), findsOneWidget);
    });
  });

  group('screen reader semantics', () {
    testWidgets('buttons are labelled, the warning and countdown are read', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await pump(
        tester,
        approval(
          high: true,
          expiresAt: clock.add(const Duration(minutes: 4, seconds: 30)),
        ),
      );

      for (final name in ['Allow once', 'Always allow', 'Deny']) {
        expect(
          tester.getSemantics(find.text(name)),
          matchesSemantics(
            label: name,
            isButton: true,
            hasTapAction: true,
            hasFocusAction: true,
            isEnabled: true,
            hasEnabledState: true,
            isFocusable: true,
          ),
        );
      }
      final heading = tester.getSemantics(find.text('APPROVAL NEEDED'));
      expect(heading.label, contains('APPROVAL NEEDED'));
      expect(heading.flagsCollection.isHeader, isTrue);
      // The warning is text, not only a colour.
      expect(find.bySemanticsLabel(RegExp('High risk')), findsWidgets);
      // The countdown is read in whole minutes, not every second.
      expect(
        find.bySemanticsLabel(RegExp('Expires in 5 minutes')),
        findsOneWidget,
      );
      expect(find.bySemanticsLabel(RegExp('4:30')), findsNothing);
      handle.dispose();
    });

    testWidgets('expiry is announced as a live region', (tester) async {
      final handle = tester.ensureSemantics();
      await pump(tester, approval(state: DsCardState.expired, onRetry: () {}));
      final node = tester.getSemantics(find.text('Expired'));
      expect(node.flagsCollection.isLiveRegion, isTrue);
      handle.dispose();
    });

    for (final brightness in Brightness.values) {
      for (final scale in [1.0, 2.0]) {
        testWidgets('guidelines, ${brightness.name}, text x$scale', (
          tester,
        ) async {
          final handle = tester.ensureSemantics();
          await pump(
            tester,
            approval(
              high: true,
              expiresAt: clock.add(const Duration(minutes: 5)),
            ),
            brightness: brightness,
            textScale: scale,
          );
          await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
          await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
          await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
          await expectLater(tester, meetsGuideline(textContrastGuideline));
          expect(tester.takeException(), isNull);
          handle.dispose();
        });
      }
    }
  });

  group('layout', () {
    for (final brightness in Brightness.values) {
      for (final scale in [1.0, 2.0]) {
        testWidgets('every state fits, ${brightness.name}, text x$scale', (
          tester,
        ) async {
          for (final card in [
            approval(
              high: true,
              expiresAt: clock.add(const Duration(minutes: 5)),
            ),
            approval(expiresAt: clock.add(const Duration(minutes: 5))),
            approval(state: DsCardState.expired, onRetry: () {}),
            approval(state: DsCardState.resolved, resolvedText: 'Allowed once'),
            approval(state: DsCardState.unanswerable, onRunAsTask: () {}),
            DsClarifyCard(
              question: 'Which folder?',
              labels: clarifyLabels,
              onAnswer: (_) {},
            ),
          ]) {
            await pump(tester, card, brightness: brightness, textScale: scale);
            expect(tester.takeException(), isNull);
          }
        });
      }
    }
  });
}
