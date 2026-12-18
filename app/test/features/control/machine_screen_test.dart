import 'package:botbotbot/features/machine/presentation/logs_screen.dart';
import 'package:botbotbot/features/machine/presentation/machine_screen.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/support/fake_adapter.dart';
import 'control_support.dart';

void main() {
  setUp(() {
    // ignore: invalid_use_of_visible_for_testing_member
    FlutterSecureStorage.setMockInitialValues({});
  });

  group('machine screen', () {
    testWidgets('shows the active machine, gateway, scheduler and health', (
      tester,
    ) async {
      final c = FakeCompanion({'GET /machine': (_) => machineJson()});
      await pumpControl(tester, const MachineScreen(), companion: c);

      expect(find.text('mac-mini'), findsOneWidget);
      expect(find.text('Active'), findsOneWidget);
      expect(find.text('Online · 2 bots'), findsOneWidget);
      expect(find.text('On mac-mini'.toUpperCase()), findsOneWidget);
      expect(find.text('Running'), findsOneWidget);
      expect(find.text('6 jobs · checks every 60 s'), findsOneWidget);
      expect(find.text('Not run yet'), findsOneWidget);
      expect(find.text('0.9.0'), findsOneWidget);
    });

    testWidgets('restarts the gateway after confirming', (tester) async {
      final c = FakeCompanion({
        'GET /machine': (_) => machineJson(),
        'POST /machine/gateway/restart': (_) => jsonBody(202, {
          'accepted': true,
        }),
      });
      await pumpControl(tester, const MachineScreen(), companion: c);

      await tester.tap(find.text('Restart'));
      await tester.pumpAndSettle();
      expect(find.text('Restart the gateway?'), findsOneWidget);
      await tester.tap(find.widgetWithText(FilledButton, 'Restart'));
      await tester.pumpAndSettle();

      expect(c.callsTo('POST /machine/gateway/restart'), hasLength(1));
      expect(find.text('Gateway restarting'), findsOneWidget);
    });

    testWidgets('turning the scheduler off asks, then sends it', (
      tester,
    ) async {
      var on = true;
      final c = FakeCompanion({
        'GET /machine': (_) => machineJson(schedulerOn: on),
        'PUT /machine/scheduler': (o) {
          on = false;
          return {
            'enabled': false,
            'jobs': 6,
            'activeJobs': 0,
            'heartbeatAgeSec': null,
            'tickSeconds': 60,
          };
        },
      });
      await pumpControl(tester, const MachineScreen(), companion: c);

      await tester.tap(dsSwitch('Scheduler'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Turn off'));
      await tester.pumpAndSettle();

      expect(c.callsTo('PUT /machine/scheduler').single.body, {
        'enabled': false,
      });
      expect(find.text('Off · tasks are paused'), findsOneWidget);
    });

    testWidgets('a health check is followed until it ends, issues shown', (
      tester,
    ) async {
      var polls = 0;
      final c = FakeCompanion({
        'GET /machine': (_) {
          polls++;
          return polls < 3
              ? machineJson(healthRunning: polls == 2)
              : machineJson(
                  passed: false,
                  issues: ['Disk almost full'],
                  checkedAt: '2026-12-18T07:00:00Z',
                );
        },
        'POST /machine/health-check': (_) => jsonBody(202, {
          'running': true,
          'checkedAt': null,
          'passed': null,
          'issues': <String>[],
        }),
      });
      await pumpControl(tester, const MachineScreen(), companion: c);

      await tester.tap(find.text('Run'));
      await tester.pumpAndSettle();
      expect(find.text('Checking…'), findsWidgets);
      await tester.pump(healthPollInterval);
      await tester.pumpAndSettle();

      expect(c.callsTo('POST /machine/health-check'), hasLength(1));
      expect(find.textContaining('1 issue found at'), findsOneWidget);
      expect(find.text('• Disk almost full'), findsOneWidget);
    });

    testWidgets('an unreachable machine shows the error state', (
      tester,
    ) async {
      final c = FakeCompanion({
        'GET /machine': (o) => throw connectionError(o),
      });
      await pumpControl(tester, const MachineScreen(), companion: c);

      expect(find.text('Offline'), findsOneWidget);
      expect(find.text("You're offline"), findsOneWidget);
      expect(find.text('Try again'), findsOneWidget);
    });

    testWidgets('Add a machine opens Connect', (tester) async {
      final c = FakeCompanion({'GET /machine': (_) => machineJson()});
      await pumpControl(tester, const MachineScreen(), companion: c);
      await tester.tap(find.text('Add a machine'));
      await tester.pumpAndSettle();
      expect(find.text('route:/pair'), findsOneWidget);
    });
  });

  group('logs screen', () {
    testWidgets('shows the lines; file and search are asked for', (
      tester,
    ) async {
      final c = FakeCompanion({
        'GET /machine/logs': (o) => {
          'file': o.queryParameters['file'],
          'lines': ['line one', 'line two ${o.queryParameters['file']}'],
        },
      });
      await pumpControl(tester, const LogsScreen(), companion: c);

      expect(find.text('line one'), findsOneWidget);
      expect(c.calls.last.query, {'file': 'agent', 'lines': 200});

      await tester.tap(find.text('Errors'));
      await tester.pumpAndSettle();
      expect(find.text('line two errors'), findsOneWidget);

      await tester.enterText(find.byType(TextField), 'boom');
      await tester.testTextInput.receiveAction(TextInputAction.search);
      await tester.pumpAndSettle();
      expect(c.calls.last.query, {
        'file': 'errors',
        'lines': 200,
        'search': 'boom',
      });
    });

    testWidgets('an empty log says so', (tester) async {
      final c = FakeCompanion({
        'GET /machine/logs': (_) => {'file': 'agent', 'lines': <String>[]},
      });
      await pumpControl(tester, const LogsScreen(), companion: c);
      expect(find.text('No lines'), findsOneWidget);
    });
  });
}
