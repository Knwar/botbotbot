import 'package:companion_api/companion_api.dart' as api;
import 'package:design_system/design_system.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router.dart';
import '../../../l10n/gen/app_localizations.dart';
import '../../bots/application/bots_providers.dart';
import '../../../data/db/app_database.dart';
import '../../inbox/application/inbox_providers.dart';
import '../../inbox/application/inbox_source.dart';
import '../../inbox/presentation/inbox_card.dart';
import '../../messaging/application/messaging_providers.dart';
import '../../messaging/presentation/pairing_card.dart';
import '../../shared/bot_avatar.dart';
import '../../shared/error_state_view.dart';
import '../../tasks/presentation/task_format.dart';
import '../../webhooks/presentation/webhooks_screen.dart' show WebhookRunRow;

/// What runs now, next and lately (design: Activity): what needs the user
/// (the inbox), running tasks with their progress, the next runs and the
/// recent ones. A row opens the task's thread.
class ActivityScreen extends ConsumerWidget {
  const ActivityScreen({super.key});

  Future<void> _refresh(WidgetRef ref) async {
    ref.invalidate(allBotsProvider);
    ref
      ..invalidate(activityProvider)
      ..invalidate(pairingRequestsProvider);
    await ref.read(activityProvider.future);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final activity = ref.watch(activityProvider);
    final needsYou = ref.watch(openInboxProvider).value ?? const [];
    // People asking to message a bot on a platform (DM pairing).
    final asking =
        ref.watch(pairingRequestsProvider).value ??
        const <api.PairingRequest>[];
    final waiting = needsYou.length + asking.length;
    final bots = {
      for (final b in ref.watch(botsProvider).value ?? const <api.Bot>[])
        b.id: b,
    };

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            DsScreenTitle(l10n.navActivity),
            Expanded(
              child: activity.when(
                loading: () =>
                    DsStateView.loading(title: l10n.tasksActivityLoading),
                error: (e, _) => ErrorStateView(
                  error: e,
                  title: l10n.tasksActivityErrorTitle,
                  onRetry: () => ref.invalidate(activityProvider),
                ),
                data: (a) {
                  final empty =
                      waiting == 0 &&
                      a.running.isEmpty &&
                      a.upNext.isEmpty &&
                      a.recent.isEmpty &&
                      a.webhookRuns.isEmpty;
                  return RefreshIndicator(
                    onRefresh: () => _refresh(ref),
                    child: empty
                        ? LayoutBuilder(
                            builder: (context, box) => SingleChildScrollView(
                              physics: const AlwaysScrollableScrollPhysics(),
                              child: SizedBox(
                                height: box.maxHeight,
                                child: DsStateView(
                                  icon: Icons.schedule_rounded,
                                  title: l10n.tasksActivityEmptyTitle,
                                  message: l10n.tasksActivityEmptyMessage,
                                ),
                              ),
                            ),
                          )
                        : ListView(
                            physics: const AlwaysScrollableScrollPhysics(),
                            padding: const EdgeInsets.fromLTRB(16, 6, 16, 24),
                            children: [
                              if (waiting > 0) ...[
                                _Label(
                                  l10n.tasksActivityNeedsYou(waiting),
                                  tone: DsTone.warn,
                                  first: true,
                                ),
                                for (final item in needsYou)
                                  Padding(
                                    padding: const EdgeInsets.only(bottom: 10),
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.stretch,
                                      children: [
                                        _NeedsYouSource(
                                          item: item,
                                          botName:
                                              bots[item.botId]?.displayName ??
                                              item.botId,
                                        ),
                                        InboxCard(
                                          key: ValueKey(item.id),
                                          item: item,
                                        ),
                                      ],
                                    ),
                                  ),
                                for (final r in asking)
                                  Padding(
                                    padding: const EdgeInsets.only(bottom: 10),
                                    child: PairingRequestCard(
                                      key: ValueKey(
                                        'needs-you-pairing-${r.requestId}',
                                      ),
                                      request: r,
                                      botName:
                                          bots[r.botId]?.displayName ?? r.botId,
                                    ),
                                  ),
                              ],
                              if (a.running.isNotEmpty) ...[
                                _Label(
                                  l10n.tasksActivityRunning(a.running.length),
                                  tone: DsTone.ok,
                                  first: waiting == 0,
                                ),
                                for (final r in a.running)
                                  _RunningRow(run: r, bot: bots[r.botId]),
                              ],
                              if (a.upNext.isNotEmpty) ...[
                                _Label(l10n.tasksActivityUpNext),
                                for (final (i, n) in a.upNext.indexed)
                                  _UpNextRow(
                                    next: n,
                                    botName:
                                        bots[n.botId]?.displayName ?? n.botId,
                                    divider: i > 0,
                                  ),
                              ],
                              if (a.recent.isNotEmpty) ...[
                                _Label(l10n.tasksActivityRecent),
                                for (final (i, r) in a.recent.indexed)
                                  _RecentRow(
                                    run: r,
                                    botName:
                                        bots[r.botId]?.displayName ?? r.botId,
                                    divider: i > 0,
                                  ),
                              ],
                              if (a.webhookRuns.isNotEmpty) ...[
                                _Label(l10n.webhooksRuns),
                                for (final (i, r) in a.webhookRuns.indexed)
                                  WebhookRunRow(
                                    run: r,
                                    botName:
                                        bots[r.botId]?.displayName ?? r.botId,
                                    divider: i > 0,
                                  ),
                              ],
                            ],
                          ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Above a Needs you card: which bot asked, and where (a task, its Bot
/// Chat, a side chat), with a link there.
class _NeedsYouSource extends ConsumerWidget {
  const _NeedsYouSource({required this.item, required this.botName});

  final InboxItem item;
  final String botName;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final p = DsPalette.of(context);
    final source = ref.watch(inboxSourceOf(item)).value;
    final where = switch (source?.place) {
      InboxPlace.task => l10n.activityFromTask(source!.taskName ?? ''),
      InboxPlace.botChat => l10n.activityInBotChat,
      InboxPlace.sideChat => l10n.activityInSideChat,
      InboxPlace.bot || null => null,
    };
    return Row(
      children: [
        Expanded(
          child: Text(
            where == null ? botName : '$botName · $where',
            key: ValueKey('needs-you-source-${item.id}'),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(fontSize: 13, color: p.textMuted),
          ),
        ),
        if (source != null)
          TextButton(
            key: ValueKey('needs-you-open-${item.id}'),
            onPressed: () => context.push(source.route),
            child: Text(
              source.place == InboxPlace.task
                  ? l10n.activityOpenTask
                  : l10n.activityOpenChat,
            ),
          ),
      ],
    );
  }
}

class _Label extends StatelessWidget {
  const _Label(this.text, {this.tone, this.first = false});

  final String text;

  /// Coloured headings for what needs the user (warn) and what runs (ok).
  final DsTone? tone;
  final bool first;

  @override
  Widget build(BuildContext context) {
    final p = DsPalette.of(context);
    return Padding(
      padding: EdgeInsets.fromLTRB(4, first ? 8 : 18, 4, 6),
      child: Semantics(
        header: true,
        child: Text(
          text.toUpperCase(),
          style: DsTheme.sectionLabel(
            context,
          ).copyWith(color: tone == null ? p.textMuted : dsToneColor(p, tone!)),
        ),
      ),
    );
  }
}

void _open(BuildContext context, String botId, String taskId) =>
    context.push(Routes.task(botId, taskId));

class _RunningRow extends StatelessWidget {
  const _RunningRow({required this.run, required this.bot});

  final api.ActivityRunning run;
  final api.Bot? bot;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final p = DsPalette.of(context);
    final step = run.step;
    final steps = run.steps;
    final known = step != null && steps != null && steps > 0;
    final since = run.startedAt;
    final right = known
        ? l10n.tasksActivityStep(step, steps)
        : since == null
        ? l10n.tasksRunningNow
        : _startedAgo(l10n, DateTime.now().difference(since));
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: () => _open(context, run.botId, run.taskId),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
        child: Row(
          children: [
            if (bot != null)
              BotAvatar(bot: bot!, size: 34)
            else
              const SizedBox.square(dimension: 34),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                spacing: 6,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          run.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: p.text,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        right,
                        style: TextStyle(fontSize: 13, color: p.textMuted),
                      ),
                    ],
                  ),
                  DsProgressBar(
                    value: known ? (step / steps).clamp(0, 1) : null,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  static String _startedAgo(AppLocalizations l10n, Duration d) {
    final m = d.inMinutes;
    if (m < 1) return l10n.tasksActivityJustStarted;
    if (m < 60) return l10n.tasksActivityStartedMinutes(m);
    return l10n.tasksActivityStartedHours(d.inHours);
  }
}

/// A row of Up next and Recent: the time in mono, the task, and what goes
/// at the end.
class _TimeRow extends StatelessWidget {
  const _TimeRow({
    required this.time,
    required this.title,
    required this.trailing,
    required this.onTap,
    required this.divider,
    this.subtitle,
    this.trailingColor,
  });

  final String time;
  final String title;
  final String? subtitle;
  final String trailing;
  final Color? trailingColor;
  final VoidCallback onTap;
  final bool divider;

  @override
  Widget build(BuildContext context) {
    final p = DsPalette.of(context);
    return InkWell(
      onTap: onTap,
      child: Container(
        constraints: const BoxConstraints(minHeight: 44),
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
        decoration: BoxDecoration(
          border: divider ? Border(top: BorderSide(color: p.divider)) : null,
        ),
        child: Row(
          children: [
            SizedBox(
              width: 96,
              child: Text(
                time,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: DsTheme.mono(context).copyWith(color: p.textMuted),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                      color: p.text,
                    ),
                  ),
                  if (subtitle != null)
                    Text(
                      subtitle!,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 12, color: p.textMuted),
                    ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Text(
              trailing,
              style: TextStyle(
                fontSize: 13,
                fontWeight: trailingColor == null
                    ? FontWeight.w400
                    : FontWeight.w600,
                color: trailingColor ?? p.textMuted,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _UpNextRow extends StatelessWidget {
  const _UpNextRow({
    required this.next,
    required this.botName,
    required this.divider,
  });

  final api.ActivityUpNext next;
  final String botName;
  final bool divider;

  @override
  Widget build(BuildContext context) => _TimeRow(
    time: next.at == null ? '' : taskWhen(context, next.at!),
    title: next.name,
    trailing: botName,
    divider: divider,
    onTap: () => _open(context, next.botId, next.taskId),
  );
}

class _RecentRow extends StatelessWidget {
  const _RecentRow({
    required this.run,
    required this.botName,
    required this.divider,
  });

  final api.ActivityRecent run;
  final String botName;
  final bool divider;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final p = DsPalette.of(context);
    final (status, color) = switch (run.status) {
      api.ActivityRecentStatus.done => (l10n.tasksActivityDone, p.ok),
      api.ActivityRecentStatus.failed => (l10n.tasksActivityFailed, p.danger),
      api.ActivityRecentStatus.silent => (
        l10n.tasksActivityNothingNew,
        p.textMuted,
      ),
      api.ActivityRecentStatus.running => (l10n.tasksRunningNow, p.ok),
    };
    final d = run.durationSec;
    final line =
        (run.status == api.ActivityRecentStatus.failed
                ? run.error
                : run.summary)
            ?.trim()
            .split('\n')
            .first;
    final parts = [
      botName,
      if (d != null) taskDuration(context, Duration(seconds: d)),
      if (line != null && line.isNotEmpty) line,
    ];
    return _TimeRow(
      time: taskWhen(context, run.startedAt),
      title: run.name,
      subtitle: parts.reduce(l10n.tasksJoin),
      trailing: status,
      trailingColor: color,
      divider: divider,
      onTap: () => _open(context, run.botId, run.taskId),
    );
  }
}
