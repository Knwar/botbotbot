import 'package:botbotbot/core/auth/device_token_store.dart';
import 'package:botbotbot/core/flavor/flavor.dart';
import 'package:botbotbot/features/machine/application/machine_providers.dart';
import 'package:botbotbot/features/machine/presentation/logs_screen.dart';
import 'package:botbotbot/features/machine/presentation/machine_screen.dart';
import 'package:botbotbot/hermes/auth/hermes_credential.dart';
import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/support/fake_adapter.dart';
import '../../../test_support/memory_db.dart';
import 'control_support.dart';

/// Lets work that waits on secure storage finish: pumpAndSettle alone
/// stops while nothing is animating yet.
Future<void> settle(WidgetTester tester) async {
  for (var i = 0; i < 5; i++) {
    await tester.pump(const Duration(milliseconds: 50));
  }
  await tester.pumpAndSettle();
}

/// A deployment-token sign-in: signing out of it calls nothing.
String _signIn(String token) =>
    HermesCredential(kind: HermesSignInKind.token, accessToken: token).encode();

void main() {
  setUp(() {
    // ignore: invalid_use_of_visible_for_testing_member
    FlutterSecureStorage.setMockInitialValues({});
  });

  group('machine screen', () {
    testWidgets('shows the active machine, gateway, scheduler and health', (
      tester,
    ) async {
      final c = FakeBackend({'GET /machine': (_) => machineJson()});
      await pumpControl(tester, const MachineScreen(), backend: c);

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
      final c = FakeBackend({
        'GET /machine': (_) => machineJson(),
        'POST /machine/gateway/restart': (_) =>
            jsonBody(202, {'accepted': true}),
      });
      await pumpControl(tester, const MachineScreen(), backend: c);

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
      final c = FakeBackend({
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
      await pumpControl(tester, const MachineScreen(), backend: c);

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
      final c = FakeBackend({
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
      await pumpControl(tester, const MachineScreen(), backend: c);

      await tester.tap(find.text('Run'));
      await tester.pumpAndSettle();
      expect(find.text('Checking…'), findsWidgets);
      await tester.pump(healthPollInterval);
      await tester.pumpAndSettle();

      expect(c.callsTo('POST /machine/health-check'), hasLength(1));
      expect(find.textContaining('1 issue found at'), findsOneWidget);
      expect(find.text('• Disk almost full'), findsOneWidget);
    });

    testWidgets('an unreachable machine shows the error state', (tester) async {
      final c = FakeBackend({'GET /machine': (o) => throw connectionError(o)});
      await pumpControl(tester, const MachineScreen(), backend: c);

      expect(find.text('Offline'), findsOneWidget);
      expect(find.text("You're offline"), findsOneWidget);
      expect(find.text('Try again'), findsOneWidget);
    });

    testWidgets('Add a machine opens Connect', (tester) async {
      final c = FakeBackend({'GET /machine': (_) => machineJson()});
      await pumpControl(tester, const MachineScreen(), backend: c);
      await tester.tap(find.text('Add a machine'));
      await tester.pumpAndSettle();
      expect(find.text('route:/pair'), findsOneWidget);
    });
  });

  group('several machines', () {
    const m1 = 'https://m1.test';
    const m2 = 'https://m2.test';
    const m3 = 'https://m3.test';
    const m4 = 'https://m4.test';
    late FakeAdapter others;

    setUp(() async {
      final store = ServerStore();
      await store.addMachine(
        const PairedMachine(url: m1, hermes: true),
        _signIn('one'),
      );
      await store.addMachine(
        const PairedMachine(url: m2, hermes: true),
        _signIn('two'),
      );
      await store.addMachine(
        const PairedMachine(url: m3, hermes: true),
        _signIn('three'),
      );
      // Set up with the companion by an older app.
      await store.addMachine(
        const PairedMachine(url: m4, name: 'old-box'),
        'bbb_four',
      );
      await store.write(url: m1);
      await DeviceTokenStore().write(_signIn('one'));
      others = FakeAdapter((o, _) {
        if (o.uri.host == 'm3.test') throw connectionError(o);
        return jsonBody(200, machineJson(name: 'studio'));
      });
    });

    Future<void> pump(WidgetTester tester) async {
      await pumpControl(
        tester,
        const MachineScreen(),
        backend: FakeBackend({'GET /machine': (_) => machineJson()}),
        url: m1,
        overrides: [
          memoryDatabaseOverride,
          flavorProvider.overrideWithValue(Flavor.store),
          machineDioProvider.overrideWithValue(
            (url) => Dio(BaseOptions(baseUrl: url))..httpClientAdapter = others,
          ),
        ],
      );
      await settle(tester);
    }

    testWidgets('lists every machine, each probed', (tester) async {
      await pump(tester);

      expect(find.text('mac-mini'), findsOneWidget);
      expect(find.text('Active'), findsOneWidget);
      expect(find.text('studio'), findsOneWidget);
      expect(find.text('Online · 2 bots'), findsNWidgets(2));
      expect(find.text('m3.test'), findsOneWidget);
      expect(find.text('Offline'), findsOneWidget);
      expect(
        others.requests.map((r) => r.uri.host),
        isNot(contains('m4.test')),
      );
      // The name it reported is kept for when it does not answer.
      expect(
        (await ServerStore().machines()).firstWhere((m) => m.url == m2).name,
        'studio',
      );
    });

    testWidgets('a companion machine from before is to be added again', (
      tester,
    ) async {
      await pump(tester);

      expect(find.text('old-box'), findsOneWidget);
      expect(
        find.text('Add it again: the app now connects to Hermes directly'),
        findsOneWidget,
      );
      await tester.tap(find.text('old-box'));
      await settle(tester);

      expect(find.text('route:/pair'), findsOneWidget);
      expect(await ServerStore().readUrl(), m1);
    });

    testWidgets('tapping another machine makes it the active one', (
      tester,
    ) async {
      await pump(tester);

      await tester.tap(find.text('studio'));
      await settle(tester);

      expect(find.text('Now using studio'), findsOneWidget);
      expect(await ServerStore().readUrl(), m2);
      expect(await DeviceTokenStore().read(), _signIn('two'));
    });

    testWidgets('forgetting a machine unlists it', (tester) async {
      await pump(tester);

      await tester.tap(find.byTooltip('Machine options').at(1));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Forget this machine'));
      await tester.pumpAndSettle();
      expect(find.text('Forget studio?'), findsOneWidget);
      await tester.tap(
        find.widgetWithText(FilledButton, 'Forget this machine'),
      );
      await settle(tester);

      expect(find.text('studio'), findsNothing);
      expect(
        [for (final m in await ServerStore().machines()) m.url],
        [m1, m3, m4],
      );
      expect(await DeviceTokenStore.forServer(m2).read(), isNull);
      // Still on the active machine.
      expect(await ServerStore().readUrl(), m1);
    });
  });

  group('logs screen', () {
    testWidgets('shows the lines; file and search are asked for', (
      tester,
    ) async {
      final c = FakeBackend({
        'GET /machine/logs': (o) => {
          'file': o.queryParameters['file'],
          'lines': ['line one', 'line two ${o.queryParameters['file']}'],
        },
      });
      await pumpControl(tester, const LogsScreen(), backend: c);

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
      final c = FakeBackend({
        'GET /machine/logs': (_) => {'file': 'agent', 'lines': <String>[]},
      });
      await pumpControl(tester, const LogsScreen(), backend: c);
      expect(find.text('No lines'), findsOneWidget);
    });
  });
}
