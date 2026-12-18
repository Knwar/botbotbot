import 'package:companion_api/companion_api.dart' as api;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/remote/companion_gateway.dart';
import '../../../data/remote/management.dart';
import '../../../data/remote/providers.dart';
import '../../bots/application/bots_providers.dart';
import 'chat_providers.dart';

/// A bot's Bot Chat (no session) or one of its side chats.
typedef BotThread = ({String botId, String? sessionId});

/// What a bot's chat screen talks to: its Bot Chat, or the side chat
/// `sessionId`. Without Hermes management the main bot still chats, in the
/// thread the app found for it before bots existed ([chatTargetProvider]).
final botThreadTargetProvider = FutureProvider.family<ChatTarget, BotThread>((
  ref,
  thread,
) async {
  final sessionId = thread.sessionId;
  if (sessionId != null) {
    return ChatTarget(
      serverId: ref.watch(serverUrlProvider).value!,
      botId: thread.botId,
      botName:
          ref.watch(botProvider(thread.botId)).value?.displayName ??
          thread.botId,
      sessionId: sessionId,
    );
  }
  try {
    return await ref.watch(botChatTargetProvider(thread.botId).future);
  } on RemoteError catch (e) {
    if (!isManagementNotSetUp(e)) rethrow;
    final main = await ref.watch(chatTargetProvider.future);
    if (main == null || main.botId != thread.botId) rethrow;
    return main;
  }
});

/// The session title Hermes gives a bot's Bot Chat.
const botChatTitle = 'Bot Chat';

/// A bot's side chats: its Hermes sessions other than the Bot Chat and its
/// tasks' follow-up chats.
final sideChatsProvider = FutureProvider.family<List<SessionDto>, String>((
  ref,
  botId,
) async {
  final sessions = await ref.watch(gatewayProvider).listSessions(botId);
  String? botChat;
  try {
    botChat = (await ref.watch(botChatTargetProvider(botId).future)).sessionId;
  } on RemoteError {
    botChat = null;
  }
  final tasks = ref.watch(tasksProvider(botId)).value ?? const <api.Task>[];
  final taskChats = {for (final t in tasks) ?t.chatSessionId};
  return [
    for (final s in sessions)
      if (s.id != botChat &&
          s.title != botChatTitle &&
          !taskChats.contains(s.id))
        s,
  ];
});

/// How many tasks [botId] is running now.
final runningCountProvider = Provider.family<int, String>(
  (ref, botId) =>
      ref
          .watch(activityProvider)
          .value
          ?.running
          .where((r) => r.botId == botId)
          .length ??
      0,
);
