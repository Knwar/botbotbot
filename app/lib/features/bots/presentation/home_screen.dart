import 'package:design_system/design_system.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router.dart';
import '../../../data/db/app_database.dart';
import '../../../data/remote/companion_gateway.dart';
import '../../../data/remote/providers.dart';
import '../../../data/repositories/inbox_repository.dart';
import '../../../data/providers.dart';
import '../../../l10n/gen/app_localizations.dart';
import '../../chat/application/chat_providers.dart';
import '../../inbox/application/inbox_providers.dart';
import '../../inbox/presentation/inbox_card.dart';
import '../../inbox/presentation/inbox_payload.dart';
import '../../routines/application/routines_providers.dart';
import '../../routines/presentation/routine_format.dart';

/// Connects again and reloads the thread.
void _retry(WidgetRef ref) {
  ref.invalidate(syncEngineProvider);
  ref.invalidate(chatTargetProvider);
}

/// Today: what waits on the user, what the bot will do next, its latest
/// message, and the way into the chat. Until the app is paired it shows the
/// empty state.
class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key, this.now = DateTime.now});

  final DateTime Function() now;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final paired = ref.watch(serverUrlProvider).value != null;
    final target = paired ? ref.watch(chatTargetProvider) : null;

    final Widget body;
    if (target == null) {
      body = DsStateView(
        icon: Icons.smart_toy_outlined,
        title: l10n.homeEmptyTitle,
        message: l10n.homeEmptyMessage,
        actionLabel: l10n.homePairButton,
        onAction: () => context.push(Routes.pair),
      );
    } else {
      body = target.when(
        loading: () => DsStateView.loading(title: l10n.chatLoading),
        error: (e, _) {
          final offline = e is OfflineError || e is TransientError;
          return DsStateView(
            icon: offline ? Icons.cloud_off_outlined : Icons.error_outline,
            title: offline ? l10n.chatOfflineTitle : l10n.chatErrorTitle,
            message: offline ? l10n.chatOfflineMessage : l10n.chatErrorMessage,
            actionLabel: l10n.chatRetry,
            onAction: () => _retry(ref),
          );
        },
        data: (t) => t == null
            ? DsStateView(
                icon: Icons.smart_toy_outlined,
                title: l10n.chatNoBotTitle,
                message: l10n.chatNoBotMessage,
                actionLabel: l10n.chatRetry,
                onAction: () => _retry(ref),
              )
            : _Today(target: t, now: now),
      );
    }

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            _TopBar(botName: target?.value?.botName, showStatus: paired),
            Expanded(child: body),
          ],
        ),
      ),
    );
  }
}

class _TopBar extends ConsumerWidget {
  const _TopBar({this.botName, required this.showStatus});
  final String? botName;
  final bool showStatus;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final p = DsPalette.of(context);
    final theme = Theme.of(context);
    final online = ref.watch(capabilitiesProvider).hasValue;
    final pending = ref.watch(openInboxProvider).value?.length ?? 0;
    return Padding(
      padding: const EdgeInsets.fromLTRB(DsSpacing.screen, DsSpacing.s, 8, 0),
      child: Row(
        children: [
          if (showStatus && botName != null)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
              decoration: BoxDecoration(
                color: p.surface,
                borderRadius: BorderRadius.circular(DsRadius.pill),
                border: Border.all(color: p.border),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 7,
                    height: 7,
                    decoration: BoxDecoration(
                      color: online ? p.ok : p.textFaint,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: DsSpacing.s),
                  Text(
                    online ? l10n.homeOnline(botName!) : l10n.homeOffline,
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: p.textMuted,
                    ),
                  ),
                ],
              ),
            ),
          if (!showStatus || botName == null)
            Text(
              l10n.appTitle,
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
          const Spacer(),
          IconButton(
            key: const ValueKey('home-inbox'),
            icon: Badge(
              isLabelVisible: pending > 0,
              backgroundColor: p.warn,
              smallSize: 7,
              child: const Icon(Icons.inbox_outlined),
            ),
            color: p.textMuted,
            tooltip: l10n.inboxTitle,
            onPressed: () => context.push(Routes.inbox),
          ),
          IconButton(
            icon: const Icon(Icons.settings_outlined),
            color: p.textMuted,
            tooltip: l10n.homeSettings,
            onPressed: () => context.push(Routes.settings),
          ),
        ],
      ),
    );
  }
}

class _Today extends ConsumerWidget {
  const _Today({required this.target, required this.now});

  final ChatTarget target;
  final DateTime Function() now;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final p = DsPalette.of(context);
    final theme = Theme.of(context);
    final hour = now().hour;
    final greeting = hour < 12
        ? l10n.homeGreetingMorning
        : hour < 18
        ? l10n.homeGreetingAfternoon
        : l10n.homeGreetingEvening;
    final waiting = [
      for (final i in ref.watch(openInboxProvider).value ?? const <InboxItem>[])
        if (i.status == InboxStatus.pending) i,
    ];
    final messages =
        ref.watch(messagesProvider(target.sessionId)).value ?? const [];
    Message? latest;
    for (final m in messages.reversed) {
      if (m.role == 'assistant' && m.content.trim().isNotEmpty) {
        latest = m;
        break;
      }
    }

    Widget section(String title, {Widget? trailing}) => Padding(
      padding: const EdgeInsets.only(top: DsSpacing.l, bottom: DsSpacing.s),
      child: Row(
        children: [
          Expanded(
            child: Semantics(
              header: true,
              child: Text(
                title,
                style: theme.textTheme.labelMedium?.copyWith(
                  color: p.textFaint,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 0.3,
                ),
              ),
            ),
          ),
          ?trailing,
        ],
      ),
    );

    return Column(
      children: [
        Expanded(
          child: RefreshIndicator(
            onRefresh: () async {
              ref.invalidate(capabilitiesProvider);
              await ref.read(routinesProvider(target.botId).notifier).refresh();
            },
            child: ListView(
              padding: const EdgeInsets.fromLTRB(
                DsSpacing.screen,
                DsSpacing.l,
                DsSpacing.screen,
                DsSpacing.l,
              ),
              children: [
                Semantics(
                  header: true,
                  child: Text(
                    greeting,
                    style: DsTheme.display(context, size: 44),
                  ),
                ),
                if (waiting.isNotEmpty) ...[
                  const SizedBox(height: DsSpacing.l),
                  _WaitingCard(items: waiting),
                ],
                section(
                  l10n.homeComingUp,
                  trailing: TextButton(
                    key: const ValueKey('home-routines'),
                    onPressed: () => context.push(Routes.routines),
                    child: Text(l10n.homeAllRoutines),
                  ),
                ),
                _ComingUp(target: target),
                section(l10n.homeLatest),
                _Latest(message: latest),
              ],
            ),
          ),
        ),
        SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              DsSpacing.screen,
              DsSpacing.xs,
              DsSpacing.screen,
              DsSpacing.m,
            ),
            child: Material(
              color: p.surface,
              shape: StadiumBorder(side: BorderSide(color: p.border)),
              child: InkWell(
                key: const ValueKey('home-ask'),
                customBorder: const StadiumBorder(),
                onTap: () => context.push(Routes.chat),
                child: SizedBox(
                  height: 56,
                  child: Row(
                    children: [
                      const SizedBox(width: 22),
                      Expanded(
                        child: Text(
                          l10n.homeAsk(target.botName),
                          style: theme.textTheme.bodyLarge?.copyWith(
                            color: p.textFaint,
                          ),
                        ),
                      ),
                      Container(
                        width: 44,
                        height: 44,
                        margin: const EdgeInsets.only(right: 6),
                        decoration: BoxDecoration(
                          color: p.accent,
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          Icons.arrow_upward_rounded,
                          color: p.onAccent,
                          size: 22,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Requests waiting on the user; tapping opens the first as a sheet.
class _WaitingCard extends StatelessWidget {
  const _WaitingCard({required this.items});
  final List<InboxItem> items;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final p = DsPalette.of(context);
    final theme = Theme.of(context);
    final first = items.first;
    final payload = InboxPayload.parse(first.payload);
    final detail = payload.inputs.firstOrNull?.value ?? payload.question;
    return Material(
      color: p.warnSurface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(DsRadius.card),
        side: BorderSide(color: p.warnBorder),
      ),
      child: InkWell(
        key: const ValueKey('home-waiting'),
        borderRadius: BorderRadius.circular(DsRadius.card),
        onTap: () => showRequestSheet(context, first.id),
        child: Padding(
          padding: const EdgeInsets.all(DsSpacing.m),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(Icons.pending_actions_rounded, size: 16, color: p.warn),
                  const SizedBox(width: 6),
                  Text(
                    l10n.homeWaitingLabel,
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: p.warn,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const Spacer(),
                  if (items.length > 1)
                    Text(
                      l10n.homeWaitingMore(items.length - 1),
                      style: theme.textTheme.labelSmall,
                    ),
                  Icon(Icons.chevron_right_rounded, color: p.textFaint),
                ],
              ),
              const SizedBox(height: DsSpacing.s),
              Text(
                first.kind == 'approval'
                    ? l10n.chatRequestApproval
                    : l10n.chatRequestClarify,
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w500,
                ),
              ),
              if (detail != null) ...[
                const SizedBox(height: DsSpacing.xs),
                Text(
                  detail,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: first.kind == 'approval'
                      ? DsTheme.mono(context).copyWith(color: p.textMuted)
                      : theme.textTheme.bodyMedium?.copyWith(
                          color: p.textMuted,
                        ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// An approval or question as a bottom sheet; it closes once answered.
Future<void> showRequestSheet(BuildContext context, String itemId) =>
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (context) => _RequestSheet(itemId: itemId),
    );

class _RequestSheet extends ConsumerWidget {
  const _RequestSheet({required this.itemId});
  final String itemId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final item = ref.watch(inboxItemProvider(itemId)).value;
    ref.listen(inboxItemProvider(itemId), (before, next) {
      final was = before?.value?.status;
      final now = next.value?.status;
      if (was == InboxStatus.pending && now != InboxStatus.pending) {
        Future<void>.delayed(const Duration(milliseconds: 700), () {
          if (context.mounted) Navigator.of(context).maybePop();
        });
      }
    });
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        DsSpacing.m,
        0,
        DsSpacing.m,
        DsSpacing.l + MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: item == null
          ? const SizedBox(height: 120)
          : InboxCard(key: ValueKey(item.id), item: item),
    );
  }
}

class _ComingUp extends ConsumerWidget {
  const _ComingUp({required this.target});
  final ChatTarget target;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final p = DsPalette.of(context);
    final theme = Theme.of(context);
    final routines = ref.watch(routinesProvider(target.botId)).value;
    final next = [
      for (final r in routines ?? const <RoutineDto>[])
        if (!r.isPaused && !r.isFinished && r.nextRunAt != null) r,
    ].take(3).toList();
    if (routines == null) return const SizedBox(height: 56);
    if (next.isEmpty) {
      return Text(
        l10n.homeNoRoutines(target.botName),
        style: theme.textTheme.bodyMedium?.copyWith(color: p.textMuted),
      );
    }
    return Column(
      children: [
        for (final r in next)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 7),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  width: 150,
                  child: Text(
                    routineWhen(context, r.nextRunAt!),
                    maxLines: 1,
                    softWrap: false,
                    overflow: TextOverflow.fade,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: p.accent,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
                Expanded(
                  child: Text(
                    r.name,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodyMedium?.copyWith(color: p.text),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

class _Latest extends StatelessWidget {
  const _Latest({this.message});
  final Message? message;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final p = DsPalette.of(context);
    final theme = Theme.of(context);
    final m = message;
    return Material(
      color: p.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(DsRadius.card),
        side: BorderSide(color: p.border),
      ),
      child: InkWell(
        key: const ValueKey('home-latest'),
        borderRadius: BorderRadius.circular(DsRadius.card),
        onTap: () => context.push(Routes.chat),
        child: Semantics(
          button: true,
          label: l10n.homeOpenChat,
          child: Padding(
            padding: const EdgeInsets.all(DsSpacing.m),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Text(
                    m == null ? l10n.homeNoMessages : _plain(m.content),
                    maxLines: 4,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: m == null ? p.textMuted : p.text,
                      height: 1.5,
                    ),
                  ),
                ),
                const SizedBox(width: DsSpacing.s),
                Icon(Icons.chevron_right_rounded, color: p.textFaint),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// Markdown made plain enough for a preview.
  static String _plain(String md) => md
      .replaceAll(RegExp(r'```[\s\S]*?```'), ' ')
      .replaceAll(RegExp(r'[*_`#>]+'), '')
      .replaceAllMapped(
        RegExp(r'\[([^\]]*)\]\([^)]*\)'),
        (m) => m.group(1) ?? '',
      )
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();
}
