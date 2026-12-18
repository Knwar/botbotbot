import 'package:companion_api/companion_api.dart' as api;
import 'package:design_system/design_system.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../data/remote/companion_gateway.dart' show RemoteError;
import '../../../data/remote/management.dart';
import '../../../l10n/gen/app_localizations.dart';
import '../../chats/presentation/chats_format.dart';
import '../../shared/error_state_view.dart';
import '../application/bot_profile_providers.dart';

/// What a bot remembers, its own notes and what it knows about the user,
/// each entry editable and forgettable.
class BotMemoriesScreen extends ConsumerWidget {
  const BotMemoriesScreen({super.key, required this.bot});

  final api.Bot bot;

  Future<void> _run(
    BuildContext context,
    WidgetRef ref,
    Future<void> Function() call,
  ) async {
    final l10n = AppLocalizations.of(context);
    try {
      await manage(call);
      ref.invalidate(botMemoriesProvider(bot.id));
    } on RemoteError catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(failureText(context, e, l10n.chatsChangeFailed)),
        ),
      );
    }
  }

  Future<void> _edit(BuildContext context, WidgetRef ref, api.Memory m) async {
    final content = await showDialog<String>(
      context: context,
      builder: (context) => _EditMemoryDialog(memory: m),
    );
    if (content == null || !context.mounted) return;
    await _run(
      context,
      ref,
      () => ref
          .read(apiClientProvider)
          .updateBotMemory(
            id: bot.id,
            body: api.MemoryEdit(id: m.id, content: content),
          ),
    );
  }

  Future<void> _forget(
    BuildContext context,
    WidgetRef ref,
    api.Memory m,
  ) async {
    final l10n = AppLocalizations.of(context);
    final sure = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.chatsForgetTitle),
        content: Text(m.title),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(l10n.chatsCancel),
          ),
          TextButton(
            key: const ValueKey('memory-forget-confirm'),
            onPressed: () => Navigator.pop(context, true),
            child: Text(l10n.chatsForget),
          ),
        ],
      ),
    );
    if (sure != true || !context.mounted) return;
    await _run(
      context,
      ref,
      () => ref
          .read(apiClientProvider)
          .deleteBotMemory(id: bot.id, memoryId: m.id),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final p = DsPalette.of(context);
    final memories = ref.watch(botMemoriesProvider(bot.id));

    Widget entry(api.Memory m) => InkWell(
      onTap: () => _edit(context, ref, m),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          border: Border(bottom: BorderSide(color: p.divider)),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    m.title,
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w500,
                      color: p.text,
                    ),
                  ),
                  if (m.body.trim() != m.title.trim()) ...[
                    const SizedBox(height: 2),
                    Text(
                      m.body,
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 13, color: p.textMuted),
                    ),
                  ],
                ],
              ),
            ),
            PopupMenuButton<bool>(
              tooltip: l10n.chatsMore,
              onSelected: (edit) =>
                  edit ? _edit(context, ref, m) : _forget(context, ref, m),
              itemBuilder: (context) => [
                PopupMenuItem(value: true, child: Text(l10n.chatsEdit)),
                PopupMenuItem(value: false, child: Text(l10n.chatsForget)),
              ],
            ),
          ],
        ),
      ),
    );

    return Scaffold(
      appBar: AppBar(title: Text(l10n.chatsMemoriesTitle(bot.displayName))),
      body: switch (memories) {
        AsyncValue(:final value?) when value.isEmpty => DsStateView(
          icon: Icons.psychology_outlined,
          title: l10n.chatsNoMemoriesTitle,
          message: l10n.chatsNoMemoriesMessage(bot.displayName),
        ),
        AsyncValue(:final value?) => RefreshIndicator(
          onRefresh: () => ref
              .refresh(botMemoriesProvider(bot.id).future)
              .then((_) {}, onError: (_) {}),
          child: ListView(
            padding: const EdgeInsets.symmetric(horizontal: DsSpacing.screen),
            children: [
              for (final about in api.MemoryAbout.values)
                if (value.any((m) => m.about == about)) ...[
                  DsSectionLabel(
                    about == api.MemoryAbout.bot
                        ? l10n.chatsMemoriesAboutBot
                        : l10n.chatsMemoriesAboutYou,
                  ),
                  for (final m in value)
                    if (m.about == about) entry(m),
                ],
            ],
          ),
        ),
        AsyncValue(:final error?) => ErrorStateView(
          error: error,
          onRetry: () => ref.invalidate(botMemoriesProvider(bot.id)),
        ),
        _ => DsStateView.loading(title: l10n.chatsLoadingShort),
      },
    );
  }
}

class _EditMemoryDialog extends StatefulWidget {
  const _EditMemoryDialog({required this.memory});
  final api.Memory memory;

  @override
  State<_EditMemoryDialog> createState() => _EditMemoryDialogState();
}

class _EditMemoryDialogState extends State<_EditMemoryDialog> {
  late final _text = TextEditingController(text: widget.memory.body);

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return AlertDialog(
      title: Text(l10n.chatsEditMemoryTitle),
      content: TextField(
        key: const ValueKey('memory-text'),
        controller: _text,
        minLines: 3,
        maxLines: 10,
        autofocus: true,
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(l10n.chatsCancel),
        ),
        TextButton(
          key: const ValueKey('memory-save'),
          onPressed: () => Navigator.pop(context, _text.text.trim()),
          child: Text(l10n.chatsSave),
        ),
      ],
    );
  }
}
