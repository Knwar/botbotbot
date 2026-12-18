import 'package:botbotbot/features/tasks/domain/schedule_draft.dart';
import 'package:companion_api/companion_api.dart' as api;
import 'package:flutter_test/flutter_test.dart';

api.TaskSchedule _cron(String expr) => api.TaskSchedule(
  kind: api.TaskScheduleKind.cron,
  display: expr,
  expr: expr,
  minutes: null,
  runAt: null,
);

void main() {
  test('presets compile to Hermes schedules', () {
    const d = ScheduleDraft(hour: 9, minute: 5);
    expect(d.copyWith(preset: RepeatPreset.daily).compile(), '5 9 * * *');
    expect(d.copyWith(preset: RepeatPreset.weekdays).compile(), '5 9 * * 1-5');
    expect(
      d
          .copyWith(preset: RepeatPreset.weekly, weekday: DateTime.sunday)
          .compile(),
      '5 9 * * 0',
    );
    expect(
      d.copyWith(preset: RepeatPreset.hours, everyHours: 2).compile(),
      'every 2h',
    );
    expect(d.copyWith(preset: RepeatPreset.custom).compile(), isNull);
    expect(
      d
          .copyWith(preset: RepeatPreset.custom, custom: ' 0 */3 * * * ')
          .compile(),
      '0 */3 * * *',
    );
    expect(d.copyWith(when: TaskWhen.once, inMinutes: 30).compile(), '30m');
    expect(
      d.copyWith(when: TaskWhen.once, onceMode: OnceMode.at).compile(),
      isNull,
    );
  });

  test('a one-off time carries its UTC offset', () {
    final at = DateTime(2026, 12, 19, 8, 30);
    final iso = isoWithOffset(at);
    expect(iso, startsWith('2026-12-19T08:30:00'));
    expect(DateTime.parse(iso).toUtc(), at.toUtc());
  });

  test('saved schedules read back into presets', () {
    var d = ScheduleDraft.fromSchedule(_cron('30 7 * * 1-5'));
    expect((d.preset, d.hour, d.minute), (RepeatPreset.weekdays, 7, 30));
    d = ScheduleDraft.fromSchedule(_cron('0 8 * * 0'));
    expect((d.preset, d.weekday), (RepeatPreset.weekly, DateTime.sunday));
    d = ScheduleDraft.fromSchedule(_cron('0 8 1 * *'));
    expect((d.preset, d.custom), (RepeatPreset.custom, '0 8 1 * *'));
    d = ScheduleDraft.fromSchedule(
      const api.TaskSchedule(
        kind: api.TaskScheduleKind.interval,
        display: 'every 120m',
        expr: null,
        minutes: 120,
        runAt: null,
      ),
    );
    expect((d.preset, d.everyHours), (RepeatPreset.hours, 2));
    d = ScheduleDraft.fromSchedule(
      const api.TaskSchedule(
        kind: api.TaskScheduleKind.interval,
        display: 'every 45m',
        expr: null,
        minutes: 45,
        runAt: null,
      ),
    );
    expect(d.compile(), 'every 45m');
  });

  test('next run of a weekdays schedule skips the weekend', () {
    const d = ScheduleDraft(preset: RepeatPreset.weekdays, hour: 9);
    // Friday 2026-12-18 at 10:00: past 9:00, so Monday.
    expect(d.nextRun(DateTime(2026, 12, 18, 10)), DateTime(2026, 12, 21, 9));
    expect(d.nextRun(DateTime(2026, 12, 18, 8)), DateTime(2026, 12, 18, 9));
    expect(
      d.copyWith(preset: RepeatPreset.hours).nextRun(DateTime(2026)),
      isNull,
    );
  });
}
