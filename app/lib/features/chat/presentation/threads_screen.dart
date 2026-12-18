import 'package:companion_api/companion_api.dart' as api;
import 'package:design_system/design_system.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router.dart';
import '../../../data/remote/companion_gateway.dart' show RemoteError;
import '../../../data/remote/providers.dart';
import '../../../l10n/gen/app_localizations.dart';
import '../../bots/application/bots_providers.dart';
import '../../chats/presentation/chats_format.dart';
import '../../shared/bot_avatar.dart';
import '../application/bot_chat_providers.dart';
import 'side_chat_actions.dart';

/// A bot's threads: its Bot Chat (pinned), its task threads and its side
/// chats, with "New chat" and "New task" (design: Threads).
class ThreadsScreen extends ConsumerStatefulWidget {
  const ThreadsScreen({super.key, required this.botId, this.now});

  final String botId;

  /// The clock the row times are relative to (tests).
  final DateTime Function()? now;

  @override
  ConsumerState<ThreadsScreen> createState() => _ThreadsScreenState();
}

class _ThreadsScreenState extends ConsumerState<ThreadsScreen> {
  var _opening = false;

  String get _botId => widget.botId;

  Future<void> _refresh() async {
    ref
      ..invalidate(activityProvider)
      ..invalidate(sideChatsProvider(_botId));
    await ref
        .refresh(tasksProvider(_botId).future)
        .then((_) {}, onError: (_) {});
  }

  /// Opens a new side chat: a new Hermes session of the bot.
  Future<void> _newChat() async {
    final l10n = AppLocalizations.of(context);
    setState(() => _opening = true);
    try {
      final s = await ref.read(gatewayProvider).createSession(_botId);
      ref.invalidate(sideChatsProvider(_botId));
      if (mounted) await context.push(Routes.bot(_botId, sessionId: s.id));
    } on RemoteError catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(failureText(context, e, l10n.chatsNewChatFailed)),
        ),
      );
    } finally {
      if (mounted) setState(() => _opening = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final p = DsPalette.of(context);
    final bot = ref.watch(botProvider(_botId)).value;
    final tasks = ref.watch(tasksProvider(_botId));
    final sideChats = ref.watch(sideChatsProvider(_botId));
    final running = {
      for (final r
          in ref.watch(activityProvider).value?.running ??
              const <api.ActivityRunning>[])
        r.taskId: r,
    };
    final now = widget.now?.call() ?? DateTime.now();

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        title: Row(
          children: [
            if (bot != null) ...[
              BotAvatar(bot: bot, size: 32),
              const SizedBox(width: 10),
            ],
            Expanded(
              child: Text(
                l10n.chatsThreadsTitle(bot?.displayName ?? _botId),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            key: const ValueKey('threads-search'),
            icon: const Icon(Icons.search_rounded),
            tooltip: l10n.chatsSideChatSearch,
            onPressed: () => context.push(Routes.searchChats(_botId)),
          ),
          IconButton(
            key: const ValueKey('threads-other'),
            icon: const Icon(Icons.forum_outlined),
            tooltip: l10n.otherChatsAction,
            onPressed: () => context.push(Routes.otherChats(_botId)),
          ),
          IconButton(
            key: const ValueKey('threads-archived'),
            icon: const Icon(Icons.archive_outlined),
            tooltip: l10n.chatsArchivedAction,
            onPressed: () => context.push(Routes.archivedChats(_botId)),
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _refresh,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          children: [
            Material(
              color: p.surface,
              borderRadius: BorderRadius.circular(DsRadius.card),
              child: InkWell(
                key: const ValueKey('threads-bot-chat'),
                borderRadius: BorderRadius.circular(DsRadius.card),
                onTap: () => context.push(Routes.bot(_botId)),
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: _ThreadRow(
                    icon: const DsIconTile(
                      icon: Icons.push_pin_outlined,
                      tone: DsTone.accent,
                      size: 40,
                    ),
                    title: l10n.chatsBotChat,
                    titleStyle: DsTheme.display(
                      context,
                      size: 16,
                      weight: FontWeight.w600,
                    ),
                    subtitle: l10n.chatsBotChatAbout,
                  ),
                ),
              ),
            ),
            DsSectionLabel(l10n.chatsTaskThreads(tasks.value?.length ?? 0)),
            ...switch (tasks) {
              AsyncValue(:final value?) when value.isEmpty => [
                _Note(l10n.chatsNoTaskThreads),
              ],
              AsyncValue(:final value?) => [
                for (final t in value)
                  _TaskRow(task: t, running: running[t.id], now: now),
              ],
              AsyncValue(:final error?) => [
                _Note(
                  failureText(context, error, l10n.chatsLoadFailed),
                  onRetry: () => ref.invalidate(tasksProvider(_botId)),
                ),
              ],
              _ => [const _Loading()],
            },
            DsSectionLabel(l10n.chatsSideChats(sideChats.value?.length ?? 0)),
            ...switch (sideChats) {
              AsyncValue(:final value?) when value.isEmpty => [
                _Note(l10n.chatsNoSideChats),
              ],
              AsyncValue(:final value?) => [
                for (final s in value)
                  InkWell(
                    key: ValueKey('side-chat-row-${s.id}'),
                    onTap: () =>
                        context.push(Routes.bot(_botId, sessionId: s.id)),
                    onLongPress: () =>
                        showSideChatSheet(context, ref, botId: _botId, chat: s),
                    child: Padding(
                      padding: const EdgeInsets.only(
                        left: 4,
                        top: 4,
                        bottom: 4,
                      ),
                      child: _ThreadRow(
                        icon: Semantics(
                          label: s.pinned ? l10n.chatsPinned : null,
                          child: DsIconTile(
                            icon: s.pinned
                                ? Icons.push_pin_rounded
                                : Icons.chat_bubble_outline_rounded,
                            tone: s.pinned ? DsTone.accent : DsTone.neutral,
                            size: 40,
                          ),
                        ),
                        title: (s.title?.trim().isNotEmpty ?? false)
                            ? s.title!.trim()
                            : l10n.chatsUntitledChat,
                        time: s.lastActive == null
                            ? null
                            : chatTimeLabel(context, s.lastActive!, now: now),
                        trailing: SideChatMenuButton(botId: _botId, chat: s),
                      ),
                    ),
                  ),
              ],
              AsyncValue(:final error?) => [
                _Note(
                  failureText(context, error, l10n.chatsLoadFailed),
                  onRetry: () => ref.invalidate(sideChatsProvider(_botId)),
                ),
              ],
              _ => [const _Loading()],
            },
          ],
        ),
      ),
      bottomNavigationBar: DecoratedBox(
        decoration: BoxDecoration(
          color: p.chrome,
          border: Border(top: BorderSide(color: p.border)),
        ),
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
            child: Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    key: const ValueKey('threads-new-chat'),
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size.fromHeight(48),
                      shape: const StadiumBorder(),
                      side: BorderSide(color: p.border),
                      foregroundColor: p.text,
                    ),
                    onPressed: _opening ? null : _newChat,
                    icon: _opening
                        ? const SizedBox.square(
                            dimension: 16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.add_comment_outlined, size: 18),
                    label: Text(l10n.chatsNewChat),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: FilledButton.icon(
                    key: const ValueKey('threads-new-task'),
                    style: FilledButton.styleFrom(
                      minimumSize: const Size.fromHeight(48),
                    ),
                    onPressed: () => context.push(Routes.newTask(_botId)),
                    icon: const Icon(Icons.schedule_rounded, size: 18),
                    label: Text(l10n.chatsNewTask),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _TaskRow extends StatelessWidget {
  const _TaskRow({
    required this.task,
    required this.running,
    required this.now,
  });

  final api.Task task;
  final api.ActivityRunning? running;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final p = DsPalette.of(context);
    final t = task;
    final r = running;
    final isRunning = r != null || t.runningSince != null;
    final String state;
    if (isRunning) {
      final step = r?.step;
      final steps = r?.steps;
      state = step != null && steps != null
          ? l10n.chatsTaskRunningStep(step, steps)
          : l10n.chatsTaskRunning;
    } else if (!t.enabled) {
      state = l10n.chatsTaskPaused;
    } else {
      state = switch (t.lastStatus) {
        'ok' => l10n.chatsTaskLastOk,
        'failed' => l10n.chatsTaskLastFailed,
        _ => l10n.chatsTaskNotRun,
      };
    }
    final at = isRunning ? now : t.lastRunAt;
    return InkWell(
      onTap: () => context.push(Routes.task(t.botId, t.id)),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 10),
        child: _ThreadRow(
          icon: DsIconTile(
            icon: isRunning
                ? Icons.autorenew_rounded
                : t.enabled
                ? Icons.schedule_rounded
                : Icons.pause_rounded,
            tone: isRunning ? DsTone.ok : DsTone.neutral,
            size: 40,
          ),
          title: t.name,
          subtitle: isRunning ? state : '${t.schedule.display} · $state',
          subtitleColor: isRunning
              ? p.ok
              : t.lastStatus == 'failed' && t.enabled
              ? p.danger
              : null,
          time: at == null ? null : chatTimeLabel(context, at, now: now),
        ),
      ),
    );
  }
}

class _ThreadRow extends StatelessWidget {
  const _ThreadRow({
    required this.icon,
    required this.title,
    this.titleStyle,
    this.subtitle,
    this.subtitleColor,
    this.time,
    this.trailing,
  });

  final Widget icon;
  final String title;
  final TextStyle? titleStyle;
  final String? subtitle;
  final Color? subtitleColor;
  final String? time;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final p = DsPalette.of(context);
    return Row(
      children: [
        icon,
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style:
                    titleStyle ??
                    TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: p.text,
                    ),
              ),
              if (subtitle != null) ...[
                const SizedBox(height: 3),
                Text(
                  subtitle!,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 13,
                    height: 1.35,
                    color: subtitleColor ?? p.textMuted,
                  ),
                ),
              ],
            ],
          ),
        ),
        if (time != null) ...[
          const SizedBox(width: DsSpacing.s),
          Text(time!, style: TextStyle(fontSize: 12, color: p.textFaint)),
        ],
        ?trailing,
      ],
    );
  }
}

/// A quiet line in place of a section's rows (empty, or failed to load).
class _Note extends StatelessWidget {
  const _Note(this.text, {this.onRetry});

  final String text;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final p = DsPalette.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 6, 4, 6),
      child: Row(
        children: [
          Expanded(
            child: Text(
              text,
              style: TextStyle(fontSize: 13, color: p.textMuted, height: 1.4),
            ),
          ),
          if (onRetry != null)
            TextButton(onPressed: onRetry, child: Text(l10n.stateRetry)),
        ],
      ),
    );
  }
}

class _Loading extends StatelessWidget {
  const _Loading();

  @override
  Widget build(BuildContext context) => const Padding(
    padding: EdgeInsets.all(DsSpacing.m),
    child: Center(child: CircularProgressIndicator()),
  );
}
