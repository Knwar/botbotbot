import 'dart:async';

import 'package:companion_api/companion_api.dart' as api;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/db/app_database.dart';
import '../../../data/providers.dart';
import '../../bots/application/bots_providers.dart';
import '../../inbox/application/inbox_providers.dart';

/// The newest message of a bot's Bot Chat in the local store: the preview
/// line of its row on Chats. A Bot Chat this phone has not opened yet is
/// loaded for it (`SyncEngine.previewBotChat`); null until then.
final lastMessageProvider = StreamProvider.family<Message?, String>((
  ref,
  botId,
) {
  final engine = ref.watch(syncEngineProvider);
  return engine.servers.watchMainSession(botId).asyncExpand((s) {
    if (s == null) {
      unawaited(engine.previewBotChat(botId));
      return Stream<Message?>.value(null);
    }
    return engine.messages.watchSession(s.id).map(_newest);
  });
});

Message? _newest(List<Message> messages) {
  for (final m in messages.reversed) {
    if (m.content.trim().isNotEmpty) return m;
  }
  return null;
}

/// The task each bot is running now (the first, when several are), from
/// `GET /activity`. Empty while activity is unknown.
final runningByBotProvider = Provider<Map<String, api.ActivityRunning>>((ref) {
  final running = ref.watch(activityProvider).value?.running ?? const [];
  return {for (final r in running.reversed) r.botId: r};
});

/// The bots with an approval or a question open (Needs you).
final needsYouBotsProvider = Provider<Set<String>>(
  (ref) => {
    for (final i in ref.watch(openInboxProvider).value ?? const <InboxItem>[])
      i.botId,
  },
);
