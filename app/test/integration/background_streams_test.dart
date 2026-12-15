import 'package:flutter/widgets.dart' show AppLifecycleState;
import 'package:flutter_test/flutter_test.dart';

import '../../test_support/mock_companion/harness.dart';
import '../../test_support/mock_companion/mock_companion.dart';

// Both streams the gateway opens are registered with the BackgroundStreamGuard
// (spec §8: every stream closes on `paused`). A second request after
// `resumed` proves the first connection was dropped, since a live connection
// is never reopened.
//
// No testWidgets here: it would install the test binding, which answers
// every real HTTP request with a fake 400.
void main() {
  late Harness h;

  setUp(() async => h = await Harness.start());
  tearDown(() => h.dispose());

  Future<void> settle() =>
      Future<void>.delayed(const Duration(milliseconds: 300));

  test('/events closes on paused and reopens on resumed', () async {
    final sub = h.gateway.events(lastSeq: 5).listen((_) {});
    addTearDown(sub.cancel);
    List<MockRequest> opens() =>
        h.mock.requests.where((r) => r.path == '/events').toList();

    await Harness.until(
      () async => opens().length == 1,
      reason: '/events to open',
    );

    h.guard.handle(AppLifecycleState.paused);
    await settle();
    expect(opens(), hasLength(1), reason: 'no reconnect in the background');

    h.guard.handle(AppLifecycleState.resumed);
    await Harness.until(
      () async => opens().length == 2,
      reason: '/events to reopen after resumed',
    );
    expect(opens().last.lastEventId, '5');
  });

  test(
    'a run stream closes on paused and resumes after its last event',
    () async {
      h.mock.runInputs['r1'] = 'list files';
      h.mock.holdRunStream = true; // open, not ended: only pause can close it
      h.mock.dropRunStreamAfter = 3;
      final sub = h.gateway.runEvents('default', 'r1').listen((_) {});
      addTearDown(sub.cancel);

      await Harness.until(
        () async => h.mock.runStreamRequests.length == 1,
        reason: 'the run stream to open',
      );
      await settle(); // let the first three events arrive

      h.guard.handle(AppLifecycleState.paused);
      await settle();
      expect(h.mock.runStreamRequests, hasLength(1));

      h.guard.handle(AppLifecycleState.resumed);
      await Harness.until(
        () async => h.mock.runStreamRequests.length == 2,
        reason: 'the run stream to reopen after resumed',
      );
      expect(h.mock.runStreamRequests.last.lastEventId, '3');
    },
  );
}
