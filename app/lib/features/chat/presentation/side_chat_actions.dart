import 'package:design_system/design_system.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../data/providers.dart';
import '../../../data/remote/companion_gateway.dart';
import '../../../l10n/gen/app_localizations.dart';
import '../../bots/application/bots_providers.dart';
import '../../chats/presentation/chats_format.dart';
import '../application/bot_chat_providers.dart';

/// What can be done to a side chat (never to a bot's Bot Chat).
enum SideChatAction { rename, pin, unpin, archive, restore, delete }

/// The actions offered for [chat]: an archived chat can be restored or
/// deleted; a listed one renamed, pinned or unpinned, archived or deleted.
List<SideChatAction> sideChatActions(SessionDto chat) => chat.archived
    ? const [SideChatAction.restore, SideChatAction.delete]
    : [
        SideChatAction.rename,
        chat.pinned ? SideChatAction.unpin : SideChatAction.pin,
        SideChatAction.archive,
        SideChatAction.delete,
      ];

String _label(AppLocalizations l10n, SideChatAction a) => switch (a) {
  SideChatAction.rename => l10n.chatsRename,
  SideChatAction.pin => l10n.chatsPin,
  SideChatAction.unpin => l10n.chatsUnpin,
  SideChatAction.archive => l10n.chatsArchive,
  SideChatAction.restore => l10n.chatsRestore,
  SideChatAction.delete => l10n.chatsDelete,
};

IconData _icon(SideChatAction a) => switch (a) {
  SideChatAction.rename => Icons.edit_outlined,
  SideChatAction.pin => Icons.push_pin_outlined,
  SideChatAction.unpin => Icons.push_pin_rounded,
  SideChatAction.archive => Icons.archive_outlined,
  SideChatAction.restore => Icons.unarchive_outlined,
  SideChatAction.delete => Icons.delete_outline_rounded,
};

/// The overflow menu of a side chat. With [onBackground] it starts with
/// "Background" (the chat's own background), as in the chat's header.
class SideChatMenuButton extends ConsumerWidget {
  const SideChatMenuButton({
    super.key,
    required this.botId,
    required this.chat,
    this.onGone,
    this.onBackground,
    this.backgroundLabel,
  });

  final String botId;
  final SessionDto chat;

  /// The chat was archived or deleted.
  final VoidCallback? onGone;

  /// Opens the chat's background sheet; null leaves the entry out.
  final VoidCallback? onBackground;

  /// The label of the background entry.
  final String? backgroundLabel;

  static const _background = 'background';

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final p = DsPalette.of(context);
    return PopupMenuButton<String>(
      tooltip: l10n.chatsChatActions,
      icon: const Icon(Icons.more_vert_rounded),
      onSelected: (choice) {
        if (choice == _background) {
          onBackground?.call();
          return;
        }
        runSideChatAction(
          context,
          ref,
          botId: botId,
          chat: chat,
          action: SideChatAction.values.byName(choice),
          onGone: onGone,
        );
      },
      itemBuilder: (context) => [
        if (onBackground != null)
          PopupMenuItem(
            key: const ValueKey('bot-chat-background'),
            value: _background,
            child: Text(backgroundLabel ?? l10n.appearanceBackground),
          ),
        for (final a in sideChatActions(chat))
          PopupMenuItem(
            key: ValueKey('side-chat-${a.name}'),
            value: a.name,
            child: Text(
              _label(l10n, a),
              style: a == SideChatAction.delete
                  ? TextStyle(color: p.danger)
                  : null,
            ),
          ),
      ],
    );
  }
}

/// The same actions as a bottom sheet (long-press on a side chat).
Future<void> showSideChatSheet(
  BuildContext context,
  WidgetRef ref, {
  required String botId,
  required SessionDto chat,
  VoidCallback? onGone,
}) async {
  final l10n = AppLocalizations.of(context);
  final p = DsPalette.of(context);
  final action = await showModalBottomSheet<SideChatAction>(
    context: context,
    useSafeArea: true,
    builder: (sheet) => Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (final a in sideChatActions(chat))
          ListTile(
            key: ValueKey('side-chat-sheet-${a.name}'),
            leading: Icon(
              _icon(a),
              color: a == SideChatAction.delete ? p.danger : null,
            ),
            title: Text(
              _label(l10n, a),
              style: a == SideChatAction.delete
                  ? TextStyle(color: p.danger)
                  : null,
            ),
            onTap: () => Navigator.of(sheet).pop(a),
          ),
      ],
    ),
  );
  if (action == null || !context.mounted) return;
  await runSideChatAction(
    context,
    ref,
    botId: botId,
    chat: chat,
    action: action,
    onGone: onGone,
  );
}

/// Does [action] to [chat] on Hermes and here, says how it went, and
/// reloads the lists. Returns whether it was done.
Future<bool> runSideChatAction(
  BuildContext context,
  WidgetRef ref, {
  required String botId,
  required SessionDto chat,
  required SideChatAction action,
  VoidCallback? onGone,
}) async {
  final l10n = AppLocalizations.of(context);
  final messenger = ScaffoldMessenger.of(context);
  final engine = ref.read(syncEngineProvider);
  final botName = ref.read(botProvider(botId)).value?.displayName ?? botId;
  final title = (chat.title?.trim().isNotEmpty ?? false)
      ? chat.title!.trim()
      : l10n.chatsUntitledChat;

  // Not `ref`: the screen may be gone (a chat closed after archiving it)
  // by the time Undo reloads.
  final container = ProviderScope.containerOf(context, listen: false);
  void reload() {
    container
      ..invalidate(sideChatsProvider(botId))
      ..invalidate(archivedChatsProvider(botId));
  }

  Future<bool> run(Future<void> Function() call, {String? done}) async {
    try {
      await call();
    } on RemoteError catch (e) {
      if (!context.mounted) return false;
      final busy =
          action == SideChatAction.delete &&
          e is RejectedError &&
          e.status == 409;
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            busy
                ? l10n.chatsDeleteBusy(botName)
                : failureText(context, e, l10n.chatsChangeFailed),
          ),
        ),
      );
      return false;
    }
    reload();
    if (done != null) {
      messenger.showSnackBar(
        SnackBar(
          content: Text(done),
          action: action == SideChatAction.archive
              ? SnackBarAction(
                  label: l10n.chatsUndo,
                  onPressed: () async {
                    try {
                      await engine.updateSideChat(
                        botId,
                        chat.id,
                        archived: false,
                      );
                      reload();
                    } on RemoteError {
                      // Still in Archived, where it can be restored.
                    }
                  },
                )
              : null,
        ),
      );
    }
    return true;
  }

  switch (action) {
    case SideChatAction.rename:
      final name = await showDialog<String>(
        context: context,
        builder: (context) => TextEditDialog(
          title: l10n.chatsRenameTitle,
          initial: chat.title ?? '',
          hint: l10n.chatsRenameHint,
          fieldKey: const ValueKey('side-chat-rename-field'),
          saveKey: const ValueKey('side-chat-rename-save'),
          maxLines: 1,
          maxLength: 200,
        ),
      );
      if (name == null || name.isEmpty || name == chat.title) return false;
      return run(() => engine.updateSideChat(botId, chat.id, title: name));
    case SideChatAction.pin || SideChatAction.unpin:
      return run(
        () => engine.updateSideChat(
          botId,
          chat.id,
          pinned: action == SideChatAction.pin,
        ),
      );
    case SideChatAction.archive:
      final ok = await run(
        () => engine.updateSideChat(botId, chat.id, archived: true),
        done: l10n.chatsArchivedNote,
      );
      if (ok) onGone?.call();
      return ok;
    case SideChatAction.restore:
      return run(
        () => engine.updateSideChat(botId, chat.id, archived: false),
        done: l10n.chatsRestoredNote,
      );
    case SideChatAction.delete:
      final sure = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(l10n.chatsDeleteTitle),
          content: Text(l10n.chatsDeleteMessage(title, botName)),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: Text(l10n.chatsCancel),
            ),
            TextButton(
              key: const ValueKey('side-chat-delete-confirm'),
              style: TextButton.styleFrom(
                foregroundColor: DsPalette.of(context).danger,
              ),
              onPressed: () => Navigator.pop(context, true),
              child: Text(l10n.chatsDelete),
            ),
          ],
        ),
      );
      if (sure != true || !context.mounted) return false;
      final ok = await run(() => engine.deleteSideChat(botId, chat.id));
      if (ok) onGone?.call();
      return ok;
  }
}

/// A dialog that edits one text; pops the trimmed text on Save.
class TextEditDialog extends StatefulWidget {
  const TextEditDialog({
    super.key,
    required this.title,
    required this.initial,
    this.hint,
    this.fieldKey,
    this.saveKey,
    this.maxLines = 6,
    this.maxLength,
  });

  final String title;
  final String initial;
  final String? hint;
  final Key? fieldKey;
  final Key? saveKey;
  final int maxLines;
  final int? maxLength;

  @override
  State<TextEditDialog> createState() => _TextEditDialogState();
}

class _TextEditDialogState extends State<TextEditDialog> {
  late final _text = TextEditingController(text: widget.initial);

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  void _save() => Navigator.pop(context, _text.text.trim());

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return AlertDialog(
      title: Text(widget.title),
      content: TextField(
        key: widget.fieldKey,
        controller: _text,
        autofocus: true,
        minLines: 1,
        maxLines: widget.maxLines,
        maxLength: widget.maxLength,
        textCapitalization: TextCapitalization.sentences,
        decoration: InputDecoration(hintText: widget.hint),
        onSubmitted: widget.maxLines == 1 ? (_) => _save() : null,
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(l10n.chatsCancel),
        ),
        TextButton(
          key: widget.saveKey,
          onPressed: _save,
          child: Text(l10n.chatsSave),
        ),
      ],
    );
  }
}
