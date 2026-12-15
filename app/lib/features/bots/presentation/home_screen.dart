import 'package:design_system/design_system.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router.dart';
import '../../../data/remote/companion_gateway.dart';
import '../../../data/remote/providers.dart';
import '../../../data/providers.dart';
import '../../../l10n/gen/app_localizations.dart';
import '../../chat/application/chat_providers.dart';
import '../../chat/presentation/chat_view.dart';

/// Connects again and reloads the thread.
void _retry(WidgetRef ref) {
  ref.invalidate(syncEngineProvider);
  ref.invalidate(chatTargetProvider);
}

/// The bot screen: the main thread of the first bot. Until the app is paired
/// it shows the empty state; the bot list and runs arrive with their cards.
class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final paired = ref.watch(serverUrlProvider).value != null;
    final target = paired ? ref.watch(chatTargetProvider) : null;
    return Scaffold(
      appBar: AppBar(
        title: Text(target?.value?.botName ?? l10n.appTitle),
        actions: [
          // The tasks list of this bot, where "Run as task" lands.
          if (target?.value case final t?)
            if (ref.watch(serverFeatureProvider(ServerFeature.runs)))
              IconButton(
                key: const ValueKey('home-runs'),
                icon: const Icon(Icons.task_alt_outlined),
                tooltip: l10n.runsTitle,
                onPressed: () => context.push(Routes.runs(t.botId)),
              ),
          IconButton(
            key: const ValueKey('home-inbox'),
            icon: const Icon(Icons.inbox_outlined),
            tooltip: l10n.inboxTitle,
            onPressed: () => context.push(Routes.inbox),
          ),
          IconButton(
            icon: const Icon(Icons.settings_outlined),
            tooltip: l10n.settingsTitle,
            onPressed: () => context.push(Routes.settings),
          ),
        ],
      ),
      body: target == null
          ? DsStateView(
              icon: Icons.smart_toy_outlined,
              title: l10n.homeEmptyTitle,
              message: l10n.homeEmptyMessage,
              actionLabel: l10n.homePairButton,
              onAction: () => context.push(Routes.pair),
            )
          : target.when(
              loading: () => DsStateView.loading(title: l10n.chatLoading),
              error: (e, _) {
                final offline = e is OfflineError || e is TransientError;
                return DsStateView(
                  icon: offline
                      ? Icons.cloud_off_outlined
                      : Icons.error_outline,
                  title: offline ? l10n.chatOfflineTitle : l10n.chatErrorTitle,
                  message: offline
                      ? l10n.chatOfflineMessage
                      : l10n.chatErrorMessage,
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
                  : ChatView(target: t),
            ),
    );
  }
}
