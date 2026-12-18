import 'dart:io';

import 'package:design_system/design_system.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router.dart' show Routes;
import '../../../data/attachments/attachment.dart';
import '../../../data/remote/providers.dart';
import '../../../l10n/gen/app_localizations.dart';
import '../../chats/presentation/chats_format.dart' show failureText;
import '../application/media.dart';
import 'chat_markdown.dart' show chatImageProvider, showImageViewer;

/// A size as people read it: "820 KB", "3.4 MB".
String fileSizeLabel(AppLocalizations l10n, int bytes) {
  if (bytes < 1024) return l10n.chatFileSizeBytes('$bytes');
  if (bytes < 1024 * 1024) {
    return l10n.chatFileSizeKb('${(bytes / 1024).round()}');
  }
  final mb = bytes / (1024 * 1024);
  return l10n.chatFileSizeMb(
    mb >= 10 ? '${mb.round()}' : mb.toStringAsFixed(1),
  );
}

ImageProvider? _imageOf(ChatAttachment a) {
  if (a.localPath case final path?) {
    final file = File(path);
    return file.existsSync() ? FileImage(file) : null;
  }
  if (a.url case final url?) return chatImageProvider(url);
  return null;
}

IconData _fileIcon(ChatAttachment a) {
  final mime = a.mime ?? mimeOf(a.name);
  if (mime.startsWith('image/')) return Icons.image_outlined;
  if (mime.startsWith('audio/')) return Icons.audiotrack_outlined;
  if (mime.startsWith('video/')) return Icons.movie_outlined;
  if (mime == 'application/pdf') return Icons.picture_as_pdf_outlined;
  if (mime.startsWith('text/') || mime == 'application/json') {
    return Icons.description_outlined;
  }
  if (mime == 'application/zip') return Icons.folder_zip_outlined;
  return Icons.insert_drive_file_outlined;
}

/// One file of a message: its icon, name and size.
class AttachmentFileChip extends StatelessWidget {
  const AttachmentFileChip({
    super.key,
    required this.attachment,
    this.onRemove,
  });

  final ChatAttachment attachment;
  final VoidCallback? onRemove;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final p = DsPalette.of(context);
    final a = attachment;
    return Container(
      constraints: const BoxConstraints(maxWidth: 240),
      padding: EdgeInsets.fromLTRB(10, 6, onRemove == null ? 12 : 0, 6),
      decoration: BoxDecoration(
        color: p.surface,
        borderRadius: BorderRadius.circular(DsRadius.field),
        border: Border.all(color: p.border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(_fileIcon(a), size: 20, color: p.accent),
          const SizedBox(width: 8),
          Flexible(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  a.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                    color: p.text,
                  ),
                ),
                if (a.size case final size?)
                  Text(
                    fileSizeLabel(l10n, size),
                    style: TextStyle(fontSize: 12, color: p.textMuted),
                  ),
              ],
            ),
          ),
          if (onRemove != null)
            IconButton(
              key: ValueKey('attachment-remove-${a.name}'),
              visualDensity: VisualDensity.compact,
              icon: const Icon(Icons.close_rounded, size: 18),
              color: p.textMuted,
              tooltip: l10n.chatAttachRemove(a.name),
              onPressed: onRemove,
            ),
        ],
      ),
    );
  }
}

/// A photo of a message, [size] square; tap opens it.
class AttachmentThumbnail extends StatelessWidget {
  const AttachmentThumbnail({
    super.key,
    required this.attachment,
    this.size = 64,
    this.onRemove,
  });

  final ChatAttachment attachment;
  final double size;
  final VoidCallback? onRemove;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final p = DsPalette.of(context);
    final image = _imageOf(attachment);
    final missing = Container(
      width: size,
      height: size,
      color: p.surfaceRaised,
      alignment: Alignment.center,
      child: Icon(
        Icons.broken_image_outlined,
        color: p.textMuted,
        semanticLabel: l10n.chatAttachmentMissing,
      ),
    );
    final picture = ClipRRect(
      borderRadius: BorderRadius.circular(DsRadius.field),
      child: image == null
          ? missing
          : GestureDetector(
              onTap: () => showImageViewer(context, image),
              child: Semantics(
                image: true,
                button: true,
                label: l10n.chatsOpenImage,
                child: Image(
                  // Decoded at about the size it shows, not the photo's.
                  image: ResizeImage(
                    image,
                    width: (size * 3).round(),
                    policy: ResizeImagePolicy.fit,
                  ),
                  width: size,
                  height: size,
                  fit: BoxFit.cover,
                  errorBuilder: (_, _, _) => missing,
                ),
              ),
            ),
    );
    if (onRemove == null) return picture;
    return Stack(
      clipBehavior: Clip.none,
      children: [
        picture,
        Positioned(
          top: -8,
          right: -8,
          child: IconButton(
            key: ValueKey('attachment-remove-${attachment.name}'),
            style: IconButton.styleFrom(
              backgroundColor: p.text,
              foregroundColor: p.background,
              minimumSize: const Size(24, 24),
              fixedSize: const Size(24, 24),
              padding: EdgeInsets.zero,
            ),
            icon: const Icon(Icons.close_rounded, size: 14),
            tooltip: l10n.chatAttachRemove(attachment.name),
            onPressed: onRemove,
          ),
        ),
      ],
    );
  }
}

/// What the user picked for the next message, above the composer: photos
/// as thumbnails, files as chips, each with a remove button.
class PendingAttachments extends StatelessWidget {
  const PendingAttachments({
    super.key,
    required this.attachments,
    required this.onRemove,
  });

  final List<ChatAttachment> attachments;
  final ValueChanged<ChatAttachment> onRemove;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      key: const ValueKey('pending-attachments'),
      height: 76,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.fromLTRB(4, 10, 4, 2),
        children: [
          for (final a in attachments)
            Padding(
              padding: const EdgeInsets.only(right: 12),
              child: Center(
                child: a.isImage
                    ? AttachmentThumbnail(
                        attachment: a,
                        size: 56,
                        onRemove: () => onRemove(a),
                      )
                    : AttachmentFileChip(
                        attachment: a,
                        onRemove: () => onRemove(a),
                      ),
              ),
            ),
        ],
      ),
    );
  }
}

/// The attachments of a sent message, above its bubble.
class SentAttachments extends StatelessWidget {
  const SentAttachments({super.key, required this.attachments});

  final List<ChatAttachment> attachments;

  @override
  Widget build(BuildContext context) {
    final images = attachments.where((a) => a.isImage).toList();
    final files = attachments.where((a) => !a.isImage).toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        if (images.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(bottom: DsSpacing.xs),
            child: Wrap(
              alignment: WrapAlignment.end,
              spacing: DsSpacing.xs,
              runSpacing: DsSpacing.xs,
              children: [
                for (final a in images)
                  AttachmentThumbnail(
                    attachment: a,
                    size: images.length == 1 ? 180 : 96,
                  ),
              ],
            ),
          ),
        for (final a in files)
          Padding(
            padding: const EdgeInsets.only(bottom: DsSpacing.xs),
            child: AttachmentFileChip(attachment: a),
          ),
      ],
    );
  }
}

/// The composer while recording: a red dot, the time, cancel and done.
class VoiceRecordingBar extends StatelessWidget {
  const VoiceRecordingBar({
    super.key,
    required this.elapsed,
    required this.transcribing,
    required this.onCancel,
  });

  final Duration elapsed;
  final bool transcribing;
  final VoidCallback onCancel;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final p = DsPalette.of(context);
    final time =
        '${elapsed.inMinutes}:${(elapsed.inSeconds % 60).toString().padLeft(2, '0')}';
    return Row(
      key: const ValueKey('voice-bar'),
      children: [
        if (transcribing) ...[
          const SizedBox(width: 12),
          const SizedBox.square(
            dimension: 16,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              l10n.chatVoiceTranscribing,
              style: TextStyle(fontSize: 15, color: p.textMuted),
            ),
          ),
        ] else ...[
          IconButton(
            key: const ValueKey('voice-cancel'),
            icon: const Icon(Icons.close_rounded),
            color: p.textMuted,
            tooltip: l10n.chatVoiceCancel,
            onPressed: onCancel,
          ),
          Icon(Icons.fiber_manual_record_rounded, size: 14, color: p.danger),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              l10n.chatVoiceRecording(time),
              style: TextStyle(
                fontSize: 15,
                color: p.text,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
        ],
      ],
    );
  }
}

/// Explains why speech to text ([readAloud] false) or Read aloud cannot run
/// on [botName]'s machine, with the settings that fix it.
Future<void> showVoiceSetupSheet(
  BuildContext context, {
  required String botName,
  required String? reason,
  bool readAloud = false,
}) {
  final l10n = AppLocalizations.of(context);
  final off = !readAloud && reason == 'off';
  final title = readAloud
      ? l10n.chatReadAloudOffTitle
      : off
      ? l10n.chatVoiceOffTitle
      : l10n.chatVoiceNotSetUpTitle;
  final message = readAloud
      ? l10n.chatReadAloudOffMessage(botName)
      : off
      ? l10n.chatVoiceOffMessage(botName)
      : l10n.chatVoiceNotSetUpMessage(botName);
  return showModalBottomSheet<void>(
    context: context,
    useSafeArea: true,
    builder: (sheet) {
      final router = GoRouter.maybeOf(context);
      void open(String route) {
        Navigator.of(sheet).pop();
        router?.push(route);
      }

      return Padding(
        key: const ValueKey('voice-setup'),
        padding: const EdgeInsets.fromLTRB(20, 20, 20, DsSpacing.m),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: Theme.of(sheet).textTheme.titleMedium),
            const SizedBox(height: DsSpacing.s),
            Text(message, style: Theme.of(sheet).textTheme.bodyMedium),
            const SizedBox(height: DsSpacing.m),
            Wrap(
              spacing: DsSpacing.s,
              runSpacing: DsSpacing.s,
              alignment: WrapAlignment.end,
              children: [
                TextButton(
                  onPressed: () => Navigator.of(sheet).pop(),
                  child: Text(l10n.chatVoiceNotNow),
                ),
                OutlinedButton(
                  key: const ValueKey('voice-setup-config'),
                  onPressed: () => open(Routes.config),
                  child: Text(l10n.chatVoiceOpenConfig),
                ),
                if (!off)
                  FilledButton(
                    key: const ValueKey('voice-setup-keys'),
                    onPressed: () => open(Routes.modelsKeys),
                    child: Text(l10n.chatVoiceOpenKeys),
                  ),
              ],
            ),
          ],
        ),
      );
    },
  );
}

/// Reads a bot reply aloud with the bot's voice; again stops it.
class ReadAloudButton extends ConsumerWidget {
  const ReadAloudButton({
    super.key,
    required this.botId,
    required this.botName,
    required this.messageId,
    required this.text,
  });

  final String botId;
  final String botName;
  final String messageId;

  /// What is read: the reply as plain text.
  final String text;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final p = DsPalette.of(context);
    if (ref.watch(hermesFeatureOffProvider('voice')) != null) {
      return const SizedBox.shrink();
    }
    final state = ref.watch(readAloudProvider);
    final mine = state.messageId == messageId;
    final loading = mine && state.loading;
    return IconButton(
      key: ValueKey('read-aloud-$messageId'),
      visualDensity: VisualDensity.compact,
      icon: loading
          ? const SizedBox.square(
              dimension: 14,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          : Icon(
              mine ? Icons.stop_circle_outlined : Icons.volume_up_outlined,
              size: 18,
            ),
      color: mine ? p.accent : p.textFaint,
      tooltip: loading
          ? l10n.chatReadAloudLoading
          : mine
          ? l10n.chatReadAloudStop
          : l10n.chatReadAloud,
      onPressed: () async {
        final messenger = ScaffoldMessenger.of(context);
        final problem = await ref
            .read(readAloudProvider.notifier)
            .toggle(botId: botId, messageId: messageId, text: text);
        if (!context.mounted) return;
        switch (problem) {
          case null:
            return;
          case ReadAloudUnavailable(:final reason):
            await showVoiceSetupSheet(
              context,
              botName: botName,
              reason: reason,
              readAloud: true,
            );
          case ReadAloudFailed(:final error):
            messenger.showSnackBar(
              SnackBar(
                content: Text(
                  failureText(context, error, l10n.chatReadAloudFailed),
                ),
              ),
            );
        }
      },
    );
  }
}
