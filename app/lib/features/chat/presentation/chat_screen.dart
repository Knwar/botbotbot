import 'package:design_system/design_system.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router.dart';
import '../../../data/remote/companion_gateway.dart';
import '../../../data/remote/providers.dart';
import '../../../data/providers.dart';
import '../../../l10n/gen/app_localizations.dart';
import '../application/chat_providers.dart';
import '../../routines/presentation/routines_refresh.dart';
import 'chat_view.dart';

/// The chat with the bot, full screen: its name and status on top, the
/// thread and composer below.
class ChatScreen extends ConsumerWidget {
  const ChatScreen({super.key, this.draft});

  /// Text to start the composer with.
  final String? draft;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final p = DsPalette.of(context);
    final theme = Theme.of(context);
    final target = ref.watch(chatTargetProvider);
    final t = target.value;
    final online = ref.watch(capabilitiesProvider).hasValue;

    // Leaving the chat reloads the routines: Hermes may have made one there.
    return RoutinesRefresh(
      botId: t?.botId,
      onLeave: true,
      child: Scaffold(
        appBar: AppBar(
          leading: IconButton(
            icon: const Icon(Icons.arrow_back_rounded),
            tooltip: l10n.chatBackHome,
            onPressed: () =>
                context.canPop() ? context.pop() : context.go(Routes.home),
          ),
          titleSpacing: 0,
          title: t == null
              ? null
              : Row(
                  children: [
                    _Avatar(name: t.botName),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(t.botName, overflow: TextOverflow.ellipsis),
                          Row(
                            children: [
                              Container(
                                width: 6,
                                height: 6,
                                decoration: BoxDecoration(
                                  color: online ? p.ok : p.textFaint,
                                  shape: BoxShape.circle,
                                ),
                              ),
                              const SizedBox(width: 5),
                              Text(
                                online
                                    ? l10n.chatHeaderStatus
                                    : l10n.homeOffline,
                                style: theme.textTheme.labelSmall,
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
          actions: [
            if (t != null &&
                ref.watch(serverFeatureProvider(ServerFeature.runs)))
              IconButton(
                key: const ValueKey('chat-runs'),
                icon: const Icon(Icons.task_alt_rounded),
                color: p.textMuted,
                tooltip: l10n.runsTitle,
                onPressed: () => context.push(Routes.runs(t.botId)),
              ),
            if (t != null)
              IconButton(
                key: const ValueKey('chat-routines'),
                icon: const Icon(Icons.schedule_rounded),
                color: p.textMuted,
                tooltip: l10n.routinesTitle,
                onPressed: () => context.push(Routes.routines),
              ),
            const SizedBox(width: 4),
          ],
          bottom: PreferredSize(
            preferredSize: const Size.fromHeight(1),
            child: Divider(color: p.border),
          ),
        ),
        body: target.when(
          loading: () => DsStateView.loading(title: l10n.chatLoading),
          error: (e, _) {
            final offline = e is OfflineError || e is TransientError;
            return DsStateView(
              icon: offline ? Icons.cloud_off_outlined : Icons.error_outline,
              title: offline ? l10n.chatOfflineTitle : l10n.chatErrorTitle,
              message: offline
                  ? l10n.chatOfflineMessage
                  : l10n.chatErrorMessage,
              actionLabel: l10n.chatRetry,
              onAction: () {
                ref.invalidate(syncEngineProvider);
                ref.invalidate(chatTargetProvider);
              },
            );
          },
          data: (t) => t == null
              ? DsStateView(
                  icon: Icons.smart_toy_outlined,
                  title: l10n.chatNoBotTitle,
                  message: l10n.chatNoBotMessage,
                  actionLabel: l10n.chatRetry,
                  onAction: () => ref.invalidate(chatTargetProvider),
                )
              : ChatView(target: t, draft: draft),
        ),
      ),
    );
  }
}

class _Avatar extends StatelessWidget {
  const _Avatar({required this.name});
  final String name;

  @override
  Widget build(BuildContext context) {
    final p = DsPalette.of(context);
    return ExcludeSemantics(
      child: Container(
        width: 34,
        height: 34,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: p.surfaceRaised,
          shape: BoxShape.circle,
          border: Border.all(color: p.border),
        ),
        child: Text(
          name.isEmpty ? '' : name.characters.first.toUpperCase(),
          style: DsTheme.display(context, size: 20).copyWith(color: p.accent),
        ),
      ),
    );
  }
}
