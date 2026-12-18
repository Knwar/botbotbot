import 'dart:convert';

import 'package:companion_api/companion_api.dart' as api;
import 'package:design_system/design_system.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router.dart';
import '../../../data/remote/management.dart';
import '../../../l10n/gen/app_localizations.dart';
import '../../bots/application/bots_providers.dart';
import '../../chat/presentation/chat_markdown.dart';
import '../../settings/presentation/control_widgets.dart';
import '../../shared/error_state_view.dart';
import '../../tasks/presentation/task_format.dart';
import '../application/library_providers.dart';
import 'library_screen.dart' show libraryIcon, librarySize;

/// Text longer than this shows cut, with a note (open the file for all of it).
const _maxPreviewChars = 200000;

/// One file of the Library: a preview (a zoomable picture, text or
/// markdown; other files open in another app), where it came from, and
/// share, open the chat, delete. Pops true when the file was deleted.
class LibraryItemScreen extends ConsumerStatefulWidget {
  const LibraryItemScreen({super.key, required this.item});

  final api.LibraryItem item;

  @override
  ConsumerState<LibraryItemScreen> createState() => _LibraryItemScreenState();
}

class _LibraryItemScreenState extends ConsumerState<LibraryItemScreen> {
  var _busy = false;

  api.LibraryItem get _item => widget.item;
  (String, String) get _key => (_item.botId, _item.path);

  Future<void> _share() async {
    setState(() => _busy = true);
    try {
      final bytes = await ref.read(libraryFileProvider(_key).future);
      await ref.read(shareFileProvider)(bytes, _item.name, _item.mimeType);
    } on Object catch (e) {
      if (mounted) showControlError(context, e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _delete() async {
    final l10n = AppLocalizations.of(context);
    final ok = await confirmControlAction(
      context,
      title: l10n.libraryDeleteTitle(_item.name),
      message: l10n.libraryDeleteMessage,
      confirmLabel: l10n.libraryDelete,
    );
    if (!ok || !mounted) return;
    setState(() => _busy = true);
    try {
      await manage(
        () => ref
            .read(apiClientProvider)
            .deleteLibraryFile(id: _item.botId, path: _item.path),
      );
      if (!mounted) return;
      showControlDone(context, l10n.libraryDeleted);
      Navigator.of(context).pop(true);
    } on Object catch (e) {
      if (mounted) {
        showControlError(context, e);
        setState(() => _busy = false);
      }
    }
  }

  Future<void> _copyPath() async {
    await Clipboard.setData(ClipboardData(text: _item.path));
    if (mounted) {
      showControlDone(context, AppLocalizations.of(context).chatsPathCopied);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final p = DsPalette.of(context);
    final bot = ref.watch(botProvider(_item.botId)).value;
    final preview = libraryPreviewOf(_item);
    final sid = _item.sessionId;
    return Scaffold(
      appBar: AppBar(
        title: Text(_item.name, maxLines: 1, overflow: TextOverflow.ellipsis),
        actions: [
          if (!_item.tooLarge)
            IconButton(
              key: const ValueKey('library-share'),
              tooltip: l10n.libraryShare,
              icon: const Icon(Icons.ios_share_rounded),
              onPressed: _busy ? null : _share,
            ),
          IconButton(
            key: const ValueKey('library-delete'),
            tooltip: l10n.libraryDelete,
            icon: const Icon(Icons.delete_outline_rounded),
            onPressed: _busy ? null : _delete,
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.only(bottom: DsSpacing.l),
        children: [
          _Preview(
            item: _item,
            preview: preview,
            onShare: _busy ? null : _share,
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                DsSectionLabel(l10n.libraryAbout),
                DsNavRow(
                  label: l10n.libraryBot,
                  value: bot?.displayName ?? _item.botId,
                ),
                DsNavRow(
                  label: l10n.libraryWhen,
                  value: taskWhen(context, _item.at),
                ),
                DsNavRow(
                  label: l10n.librarySize,
                  value: librarySize(context, _item.size),
                ),
                DsNavRow(
                  label: l10n.libraryFrom,
                  value: _item.origin == api.LibraryItemOrigin.reply
                      ? (_item.sessionTitle?.trim().isNotEmpty ?? false)
                            ? _item.sessionTitle
                            : l10n.libraryFromChat
                      : l10n.libraryFromFolder,
                  onTap: sid == null
                      ? null
                      : () => context.push(
                          Routes.bot(_item.botId, sessionId: sid),
                        ),
                ),
                DsNavRow(
                  key: const ValueKey('library-path'),
                  label: l10n.libraryPath,
                  value: _item.path,
                  monoValue: true,
                  divider: false,
                  onTap: _copyPath,
                  trailing: Icon(
                    Icons.content_copy_rounded,
                    size: 16,
                    color: p.textMuted,
                  ),
                ),
                if (sid != null)
                  Padding(
                    padding: const EdgeInsets.only(top: DsSpacing.m),
                    child: OutlinedButton.icon(
                      key: const ValueKey('library-open-chat'),
                      icon: const Icon(Icons.chat_bubble_outline_rounded),
                      label: Text(l10n.libraryOpenChat),
                      onPressed: () =>
                          context.push(Routes.bot(_item.botId, sessionId: sid)),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Preview extends ConsumerWidget {
  const _Preview({
    required this.item,
    required this.preview,
    required this.onShare,
  });

  final api.LibraryItem item;
  final LibraryPreview preview;
  final VoidCallback? onShare;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final p = DsPalette.of(context);
    if (preview == LibraryPreview.none) {
      return Padding(
        padding: const EdgeInsets.fromLTRB(20, 24, 20, 8),
        child: DsCard(
          child: Column(
            spacing: 12,
            children: [
              Icon(libraryIcon(item), size: 48, color: p.accent),
              Text(
                item.tooLarge ? l10n.libraryTooLarge : l10n.libraryNoPreview,
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 14, color: p.textMuted),
              ),
              if (!item.tooLarge)
                FilledButton.icon(
                  key: const ValueKey('library-open-in'),
                  icon: const Icon(Icons.open_in_new_rounded),
                  label: Text(l10n.libraryOpenIn),
                  onPressed: onShare,
                ),
            ],
          ),
        ),
      );
    }
    final bytes = ref.watch(libraryFileProvider((item.botId, item.path)));
    return bytes.when(
      loading: () => SizedBox(
        height: 240,
        child: DsStateView.loading(title: l10n.libraryLoadingFile),
      ),
      error: (e, _) => SizedBox(
        height: 320,
        child: ErrorStateView(
          error: e,
          onRetry: () =>
              ref.invalidate(libraryFileProvider((item.botId, item.path))),
        ),
      ),
      data: (b) => switch (preview) {
        LibraryPreview.image => _ImagePreview(bytes: b, name: item.name),
        LibraryPreview.markdown => Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
          child: ChatMarkdown(_text(b), botId: item.botId),
        ),
        _ => _TextPreview(text: _text(b)),
      },
    );
  }

  static String _text(Uint8List b) {
    final text = utf8.decode(b, allowMalformed: true);
    return text.length > _maxPreviewChars
        ? text.substring(0, _maxPreviewChars)
        : text;
  }
}

class _ImagePreview extends StatelessWidget {
  const _ImagePreview({required this.bytes, required this.name});

  final Uint8List bytes;
  final String name;

  @override
  Widget build(BuildContext context) {
    final p = DsPalette.of(context);
    final height = MediaQuery.sizeOf(context).height * 0.55;
    return Container(
      height: height,
      color: p.surface,
      child: InteractiveViewer(
        key: const ValueKey('library-image'),
        maxScale: 6,
        child: Center(
          child: Image.memory(
            bytes,
            semanticLabel: name,
            errorBuilder: (_, _, _) =>
                Icon(Icons.broken_image_outlined, color: p.textMuted, size: 48),
          ),
        ),
      ),
    );
  }
}

class _TextPreview extends StatelessWidget {
  const _TextPreview({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    final p = DsPalette.of(context);
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: p.surface,
        borderRadius: BorderRadius.circular(DsRadius.field),
        border: Border.all(color: p.border),
      ),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: SelectableText(
          text,
          key: const ValueKey('library-text'),
          style: DsTheme.mono(context, size: 13).copyWith(color: p.text),
        ),
      ),
    );
  }
}
