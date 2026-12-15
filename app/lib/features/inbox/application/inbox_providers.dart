import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/db/app_database.dart';
import '../../../data/repositories/inbox_repository.dart';
import '../../../data/providers.dart';
import '../../../data/remote/providers.dart';
import 'inbox_actions.dart';

/// The inbox repository of the paired server's sync engine.
final inboxRepositoryProvider = Provider<InboxRepository>(
  (ref) => ref.watch(syncEngineProvider).inbox,
);

final inboxActionsProvider = Provider<InboxActions>((ref) {
  final engine = ref.watch(syncEngineProvider);
  return InboxActions(
    inbox: ref.watch(inboxRepositoryProvider),
    gateway: ref.watch(gatewayProvider),
    // "Run as task": the request's summary goes out as a task.
    runAsTask: (item) => engine.runs.startTask(
      botId: item.botId,
      sessionId: null,
      input: item.summary,
    ),
  );
});

/// Pending and unanswerable items, soonest expiry first.
final openInboxProvider = StreamProvider<List<InboxItem>>(
  (ref) => ref.watch(inboxRepositoryProvider).watchOpen(),
);

/// One item in any status, for a card opened from a notification.
final inboxItemProvider = StreamProvider.family<InboxItem?, String>(
  (ref, id) => ref.watch(inboxRepositoryProvider).watchItem(id),
);
