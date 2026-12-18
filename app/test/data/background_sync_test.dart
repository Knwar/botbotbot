import 'package:botbotbot/data/background/background_sync.dart';
import 'package:botbotbot/data/background/local_notifier.dart';
import 'package:botbotbot/data/db/app_database.dart';
import 'package:botbotbot/data/remote/companion_gateway.dart';
import 'package:botbotbot/data/repositories/inbox_repository.dart';
import 'package:botbotbot/data/sync/outbox.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/fakes.dart';

class RecordingNotifier implements PendingItemNotifier {
  final posted = <String>[];
  @override
  Future<void> notifyPending(InboxItem item) async => posted.add(item.id);
}

void main() {
  late AppDatabase db;
  late FakeGateway gateway;
  late FakeClock clock;
  late RecordingNotifier notifier;
  late BackgroundSync sync;
  late InboxRepository inbox;

  setUp(() {
    db = memoryDatabase();
    gateway = FakeGateway();
    clock = FakeClock();
    notifier = RecordingNotifier();
    sync = BackgroundSync(
      db: db,
      gateway: gateway,
      notifier: notifier,
      clock: clock.call,
    );
    inbox = InboxRepository(db, OutboxStore(db), clock: clock.call);
  });

  tearDown(() => db.close());

  test('notifies each new pending approval and clarify item once', () async {
    gateway.inbox = [
      item('approval'),
      item('clarify', kind: 'clarify'),
      item('failure', kind: 'failure'),
      item('unanswerable', status: 'unanswerable', answerable: false),
      item(
        'expired-by-clock',
        expiresAt: clock.now.subtract(const Duration(seconds: 1)),
      ),
    ];

    expect(await sync.run(), 2);
    expect(notifier.posted, ['approval', 'clarify']);
    expect(gateway.calls, ['inbox']);

    // The result is stored, and the items are marked.
    expect((await inbox.item('approval'))!.notifiedLocally, isTrue);
    expect((await inbox.item('failure'))!.status, 'pending');

    // The next run (15 minutes later) posts nothing new.
    clock.advance(const Duration(minutes: 15));
    expect(await sync.run(), 0);
    expect(notifier.posted, hasLength(2));
  });

  test('an item whose push was acked is not notified again', () async {
    gateway.inbox = [item('pushed'), item('missed')];
    await inbox.mergePending([item('pushed')]);
    await inbox.markNotified('pushed'); // the push handler, on ack
    await sync.run();
    expect(notifier.posted, ['missed']);
  });

  test(
    'a pending item already answered on this phone is not notified',
    () async {
      await inbox.mergePending([item('i1')]);
      await inbox.resolve('i1', {'choice': 'once'}); // queued, not sent yet
      gateway.inbox = [item('i1')];
      await sync.run();
      expect(notifier.posted, isEmpty);
    },
  );

  test('offline: the error reaches the task, nothing is posted', () async {
    gateway.failNext('inbox', [const OfflineError()]);
    await expectLater(sync.run(), throwsA(isA<OfflineError>()));
    expect(notifier.posted, isEmpty);
  });

  group('the notification', () {
    const strings = PendingNotificationStrings(
      channelName: 'Approvals and questions',
      title: 'Your bot is waiting for you',
      approvalBody: 'A step needs your approval.',
      clarifyBody: 'Your bot has a question.',
    );

    test('has no action buttons and a generic, public preview', () {
      final d = pendingItemAndroidDetails(strings);
      expect(d.actions, isEmpty);
      expect(d.fullScreenIntent, isFalse);
      expect(d.visibility, NotificationVisibility.public);
      expect(d.importance, Importance.high);
      expect(d.channelId, approvalsChannelId);
    });

    test('carries the bot\'s picture when there is one', () {
      expect(pendingItemAndroidDetails(strings).largeIcon, isNull);
      final d = pendingItemAndroidDetails(strings, picture: '/p/b.png');
      expect((d.largeIcon! as FilePathAndroidBitmap).data, '/p/b.png');
    });

    test('opens the item card and has a stable ID', () async {
      await inbox.mergePending([item('i-42', botId: 'work')]);
      final row = (await inbox.item('i-42'))!;
      expect(inboxItemRoute(row), '/bots/work/inbox/i-42');
      expect(notificationIdFor('i-42'), notificationIdFor('i-42'));
      expect(notificationIdFor('i-42'), isNot(notificationIdFor('i-43')));
      expect(notificationIdFor('i-42'), inInclusiveRange(0, 0x7fffffff));
    });
  });
}
