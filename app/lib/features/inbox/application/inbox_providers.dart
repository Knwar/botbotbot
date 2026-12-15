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
    // "Run as task": the user's original message (else the summary) goes out as a task in the bot's
    // main session (X-Hermes-Session-Id, spec §8). Left out when the server
    // has no runs.
    runAsTask: ref.watch(serverFeatureProvider(ServerFeature.runs))
        ? (item) async => engine.runs.startTask(
            botId: item.botId,
            sessionId: (await engine.servers.mainSession(item.botId))?.id,
            input: await engine.inbox.originalRequest(item) ?? item.summary,
          )
        : null,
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
