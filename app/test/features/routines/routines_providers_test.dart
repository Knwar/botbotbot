import 'package:botbotbot/data/remote/companion_gateway.dart';
import 'package:botbotbot/data/remote/providers.dart';
import 'package:botbotbot/features/routines/application/routines_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../data/support/fakes.dart';

RoutineDto job(
  String id, {
  String state = 'scheduled',
  DateTime? next,
  String? name,
}) => RoutineDto(
  id: id,
  name: name ?? id,
  schedule: const RoutineSchedule(cadence: RoutineCadence.other, raw: 'x'),
  state: state,
  enabled: state == 'scheduled',
  nextRunAt: next,
);

void main() {
  // The notifier listens for the app coming back to the foreground.
  TestWidgetsFlutterBinding.ensureInitialized();

  late FakeGateway gateway;
  late ProviderContainer container;

  setUp(() {
    gateway = FakeGateway();
    container = ProviderContainer(
      overrides: [gatewayProvider.overrideWithValue(gateway)],
    );
    addTearDown(container.dispose);
  });

  Future<List<RoutineDto>> load() {
    container.listen(routinesProvider('default'), (_, _) {});
    return container.read(routinesProvider('default').future);
  }

  test('sorts active by next run, then paused, then finished', () async {
    gateway.routines = [
      job('done', state: 'completed'),
      job('b-paused', state: 'paused'),
      job('later', next: DateTime.utc(2026, 12, 17)),
      job('no-next'),
      job('a-paused', state: 'paused'),
      job('soon', next: DateTime.utc(2026, 12, 16)),
    ];
    final list = await load();
    expect(list.map((r) => r.id), [
      'soon',
      'later',
      'no-next',
      'a-paused',
      'b-paused',
      'done',
    ]);
    expect(gateway.calls, ['routines:default']);
  });

  test('pauses and resumes through Hermes, keeping the answer', () async {
    gateway.routines = [job('j1'), job('j2', next: DateTime.utc(2026, 12, 16))];
    await load();
    final n = container.read(routinesProvider('default').notifier);

    await n.setPaused('j2', paused: true);
    var list = container.read(routinesProvider('default')).value!;
    expect(list.map((r) => '${r.id}:${r.state}'), [
      'j1:scheduled',
      'j2:paused',
    ]);

    await n.setPaused('j2', paused: false);
    list = container.read(routinesProvider('default')).value!;
    expect(list.firstWhere((r) => r.id == 'j2').isPaused, isFalse);
    expect(gateway.calls, [
      'routines:default',
      'pauseRoutine:j2',
      'resumeRoutine:j2',
    ]);
  });

  test('puts the old state back and rethrows when Hermes refuses', () async {
    gateway.routines = [job('j1', state: 'paused')];
    await load();
    gateway.failNext('resumeRoutine', [const RejectedError('x', status: 500)]);
    final n = container.read(routinesProvider('default').notifier);

    await expectLater(
      n.setPaused('j1', paused: false),
      throwsA(isA<RejectedError>()),
    );
    expect(
      container.read(routinesProvider('default')).value!.single.isPaused,
      isTrue,
    );
  });

  test('does nothing for a finished job or a no-op change', () async {
    gateway.routines = [job('done', state: 'completed'), job('on')];
    await load();
    final n = container.read(routinesProvider('default').notifier);
    await n.setPaused('done', paused: false);
    await n.setPaused('on', paused: false);
    await n.setPaused('missing', paused: true);
    expect(gateway.calls, ['routines:default']);
  });
}
