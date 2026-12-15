import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/db/app_database.dart';
import '../../../data/repositories/inbox_repository.dart';
import 'inbox_actions.dart';

/// The inbox repository. The app's wiring (database, sync engine) overrides
/// this; until that exists the inbox screens show their error state.
final inboxRepositoryProvider = Provider<InboxRepository>(
  (ref) => throw UnimplementedError('inboxRepositoryProvider not wired'),
);

final inboxActionsProvider = Provider<InboxActions>(
  (ref) => throw UnimplementedError('inboxActionsProvider not wired'),
);

/// Pending and unanswerable items, soonest expiry first.
final openInboxProvider = StreamProvider<List<InboxItem>>(
  (ref) => ref.watch(inboxRepositoryProvider).watchOpen(),
);

/// One item in any status, for a card opened from a notification.
final inboxItemProvider = StreamProvider.family<InboxItem?, String>(
  (ref, id) => ref.watch(inboxRepositoryProvider).watchItem(id),
);
