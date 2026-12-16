import 'package:botbotbot/data/remote/companion_gateway.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../test_support/mock_companion/harness.dart';

// No testWidgets: the test binding would fake every real HTTP request.
void main() {
  late Harness h;

  setUp(() async {
    h = await Harness.start();
    h.mock.jobs.addAll([
      {
        'id': 'brief1',
        'name': 'Morning brief',
        'schedule': {
          'kind': 'cron',
          'expr': '0 8 * * *',
          'display': '0 8 * * *',
        },
        'state': 'scheduled',
        'enabled': true,
        'next_run_at': '2026-12-16T08:00:00+00:00',
      },
      {
        'id': 'once1',
        'name': 'One-off',
        'schedule': {'kind': 'interval', 'minutes': 1, 'display': 'every 1m'},
        'state': 'completed',
        'enabled': false,
      },
    ]);
  });
  tearDown(() => h.dispose());

  test('lists jobs with include_disabled through real dio', () async {
    final list = await h.gateway.listRoutines('default');
    expect(list.map((r) => r.id), ['brief1', 'once1']);
    expect(list.first.schedule.englishLabel, 'Every day · 08:00');
    // The mock lists paused and finished jobs only for include_disabled=true.
    expect(h.mock.requests.last.path, contains('/hermes/api/jobs'));
  });

  test(
    'pause and resume answer the job; resuming a finished one fails',
    () async {
      final paused = await h.gateway.pauseRoutine('default', 'brief1');
      expect(paused.isPaused, isTrue);
      final resumed = await h.gateway.resumeRoutine('default', 'brief1');
      expect(resumed.isPaused, isFalse);
      expect(resumed.enabled, isTrue);
      await expectLater(
        h.gateway.resumeRoutine('default', 'once1'),
        throwsA(isA<RemoteError>()),
      );
    },
  );
}
