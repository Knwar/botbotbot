import 'package:botbotbot/data/db/app_database.dart';
import 'package:botbotbot/data/providers.dart';
import 'package:botbotbot/data/remote/companion_gateway.dart';
import 'package:botbotbot/data/remote/providers.dart';
import 'package:botbotbot/data/repositories/runs_repository.dart';
import 'package:botbotbot/data/sync/outbox.dart';
import 'package:botbotbot/data/sync/sync_engine.dart';
import 'package:botbotbot/features/runs/presentation/runs_screen.dart';
import 'package:botbotbot/l10n/gen/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../data/support/fakes.dart';

void main() {
  late AppDatabase db;
  late SyncEngine engine;

  setUp(() async {
    db = memoryDatabase();
    engine = SyncEngine(db: db, gateway: FakeGateway(), serverId: 's1');
    await engine.servers.addServer('s1', 'https://c.example.ts.net');
  });

  Future<void> pump(WidgetTester tester, {bool runsFeature = true}) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          syncEngineProvider.overrideWithValue(engine),
          capabilitiesProvider.overrideWith(
            (ref) async => CapabilitiesDto(
              apiVersion: 1,
              companionVersion: '1.0.0',
              chatTransport: ChatTransport.runs,
              runs: runsFeature,
            ),
          ),
        ],
        child: const MaterialApp(
          localizationsDelegates: [AppLocalizations.delegate],
          supportedLocales: AppLocalizations.supportedLocales,
          home: RunsScreen(botId: 'default', sessionId: 's'),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.pumpAndSettle();
  }

  testWidgets('hides the runs UI when the server has no runs', (tester) async {
    await pump(tester, runsFeature: false);
    expect(find.text('Tasks are not available'), findsOneWidget);
    expect(find.byKey(const ValueKey('run-start')), findsNothing);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(milliseconds: 10));
  });

  testWidgets('empty state, then a started task shows as queued', (
    tester,
  ) async {
    await pump(tester);
    expect(find.text('No tasks yet'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('run-start')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('run-input')),
      'sort mail',
    );
    await tester.tap(find.byKey(const ValueKey('run-send')));
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 100)),
    );
    await tester.pumpAndSettle();

    expect(find.text('sort mail'), findsOneWidget);
    expect(find.text('Queued'), findsOneWidget);
    // Not yet on the server, so nothing to stop.
    expect(find.byKey(const ValueKey('run-stop')), findsNothing);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(milliseconds: 10));
  });

  testWidgets('busy create says "Busy, queued"', (tester) async {
    final id = await engine.runs.startTask(
      botId: 'default',
      sessionId: 's',
      input: 'research',
    );
    final entry = (await engine.outbox.queuedKind(OutboxKind.runCreate)).single;
    expect(localRunId(entry.idempotencyKey), id);
    await engine.outbox.markBusy(
      entry,
      DateTime.now().add(const Duration(seconds: 30)),
    );
    await pump(tester);
    expect(find.text('Busy, queued'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(milliseconds: 10));
  });

  testWidgets('a running run shows its steps and Stop queues a stop', (
    tester,
  ) async {
    await engine.runs.insertRemote(
      const RunDto(runId: 'r1', status: 'running', title: 'Backup'),
      botId: 'default',
    );
    await engine.runs.applyStreamEvent(
      'r1',
      const RunEventMessage(1, event: 'tool.started', data: {'label': 'ls'}),
    );
    await engine.runs.applyStreamEvent(
      'r1',
      const RunSnapshot(
        5,
        run: RunDto(runId: 'r1', status: 'running'),
      ),
    );
    await pump(tester);

    expect(find.text('Backup'), findsOneWidget);
    expect(find.text('Running'), findsOneWidget);
    expect(find.text('ls'), findsOneWidget);
    expect(
      find.text('Some steps happened while you were away'),
      findsOneWidget,
    );

    await tester.tap(find.byKey(const ValueKey('run-stop')));
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 100)),
    );
    await tester.pumpAndSettle();
    expect(find.text('Stopping…'), findsOneWidget);
    expect(find.byKey(const ValueKey('run-stop')), findsNothing);
    expect(await engine.outbox.queuedKind(OutboxKind.stop), hasLength(1));
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(milliseconds: 10));
  });
}
