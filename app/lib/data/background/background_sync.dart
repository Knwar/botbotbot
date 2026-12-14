import 'package:drift/drift.dart';

import '../db/app_database.dart';
import '../remote/companion_gateway.dart';
import '../repositories/inbox_repository.dart';
import '../sync/outbox.dart';

/// Posts the push-fallback notification for one inbox item. It has **no
/// action buttons**: background sync holds no action token, so a tap opens
/// the card and the user answers there (spec §8).
abstract interface class PendingItemNotifier {
  Future<void> notifyPending(InboxItem item);
}

/// The push fallback (spec §8 "Background sync"): `GET /inbox`, store it, and
/// post a local notification for each pending approval or clarify item that
/// was neither pushed (and acked) nor notified locally before.
class BackgroundSync {
  BackgroundSync({
    required AppDatabase db,
    required this._gateway,
    required this._notifier,
    DateTime Function()? clock,
  }) : _db = db,
       _now = clock ?? DateTime.now,
       _inbox = InboxRepository(db, OutboxStore(db), clock: clock);

  final AppDatabase _db;
  final CompanionGateway _gateway;
  final PendingItemNotifier _notifier;
  final DateTime Function() _now;
  final InboxRepository _inbox;

  static const notifiableKinds = ['approval', 'clarify'];

  /// Runs once. Returns how many notifications were posted.
  Future<int> run() async {
    final remote = await _gateway.getPendingInbox();
    await _inbox.mergePending(remote);
    final ids = remote.map((d) => d.id).toList();
    final now = _now();
    final candidates =
        await (_db.select(_db.inboxItems)..where(
              (i) =>
                  i.id.isIn(ids) &
                  i.status.equals(InboxStatus.pending) &
                  i.kind.isIn(notifiableKinds) &
                  i.notifiedLocally.equals(false) &
                  (i.expiresAt.isNull() | i.expiresAt.isBiggerThanValue(now)),
            ))
            .get();
    for (final item in candidates) {
      await _notifier.notifyPending(item);
      await _inbox.markNotified(item.id);
    }
    return candidates.length;
  }
}
