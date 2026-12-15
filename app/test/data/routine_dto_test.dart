import 'package:botbotbot/data/remote/routine_dto.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('RoutineSchedule', () {
    String label(String expr) => RoutineSchedule.fromJson({
      'kind': 'cron',
      'expr': expr,
      'display': expr,
    }).englishLabel;

    test('names the common cron shapes', () {
      expect(label('0 8 * * *'), 'Every day · 08:00');
      expect(label('30 7 * * 1-5'), 'Weekdays · 07:30');
      expect(label('0 10 * * sat,sun'), 'Weekends · 10:00');
      expect(label('0 9 * * 0,6'), 'Weekends · 09:00');
      expect(label('15 18 * * 1,3'), 'Mon, Wed · 18:15');
      expect(label('0 6 1 * *'), 'Monthly on day 1 · 06:00');
      expect(label('5 * * * *'), 'Every hour at :05');
      expect(label('*/15 * * * *'), 'Every 15 minutes');
      expect(label('0 */4 * * *'), 'Every 4 hours');
      expect(label('0 0-6 * * 0-6'), '0 0-6 * * 0-6');
    });

    test('keeps Hermes\'s display for anything else', () {
      expect(label('0 8 * 1 *'), '0 8 * 1 *');
      expect(label('0 8 1 * 1'), '0 8 1 * 1');
      expect(
        RoutineSchedule.fromJson({'kind': 'once', 'display': 'once at 09:00'})
            .englishLabel,
        'once at 09:00',
      );
      expect(RoutineSchedule.fromJson(null, display: 'x').raw, 'x');
    });

    test('names intervals', () {
      String every(int m) => RoutineSchedule.fromJson({
        'kind': 'interval',
        'minutes': m,
        'display': 'every ${m}m',
      }).englishLabel;
      expect(every(1), 'Every minute');
      expect(every(45), 'Every 45 minutes');
      expect(every(120), 'Every 2 hours');
      expect(every(1440), 'Every day');
      expect(every(0), 'every 0m');
    });
  });

  group('RoutineDto', () {
    // As Hermes 1.0.3 answered GET /api/jobs?include_disabled=true (trimmed).
    final hermesList = {
      'jobs': [
        {
          'id': '133a52dc36b5',
          'name': 'delivery test',
          'prompt': 'Reply with exactly this sentence.',
          'schedule': {'kind': 'interval', 'minutes': 1, 'display': 'every 1m'},
          'schedule_display': 'every 1m',
          'repeat': {'times': 1, 'completed': 1},
          'enabled': false,
          'state': 'completed',
          'paused_at': null,
          'next_run_at': null,
          'last_run_at': '2026-12-15T15:35:08.297196+00:00',
          'last_status': 'ok',
          'last_error': null,
        },
        {
          'id': '149d86caa8b4',
          'name': 'routine shape test',
          'schedule': {
            'kind': 'cron',
            'expr': '0 8 * * *',
            'display': '0 8 * * *',
          },
          'enabled': false,
          'state': 'paused',
          'paused_reason': 'Created paused; awaiting operator approval.',
          'next_run_at': null,
          'last_run_at': null,
          'last_status': null,
        },
        {'name': 'no id, skipped'},
        'junk',
      ],
    };

    test('reads the list Hermes sends', () {
      final list = RoutineDto.listFromJson(hermesList);
      expect(list.map((r) => r.id), ['133a52dc36b5', '149d86caa8b4']);
      final done = list[0];
      expect(done.isFinished, isTrue);
      expect(done.canToggle, isFalse);
      expect(done.lastRunAt, DateTime.utc(2026, 12, 15, 15, 35, 8, 297, 196));
      expect(done.lastRunFailed, isFalse);
      expect(done.schedule.englishLabel, 'Every minute');
      final paused = list[1];
      expect(paused.isPaused, isTrue);
      expect(paused.canToggle, isTrue);
      expect(paused.enabled, isFalse);
      expect(paused.pausedReason, startsWith('Created paused'));
      expect(paused.schedule.cadence, RoutineCadence.daily);
      expect(paused.schedule.hour, 8);
    });

    test('reads {job} from pause and resume, and tolerates odd bodies', () {
      final r = RoutineDto.fromJobResponse({
        'job': {
          'id': 'j1',
          'prompt': 'Summarise my day',
          'state': 'scheduled',
          'next_run_at': '2026-12-16T08:00:00+00:00',
          'last_status': 'error',
          'last_error': 'model timed out',
        },
      })!;
      expect(r.name, 'Summarise my day');
      expect(r.enabled, isTrue);
      expect(r.nextRunAt, DateTime.utc(2026, 12, 16, 8));
      expect(r.lastRunFailed, isTrue);
      expect(RoutineDto.fromJobResponse({'error': 'x'}), isNull);
      expect(RoutineDto.listFromJson(null), isEmpty);
      expect(
        RoutineDto.listFromJson([
          {'id': 'a'},
        ]).single.name,
        'a',
      );
    });
  });
}
