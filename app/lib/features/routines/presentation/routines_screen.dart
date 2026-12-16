import 'package:design_system/design_system.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router.dart';
import '../../../data/remote/companion_gateway.dart';
import '../../../l10n/gen/app_localizations.dart';
import '../../chat/application/chat_providers.dart';
import '../application/routines_providers.dart';
import 'routine_format.dart';
import 'routines_refresh.dart';

/// What the bot does on its own (Hermes's scheduled jobs): each with its
/// schedule, next run and a switch to pause or resume it. New routines are
/// asked for in chat.
class RoutinesScreen extends ConsumerWidget {
  const RoutinesScreen({super.key, required this.botId, required this.botName});

  final String botId;
  final String botName;

  Future<void> _toggle(
    BuildContext context,
    WidgetRef ref,
    RoutineDto r,
    bool on,
  ) async {
    final messenger = ScaffoldMessenger.of(context);
    final failed = AppLocalizations.of(context).routinesChangeFailed;
    try {
      await ref
          .read(routinesProvider(botId).notifier)
          .setPaused(r.id, paused: !on);
    } on RemoteError {
      messenger.showSnackBar(SnackBar(content: Text(failed)));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final p = DsPalette.of(context);
    final theme = Theme.of(context);
    final routines = ref.watch(routinesProvider(botId));

    final header = Padding(
      padding: const EdgeInsets.fromLTRB(
        DsSpacing.screen,
        DsSpacing.s,
        DsSpacing.screen,
        DsSpacing.l,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Semantics(
            header: true,
            child: Text(l10n.routinesTitle, style: DsTheme.display(context)),
          ),
          const SizedBox(height: DsSpacing.s),
          Text(
            l10n.routinesSubtitle(botName),
            style: theme.textTheme.bodyMedium?.copyWith(color: p.textMuted),
          ),
        ],
      ),
    );

    final footer = Padding(
      padding: const EdgeInsets.fromLTRB(
        DsSpacing.screen,
        DsSpacing.l,
        DsSpacing.screen,
        DsSpacing.l,
      ),
      child: Column(
        children: [
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              key: const ValueKey('routines-new'),
              icon: const Icon(Icons.add_rounded),
              label: Text(l10n.routinesNew),
              onPressed: () =>
                  context.go(Routes.chatDraft(l10n.routinesNewPrompt)),
            ),
          ),
          const SizedBox(height: DsSpacing.s),
          Text(
            l10n.routinesHint,
            textAlign: TextAlign.center,
            style: theme.textTheme.labelSmall,
          ),
        ],
      ),
    );

    return Scaffold(
      appBar: AppBar(),
      body: RefreshIndicator(
        onRefresh: () => ref.read(routinesProvider(botId).notifier).refresh(),
        child: routines.when(
          skipLoadingOnRefresh: true,
          loading: () => DsStateView.loading(title: l10n.stateLoading),
          error: (e, _) => DsStateView(
            icon: e is OfflineError || e is TransientError
                ? Icons.cloud_off_outlined
                : Icons.error_outline,
            title: e is OfflineError || e is TransientError
                ? l10n.stateOfflineTitle
                : l10n.stateErrorTitle,
            actionLabel: l10n.stateRetry,
            onAction: () => ref.invalidate(routinesProvider(botId)),
          ),
          data: (list) => ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            children: [
              header,
              if (list.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: DsSpacing.screen,
                  ),
                  child: _Empty(
                    title: l10n.routinesEmptyTitle,
                    message: l10n.routinesEmptyMessage,
                  ),
                )
              else
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: DsSpacing.screen,
                  ),
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: p.surface,
                      borderRadius: BorderRadius.circular(DsRadius.card),
                      border: Border.all(color: p.border),
                    ),
                    child: Column(
                      children: [
                        for (var i = 0; i < list.length; i++) ...[
                          if (i > 0)
                            Divider(indent: DsSpacing.m, color: p.border),
                          _RoutineRow(
                            routine: list[i],
                            onChanged: list[i].canToggle
                                ? (on) => _toggle(context, ref, list[i], on)
                                : null,
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              footer,
            ],
          ),
        ),
      ),
    );
  }
}

class _RoutineRow extends StatelessWidget {
  const _RoutineRow({required this.routine, this.onChanged});

  final RoutineDto routine;
  final ValueChanged<bool>? onChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final p = DsPalette.of(context);
    final theme = Theme.of(context);
    final r = routine;
    final active = !r.isPaused && !r.isFinished;
    final status = r.isFinished
        ? l10n.routineDone
        : r.isPaused
        ? l10n.routinesPaused
        : r.nextRunAt != null
        ? l10n.routinesNext(routineWhen(context, r.nextRunAt!))
        : null;

    return Padding(
      key: ValueKey('routine-${r.id}'),
      padding: const EdgeInsets.fromLTRB(DsSpacing.m, 14, 10, 14),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  routineScheduleLabel(context, r),
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: active ? p.accent : p.textFaint,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  r.name,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodyLarge?.copyWith(
                    color: active ? p.text : p.textMuted,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                if (status != null || r.lastRunFailed) ...[
                  const SizedBox(height: 3),
                  Text(
                    [
                      ?status,
                      if (r.lastRunFailed) l10n.routineLastFailed,
                    ].join(' · '),
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: r.lastRunFailed ? p.danger : null,
                    ),
                  ),
                ],
              ],
            ),
          ),
          if (onChanged != null)
            Semantics(
              label: r.isPaused
                  ? l10n.routinesResume(r.name)
                  : l10n.routinesPause(r.name),
              child: Switch(value: !r.isPaused, onChanged: onChanged),
            ),
        ],
      ),
    );
  }
}

class _Empty extends StatelessWidget {
  const _Empty({required this.title, required this.message});
  final String title;
  final String message;

  @override
  Widget build(BuildContext context) {
    final p = DsPalette.of(context);
    final theme = Theme.of(context);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(DsSpacing.l),
      decoration: BoxDecoration(
        color: p.surface,
        borderRadius: BorderRadius.circular(DsRadius.card),
        border: Border.all(color: p.border),
      ),
      child: Column(
        children: [
          Icon(Icons.schedule_rounded, color: p.textFaint, size: 28),
          const SizedBox(height: DsSpacing.s),
          Text(title, style: theme.textTheme.titleMedium),
          const SizedBox(height: DsSpacing.xs),
          Text(
            message,
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyMedium?.copyWith(color: p.textMuted),
          ),
        ],
      ),
    );
  }
}

/// The routines of the main bot, once it is known.
class RoutinesRoute extends ConsumerWidget {
  const RoutinesRoute({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final t = ref.watch(chatTargetProvider);
    return t.when(
      loading: () => Scaffold(
        appBar: AppBar(),
        body: DsStateView.loading(title: l10n.stateLoading),
      ),
      error: (_, _) => Scaffold(
        appBar: AppBar(),
        body: DsStateView(
          icon: Icons.cloud_off_outlined,
          title: l10n.stateOfflineTitle,
          message: l10n.stateOfflineMessage,
          actionLabel: l10n.stateRetry,
          onAction: () => ref.invalidate(chatTargetProvider),
        ),
      ),
      data: (t) => t == null
          ? Scaffold(
              appBar: AppBar(),
              body: DsStateView(
                icon: Icons.smart_toy_outlined,
                title: l10n.chatNoBotTitle,
                message: l10n.chatNoBotMessage,
              ),
            )
          : RoutinesRefresh(
              botId: t.botId,
              onOpen: true,
              child: RoutinesScreen(botId: t.botId, botName: t.botName),
            ),
    );
  }
}
