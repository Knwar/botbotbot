import 'package:design_system/design_system.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router.dart';
import '../../../l10n/gen/app_localizations.dart';
import '../../chats/presentation/chats_format.dart';
import '../../shared/error_state_view.dart';
import '../application/bot_chat_providers.dart';
import 'side_chat_actions.dart';

/// A bot's archived side chats, each with Restore and Delete.
class ArchivedChatsScreen extends ConsumerWidget {
  const ArchivedChatsScreen({super.key, required this.botId});

  final String botId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final p = DsPalette.of(context);
    final archived = ref.watch(archivedChatsProvider(botId));
    return Scaffold(
      appBar: AppBar(title: Text(l10n.chatsArchivedTitle)),
      body: switch (archived) {
        AsyncValue(:final value?) when value.chats.isEmpty => DsStateView(
          icon: Icons.archive_outlined,
          title: l10n.chatsNoArchivedTitle,
          message: value.localOnly
              ? l10n.chatsArchivedLocalOnly
              : l10n.chatsNoArchivedMessage,
        ),
        AsyncValue(:final value?) => RefreshIndicator(
          onRefresh: () => ref
              .refresh(archivedChatsProvider(botId).future)
              .then((_) {}, onError: (_) {}),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 8, 24),
            children: [
              if (value.localOnly)
                Padding(
                  padding: const EdgeInsets.fromLTRB(4, 4, 8, 8),
                  child: Text(
                    l10n.chatsArchivedLocalOnly,
                    style: TextStyle(fontSize: 13, color: p.textMuted),
                  ),
                ),
              for (final s in value.chats)
                ListTile(
                  key: ValueKey('archived-${s.id}'),
                  contentPadding: const EdgeInsets.only(left: 4),
                  leading: const DsIconTile(
                    icon: Icons.archive_outlined,
                    tone: DsTone.neutral,
                    size: 40,
                  ),
                  title: Text(
                    (s.title?.trim().isNotEmpty ?? false)
                        ? s.title!.trim()
                        : l10n.chatsUntitledChat,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  subtitle: s.lastActive == null
                      ? null
                      : Text(chatTimeLabel(context, s.lastActive!)),
                  onTap: () => context.push(Routes.bot(botId, sessionId: s.id)),
                  onLongPress: () =>
                      showSideChatSheet(context, ref, botId: botId, chat: s),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      TextButton(
                        key: ValueKey('archived-restore-${s.id}'),
                        onPressed: () => runSideChatAction(
                          context,
                          ref,
                          botId: botId,
                          chat: s,
                          action: SideChatAction.restore,
                        ),
                        child: Text(l10n.chatsRestore),
                      ),
                      SideChatMenuButton(botId: botId, chat: s),
                    ],
                  ),
                ),
            ],
          ),
        ),
        AsyncValue(:final error?) => ErrorStateView(
          error: error,
          onRetry: () => ref.invalidate(archivedChatsProvider(botId)),
        ),
        _ => const Center(child: CircularProgressIndicator()),
      },
    );
  }
}
