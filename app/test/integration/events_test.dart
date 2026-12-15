import 'package:flutter/widgets.dart' show AppLifecycleState;
import 'package:flutter_test/flutter_test.dart';

import '../../test_support/mock_companion/harness.dart';
import '../../test_support/mock_companion/mock_companion.dart';

// No testWidgets here: it would install the test binding, which answers
// every real HTTP request with a fake 400.
void main() {
  late Harness h;

  setUp(() async => h = await Harness.start());
  tearDown(() => h.dispose());

  List<MockRequest> opens() =>
      h.mock.requests.where((r) => r.path == '/events').toList();
  int inboxFetches() => h.mock.requests.where((r) => r.path == '/inbox').length;
  Future<int?> seq() => h.engine.settings.lastSeq(harnessServerId);

  test(
    '/events resumes from the stored seq after paused and resumed',
    () async {
      h.mock.eventsToSend.addAll({1: 'inbox.changed', 2: 'inbox.changed'});
      await h.engine.connect();
      await Harness.until(
        () async => await seq() == 2,
        reason: 'the seq of the last event to be stored',
      );
      expect(opens().first.lastEventId, isNull);

      h.guard.handle(AppLifecycleState.paused);
      await Future<void>.delayed(const Duration(milliseconds: 300));
      expect(opens(), hasLength(1), reason: 'no socket in the background');

      h.mock.eventsToSend[3] = 'inbox.changed';
      h.guard.handle(AppLifecycleState.resumed);
      await Harness.until(
        () async => await seq() == 3,
        reason: 'the event sent while away to arrive',
      );
      expect(opens().last.lastEventId, '2');
    },
  );

  test(
    'a stored seq the companion pruned: reset, resync from the start',
    () async {
      await h.engine.settings.setLastSeq(harnessServerId, 3);
      h.mock.eventsFloor = 10; // events 1..9 are gone
      h.mock.eventsToSend[12] = 'inbox.changed';

      await h.engine.connect();

      // The first connection asked from 3 and was reset; then the app cleared
      // the seq, refetched the inbox and reopened /events from the start.
      await Harness.until(
        () async => opens().length >= 2,
        reason: '/events to reopen after the reset',
      );
      expect(opens().first.lastEventId, '3');
      expect(opens()[1].lastEventId, isNull);
      expect(inboxFetches(), greaterThanOrEqualTo(2), reason: 'inbox redone');

      // And it follows the new numbering from then on.
      await Harness.until(
        () async => await seq() == 12,
        reason: 'the post-reset event to be stored',
      );
      expect(opens(), hasLength(2), reason: 'no reset loop');
    },
  );
}
