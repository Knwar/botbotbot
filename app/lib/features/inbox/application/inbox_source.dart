import 'package:companion_api/companion_api.dart' as api;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/router.dart';
import '../../../data/db/app_database.dart';
import '../../../data/providers.dart';
import '../../bots/application/bots_providers.dart';

/// Where a request for the user was raised.
enum InboxPlace {
  /// A run of a scheduled task, or the follow-up chat in its thread.
  task,

  /// The bot's Bot Chat: its card shows there, inline.
  botChat,

  /// Another conversation with the bot.
  sideChat,

  /// No session to tell by.
  bot,
}

/// Where [InboxItem] came from, and the screen that shows that place.
typedef InboxSource = ({
  InboxPlace place,
  String botId,
  String? sessionId,
  String? taskId,
  String? taskName,
});

extension InboxSourceRoute on InboxSource {
  /// The task's thread, or the chat the request was raised in.
  String get route => switch (place) {
    InboxPlace.task => Routes.task(botId, taskId!),
    InboxPlace.sideChat => Routes.bot(botId, sessionId: sessionId),
    InboxPlace.botChat || InboxPlace.bot => Routes.bot(botId),
  };
}

/// The source of a request raised by [key]'s bot in [key]'s session: a task
/// when the session is one of its runs (`GET /activity`) or its follow-up
/// chat, the Bot Chat when it is that, else a side chat.
final inboxSourceProvider =
    FutureProvider.family<InboxSource, ({String botId, String? sessionId})>((
      ref,
      key,
    ) async {
      final (:botId, :sessionId) = key;
      InboxSource at(InboxPlace place, {String? taskId, String? name}) => (
        place: place,
        botId: botId,
        sessionId: sessionId,
        taskId: taskId,
        taskName: name,
      );
      if (sessionId == null) return at(InboxPlace.bot);
      final activity = ref.watch(activityProvider).value;
      for (final r in activity?.running ?? const <api.ActivityRunning>[]) {
        if (r.sessionId == sessionId) {
          return at(InboxPlace.task, taskId: r.taskId, name: r.name);
        }
      }
      for (final r in activity?.recent ?? const <api.ActivityRecent>[]) {
        if (r.sessionId == sessionId) {
          return at(InboxPlace.task, taskId: r.taskId, name: r.name);
        }
      }
      final tasks = ref.watch(tasksProvider(botId)).value ?? const <api.Task>[];
      for (final t in tasks) {
        if (t.chatSessionId == sessionId) {
          return at(InboxPlace.task, taskId: t.id, name: t.name);
        }
      }
      final engine = ref.watch(syncEngineProvider);
      await engine.ready;
      final main = await engine.servers.mainSession(botId);
      return at(
        main?.id == sessionId ? InboxPlace.botChat : InboxPlace.sideChat,
      );
    });

/// [inboxSourceProvider] of [item].
FutureProvider<InboxSource> inboxSourceOf(InboxItem item) =>
    inboxSourceProvider((botId: item.botId, sessionId: item.sessionId));
