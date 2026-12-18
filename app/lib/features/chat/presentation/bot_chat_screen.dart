import 'package:companion_api/companion_api.dart' as api;
import 'package:design_system/design_system.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router.dart';
import '../../../data/remote/companion_gateway.dart' show SessionDto;
import '../../../data/remote/management.dart';
import '../../../l10n/gen/app_localizations.dart';
import '../../bots/application/appearance_providers.dart';
import '../../bots/application/bots_providers.dart';
import '../../bots/presentation/appearance_sheets.dart';
import '../../shared/bot_avatar.dart';
import '../../shared/error_state_view.dart';
import '../application/bot_chat_providers.dart';
import '../application/chat_providers.dart';
import 'chat_backdrop.dart';
import 'chat_view.dart';
import 'side_chat_actions.dart';

/// A bot's chat: its Bot Chat, or the side chat [sessionId] (design:
/// BotChat). The header opens its profile and threads; the strip under it
/// leads to its task threads; the composer's Task mode makes a task.
class BotChatScreen extends ConsumerWidget {
  const BotChatScreen({
    super.key,
    required this.botId,
    this.sessionId,
    this.messageId,
    this.draft,
  });

  final String botId;
  final String? sessionId;

  /// A message to scroll to (a search result).
  final String? messageId;

  /// Text to start the composer with.
  final String? draft;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final p = DsPalette.of(context);
    final thread = (botId: botId, sessionId: sessionId);
    final target = ref.watch(botThreadTargetProvider(thread));
    final bot = ref.watch(botProvider(botId)).value;
    final running = ref.watch(runningCountProvider(botId));
    final name = bot?.displayName ?? target.value?.botName ?? botId;
    final chat = sessionId == null ? null : _sideChat(ref, botId, sessionId!);
    final subtitle = [
      if (bot?.role case final role? when role.isNotEmpty) role,
      if (running > 0) l10n.chatsTasksRunning(running),
    ].join(' · ');

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          tooltip: l10n.chatsBackToChats,
          onPressed: () =>
              context.canPop() ? context.pop() : context.go(Routes.home),
        ),
        titleSpacing: 0,
        title: InkWell(
          key: const ValueKey('bot-chat-profile'),
          borderRadius: BorderRadius.circular(DsRadius.field),
          onTap: () => context.push(Routes.botProfile(botId)),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Row(
              children: [
                if (bot != null)
                  BotAvatar(bot: bot, size: 36)
                else
                  const SizedBox.square(dimension: 36),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: DsTheme.display(
                          context,
                          size: 17,
                          weight: FontWeight.w600,
                        ),
                      ),
                      if (subtitle.isNotEmpty)
                        Text(
                          subtitle,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(fontSize: 12, color: p.textMuted),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        actions: [
          IconButton(
            key: const ValueKey('bot-chat-threads'),
            icon: const Icon(Icons.forum_outlined),
            tooltip: l10n.chatsAllThreads,
            onPressed: () => context.push(Routes.threads(botId)),
          ),
          if (chat != null)
            // A side chat: its actions and its own background, in one menu.
            SideChatMenuButton(
              key: const ValueKey('bot-chat-menu'),
              botId: botId,
              chat: chat,
              onBackground: () =>
                  showBackgroundSheet(context, botId, sessionId: sessionId),
              onGone: () =>
                  context.canPop() ? context.pop() : context.go(Routes.home),
            )
          else
            PopupMenuButton<String>(
              key: const ValueKey('bot-chat-menu'),
              tooltip: l10n.appearanceMenu,
              onSelected: (choice) => switch (choice) {
                'background' => showBackgroundSheet(
                  context,
                  botId,
                  sessionId: sessionId,
                ),
                _ => null,
              },
              itemBuilder: (context) => [
                PopupMenuItem(
                  key: const ValueKey('bot-chat-background'),
                  value: 'background',
                  child: Text(l10n.appearanceBackground),
                ),
              ],
            ),
          const SizedBox(width: 4),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(53),
          child: _ThreadStrip(
            botId: botId,
            sessionId: sessionId,
            title: chat?.title,
          ),
        ),
      ),
      body: target.when(
        loading: () => DsStateView.loading(title: l10n.chatLoading),
        error: (e, _) => ErrorStateView(
          error: e,
          title: l10n.chatErrorTitle,
          onRetry: () {
            ref.invalidate(botChatTargetProvider(botId));
            ref.invalidate(botThreadTargetProvider(thread));
          },
        ),
        data: (t) => ChatBackdrop(
          botId: botId,
          // A side chat's own background, else the bot's.
          background: backgroundFor(bot, sessionId),
          child: ChatView(
            key: ValueKey(t.sessionId),
            target: t,
            draft: draft,
            focusMessageId: messageId,
            greet: sessionId == null,
            sideChat: sessionId != null,
            onTask: (text) => context.push(Routes.newTask(botId, prompt: text)),
          ),
        ),
      ),
    );
  }
}

/// The side chat [sessionId] as the lists know it (its title, pin and
/// archive state), or a bare one until they have loaded.
SessionDto _sideChat(WidgetRef ref, String botId, String sessionId) {
  bool match(SessionDto s) => s.id == sessionId;
  final listed = ref.watch(sideChatsProvider(botId));
  final found = listed.value?.where(match).firstOrNull;
  if (found != null || !listed.hasValue) {
    return found ?? SessionDto(id: sessionId);
  }
  // Not listed: an archived chat (opened from Archived).
  return ref
          .watch(archivedChatsProvider(botId))
          .value
          ?.chats
          .where(match)
          .firstOrNull ??
      SessionDto(id: sessionId);
}

/// "Bot Chat", the side chat when one is open, and a chip per task.
class _ThreadStrip extends ConsumerWidget {
  const _ThreadStrip({
    required this.botId,
    required this.sessionId,
    this.title,
  });

  final String botId;
  final String? sessionId;

  /// The side chat's name, when it has one.
  final String? title;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final p = DsPalette.of(context);
    final tasks = ref.watch(tasksProvider(botId)).value ?? const <api.Task>[];
    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border(
          top: BorderSide(color: p.border),
          bottom: BorderSide(color: p.border),
        ),
      ),
      child: SizedBox(
        height: 52,
        child: ListView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          children: [
            _Chip(
              label: l10n.chatsBotChat,
              selected: sessionId == null,
              onTap: sessionId == null
                  ? null
                  : () => context.pushReplacement(Routes.bot(botId)),
            ),
            if (sessionId != null)
              _Chip(
                label: (title?.trim().isNotEmpty ?? false)
                    ? title!.trim()
                    : l10n.chatsSideChat,
                selected: true,
              ),
            for (final t in tasks)
              _Chip(
                label: t.name,
                icon: t.runningSince != null
                    ? Icons.autorenew_rounded
                    : Icons.schedule_rounded,
                iconColor: t.runningSince != null ? p.ok : null,
                onTap: () => context.push(Routes.task(botId, t.id)),
              ),
          ],
        ),
      ),
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip({
    required this.label,
    this.selected = false,
    this.icon,
    this.iconColor,
    this.onTap,
  });

  final String label;
  final bool selected;
  final IconData? icon;
  final Color? iconColor;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final p = DsPalette.of(context);
    final fg = selected ? p.background : p.text;
    return Padding(
      padding: const EdgeInsets.only(right: DsSpacing.s),
      child: Semantics(
        selected: selected,
        button: true,
        child: Material(
          color: selected ? p.text : const Color(0x00000000),
          shape: StadiumBorder(
            side: selected ? BorderSide.none : BorderSide(color: p.border),
          ),
          child: InkWell(
            customBorder: const StadiumBorder(),
            onTap: onTap,
            child: Container(
              height: 32,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (icon != null) ...[
                    Icon(icon, size: 15, color: iconColor ?? fg),
                    const SizedBox(width: 6),
                  ],
                  Text(
                    label,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                      color: fg,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// `/chat` (a message notification, "ask Hermes"): the main bot's Bot Chat,
/// with [draft] in the composer. The main bot is `default`, else the first.
class MainBotChatScreen extends ConsumerWidget {
  const MainBotChatScreen({super.key, this.draft});

  final String? draft;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final bots = ref.watch(botsProvider);
    // Without Hermes management there is no bot list: the main thread's bot.
    final fallback = isManagementNotSetUp(bots.error)
        ? ref.watch(chatTargetProvider)
        : null;
    final String? botId;
    if (bots.value case final list?) {
      botId = list.any((b) => b.id == 'default')
          ? 'default'
          : list.firstOrNull?.id;
    } else {
      botId = fallback?.value?.botId;
    }
    if (botId != null) return BotChatScreen(botId: botId, draft: draft);

    final error = fallback?.error ?? (fallback == null ? bots.error : null);
    final loaded = bots.hasValue || (fallback?.hasValue ?? false);
    return Scaffold(
      appBar: AppBar(),
      body: error != null
          ? ErrorStateView(
              error: error,
              title: l10n.chatErrorTitle,
              onRetry: () {
                ref.invalidate(allBotsProvider);
                ref.invalidate(chatTargetProvider);
              },
            )
          : loaded
          ? DsStateView(
              icon: Icons.smart_toy_outlined,
              title: l10n.chatNoBotTitle,
              message: l10n.chatNoBotMessage,
            )
          : DsStateView.loading(title: l10n.chatLoading),
    );
  }
}
