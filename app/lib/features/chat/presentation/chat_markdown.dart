import 'dart:typed_data';

import 'package:design_system/design_system.dart';
import 'package:flutter/foundation.dart' show defaultTargetPlatform, kIsWeb;
import 'package:flutter/gestures.dart' show TapGestureRecognizer;
import 'package:flutter/services.dart' show Clipboard, ClipboardData;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gpt_markdown/gpt_markdown.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../data/remote/companion_gateway.dart';
import '../../../data/remote/management.dart';
import '../../../l10n/gen/app_localizations.dart';
import '../../chats/presentation/chats_format.dart';
import 'code_highlight.dart';

/// Opens a link outside the app. Tests replace it.
final linkLauncherProvider = Provider<Future<void> Function(Uri uri)>(
  (ref) =>
      (uri) => launchUrl(uri, mode: LaunchMode.externalApplication),
);

/// Opens [url] when it is a web or mail link; anything else is ignored (a
/// reply may name `file:` or app schemes the phone should not follow).
Future<void> openChatLink(WidgetRef ref, String url) async {
  final uri = Uri.tryParse(url.trim());
  if (uri == null || !const {'http', 'https', 'mailto'}.contains(uri.scheme)) {
    return;
  }
  await ref.read(linkLauncherProvider)(uri);
}

/// A part of a message: markdown, or a file the bot named (`MEDIA:/path`).
typedef ChatPart = ({String? markdown, String? mediaPath});

final _media = RegExp(r'MEDIA:\s*([^\s`<>"]+)');

/// Splits [text] at its `MEDIA:/path` tags (Hermes names files it made that
/// way; images too while a reply still streams).
List<ChatPart> chatParts(String text) {
  final parts = <ChatPart>[];
  var at = 0;
  for (final m in _media.allMatches(text)) {
    final before = text.substring(at, m.start);
    if (before.trim().isNotEmpty) {
      parts.add((markdown: before, mediaPath: null));
    }
    final path = m.group(1)!.replaceAll(RegExp(r'''[.,;:)'\]]+$'''), '');
    parts.add((markdown: null, mediaPath: path));
    at = m.end;
  }
  final rest = text.substring(at);
  if (rest.trim().isNotEmpty || parts.isEmpty) {
    parts.add((markdown: rest, mediaPath: null));
  }
  return parts;
}

/// Markdown as plain text, line breaks kept ("Copy as text").
String markdownAsText(String md) => md
    .replaceAllMapped(RegExp(r'```[^\n]*\n([\s\S]*?)```'), (m) => m.group(1)!)
    .replaceAllMapped(RegExp(r'!?\[([^\]]*)\]\(([^)]*)\)'), (m) {
      final label = m.group(1)!;
      final url = m.group(2)!;
      return label.isEmpty || label == url ? url : '$label ($url)';
    })
    .replaceAll(RegExp(r'^#{1,6}\s+', multiLine: true), '')
    .replaceAll(RegExp(r'^>\s?', multiLine: true), '')
    .replaceAll(RegExp(r'(\*\*|__|~~|`)'), '')
    .replaceAll(RegExp(r'(?<![\w*])[*_](?=\S)|(?<=\S)[*_](?![\w*])'), '')
    .trim();

/// A message rendered from markdown: links open, images show (and open
/// full screen), `MEDIA:` files become attachment chips, code blocks have a
/// copy button. [botId] is whose files the chips fetch.
class ChatMarkdown extends ConsumerWidget {
  const ChatMarkdown(this.text, {super.key, required this.botId, this.style});

  final String text;
  final String botId;
  final TextStyle? style;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = DsPalette.of(context);
    final style =
        this.style ??
        Theme.of(context).textTheme.bodyLarge!.copyWith(color: p.text);
    final parts = chatParts(text);
    Widget markdown(String md) => GptMarkdown(
      md,
      style: style,
      onLinkTap: (url, _) => openChatLink(ref, url),
      imageBuilder: (context, url, width, height) =>
          ChatImage(url: url, width: width, height: height),
      onImageTap: (url) {
        final image = chatImageProvider(url);
        if (image != null) showImageViewer(context, image);
      },
      inlineCodeBuilder: (context, code, codeStyle, chip) => CodeTextSpan(
        text: code,
        codeStyle: chip.copyWith(backgroundColor: p.surfaceRaised),
        style: codeStyle.merge(DsTheme.mono(context, size: 14.5)),
      ),
      codeBuilder: (context, name, code, closed) =>
          ChatCodeBlock(name: name, code: code),
    );
    return DefaultTextStyle.merge(
      style: style,
      child: parts.length == 1 && parts.single.markdown != null
          ? markdown(parts.single.markdown!)
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (final part in parts)
                  if (part.mediaPath case final path?)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: MediaChip(botId: botId, path: path),
                    )
                  else
                    markdown(part.markdown!),
              ],
            ),
    );
  }
}

/// Plain text with its bare web and mail links tappable (the user's own
/// messages, which are not markdown).
class LinkifiedText extends ConsumerStatefulWidget {
  const LinkifiedText(this.text, {super.key, this.style});

  final String text;
  final TextStyle? style;

  @override
  ConsumerState<LinkifiedText> createState() => _LinkifiedTextState();
}

class _LinkifiedTextState extends ConsumerState<LinkifiedText> {
  static final _link = RegExp(
    r'''(?:https?://|mailto:)[^\s<>"']+[^\s<>"'.,;:!?)\]]''',
  );
  final _taps = <TapGestureRecognizer>[];

  @override
  void dispose() {
    for (final t in _taps) {
      t.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    for (final t in _taps) {
      t.dispose();
    }
    _taps.clear();
    final p = DsPalette.of(context);
    final spans = <InlineSpan>[];
    var at = 0;
    for (final m in _link.allMatches(widget.text)) {
      if (m.start > at) {
        spans.add(TextSpan(text: widget.text.substring(at, m.start)));
      }
      final url = m.group(0)!;
      final tap = TapGestureRecognizer()..onTap = () => openChatLink(ref, url);
      _taps.add(tap);
      spans.add(
        TextSpan(
          text: url,
          recognizer: tap,
          style: TextStyle(
            color: p.accent,
            decoration: TextDecoration.underline,
            decorationColor: p.accent,
          ),
        ),
      );
      at = m.end;
    }
    if (at < widget.text.length) {
      spans.add(TextSpan(text: widget.text.substring(at)));
    }
    return Text.rich(TextSpan(children: spans), style: widget.style);
  }
}

final _dataImages = <String, Uint8List>{};

/// The image of a markdown image's [url]: a `data:` URL (Hermes inlines
/// images in final replies) or a web address; null for anything else.
ImageProvider? chatImageProvider(String url) {
  if (url.startsWith('data:')) {
    final bytes = _dataImages[url] ??= () {
      try {
        return UriData.parse(url).contentAsBytes();
      } on FormatException {
        return Uint8List(0);
      }
    }();
    // Decoded once per URL; a handful of recent ones are kept.
    if (_dataImages.length > 24) _dataImages.remove(_dataImages.keys.first);
    return bytes.isEmpty ? null : MemoryImage(bytes);
  }
  final uri = Uri.tryParse(url);
  if (uri != null && (uri.scheme == 'https' || uri.scheme == 'http')) {
    return NetworkImage(url);
  }
  return null;
}

/// An image in a message: at most 320 high, rounded, tap opens it.
class ChatImage extends StatelessWidget {
  const ChatImage({super.key, required this.url, this.width, this.height});

  final String url;
  final double? width;
  final double? height;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final p = DsPalette.of(context);
    final image = chatImageProvider(url);
    final broken = Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: p.surface,
        borderRadius: BorderRadius.circular(DsRadius.field),
        border: Border.all(color: p.border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.broken_image_outlined, size: 18, color: p.textMuted),
          const SizedBox(width: 8),
          Text(
            l10n.chatsImageUnavailable,
            style: TextStyle(fontSize: 13, color: p.textMuted),
          ),
        ],
      ),
    );
    if (image == null) return broken;
    return Semantics(
      image: true,
      button: true,
      label: l10n.chatsOpenImage,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxHeight: 320),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(DsRadius.field),
          child: Image(
            image: image,
            width: width,
            height: height,
            fit: BoxFit.contain,
            errorBuilder: (_, _, _) => broken,
          ),
        ),
      ),
    );
  }
}

/// Shows [image] full screen, with pinch to zoom.
Future<void> showImageViewer(BuildContext context, ImageProvider image) =>
    Navigator.of(context).push(
      PageRouteBuilder<void>(
        opaque: false,
        barrierColor: const Color(0xF0000000),
        pageBuilder: (context, _, _) => _ImageViewer(image: image),
        transitionsBuilder: (_, animation, _, child) =>
            FadeTransition(opacity: animation, child: child),
      ),
    );

class _ImageViewer extends StatelessWidget {
  const _ImageViewer({required this.image});
  final ImageProvider image;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      backgroundColor: const Color(0x00000000),
      body: Stack(
        children: [
          Positioned.fill(
            child: InteractiveViewer(
              maxScale: 6,
              child: Center(
                child: Image(image: image, fit: BoxFit.contain),
              ),
            ),
          ),
          SafeArea(
            child: Align(
              alignment: Alignment.topRight,
              child: IconButton(
                key: const ValueKey('image-viewer-close'),
                icon: const Icon(Icons.close_rounded),
                color: const Color(0xFFFFFFFF),
                tooltip: l10n.chatsClose,
                onPressed: () => Navigator.of(context).pop(),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

enum _MediaKind { image, audio, video, pdf, text, archive, other }

_MediaKind _kindOf(String path) {
  final ext = path.contains('.') ? path.split('.').last.toLowerCase() : '';
  return switch (ext) {
    'png' || 'jpg' || 'jpeg' || 'gif' || 'webp' || 'bmp' => _MediaKind.image,
    'mp3' || 'wav' || 'ogg' || 'm4a' || 'flac' || 'opus' => _MediaKind.audio,
    'mp4' || 'mov' || 'webm' || 'mkv' => _MediaKind.video,
    'pdf' => _MediaKind.pdf,
    'txt' ||
    'md' ||
    'csv' ||
    'json' ||
    'yaml' ||
    'yml' ||
    'log' => _MediaKind.text,
    'zip' || 'tar' || 'gz' || 'tgz' || '7z' => _MediaKind.archive,
    _ => _MediaKind.other,
  };
}

/// A file a bot named (`MEDIA:/path`): its name and kind. An image opens in
/// the viewer, fetched from the machine; any file's path can be copied. A
/// file the machine will not serve shows as "on the machine".
class MediaChip extends ConsumerStatefulWidget {
  const MediaChip({super.key, required this.botId, required this.path});

  final String botId;
  final String path;

  @override
  ConsumerState<MediaChip> createState() => _MediaChipState();
}

class _MediaChipState extends ConsumerState<MediaChip> {
  var _loading = false;
  var _onMachine = false;

  String get _name =>
      widget.path.split('/').where((s) => s.isNotEmpty).lastOrNull ??
      widget.path;

  Future<void> _copyPath() async {
    await Clipboard.setData(ClipboardData(text: widget.path));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(AppLocalizations.of(context).chatsPathCopied)),
    );
  }

  Future<void> _open() async {
    if (_kindOf(widget.path) != _MediaKind.image || _onMachine) {
      return _copyPath();
    }
    final l10n = AppLocalizations.of(context);
    setState(() => _loading = true);
    try {
      final bytes = await manage(
        () => ref
            .read(apiClientProvider)
            .getBotMedia(id: widget.botId, path: widget.path),
      );
      if (!mounted) return;
      await showImageViewer(context, MemoryImage(Uint8List.fromList(bytes)));
    } on RemoteError catch (e) {
      if (!mounted) return;
      if (e is RejectedError && (e.status == 404 || e.status == 413)) {
        setState(() => _onMachine = true);
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(failureText(context, e, l10n.chatsFileFailed)),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final p = DsPalette.of(context);
    final kind = _kindOf(widget.path);
    final icon = switch (kind) {
      _MediaKind.image => Icons.image_outlined,
      _MediaKind.audio => Icons.audiotrack_outlined,
      _MediaKind.video => Icons.movie_outlined,
      _MediaKind.pdf => Icons.picture_as_pdf_outlined,
      _MediaKind.text => Icons.description_outlined,
      _MediaKind.archive => Icons.folder_zip_outlined,
      _MediaKind.other => Icons.insert_drive_file_outlined,
    };
    final label = _onMachine
        ? l10n.chatsFileOnMachine
        : switch (kind) {
            _MediaKind.image => l10n.chatsFileImage,
            _MediaKind.audio => l10n.chatsFileAudio,
            _MediaKind.video => l10n.chatsFileVideo,
            _MediaKind.pdf => l10n.chatsFilePdf,
            _MediaKind.text => l10n.chatsFileText,
            _MediaKind.archive => l10n.chatsFileArchive,
            _MediaKind.other => l10n.chatsFileOther,
          };
    return Material(
      color: p.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(DsRadius.field),
        side: BorderSide(color: p.border),
      ),
      child: InkWell(
        key: ValueKey('media-${widget.path}'),
        borderRadius: BorderRadius.circular(DsRadius.field),
        onTap: _loading ? null : _open,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 8, 4, 8),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (_loading)
                const SizedBox.square(
                  dimension: 20,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              else
                Icon(icon, size: 20, color: p.accent),
              const SizedBox(width: 10),
              Flexible(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      _name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                        color: p.text,
                      ),
                    ),
                    Text(
                      label,
                      style: TextStyle(fontSize: 12, color: p.textMuted),
                    ),
                  ],
                ),
              ),
              IconButton(
                visualDensity: VisualDensity.compact,
                icon: const Icon(Icons.content_copy_rounded, size: 16),
                color: p.textFaint,
                tooltip: l10n.chatsCopyPath,
                onPressed: _copyPath,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// A fenced code block: mono, on a raised surface, scrolling sideways, with
/// a copy button.
class ChatCodeBlock extends StatelessWidget {
  const ChatCodeBlock({super.key, required this.name, required this.code});
  final String name;
  final String code;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final p = DsPalette.of(context);
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.symmetric(vertical: DsSpacing.s),
      decoration: BoxDecoration(
        color: p.surface,
        borderRadius: BorderRadius.circular(DsRadius.chip),
        border: Border.all(color: p.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 4, 4, 0),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    name.trim(),
                    style: Theme.of(context).textTheme.labelSmall,
                  ),
                ),
                IconButton(
                  visualDensity: VisualDensity.compact,
                  icon: const Icon(Icons.content_copy_rounded, size: 16),
                  color: p.textFaint,
                  tooltip: l10n.chatsCopyCode,
                  onPressed: () => copyWithNote(context, code),
                ),
              ],
            ),
          ),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
            child: Text.rich(
              highlightedSpan(
                context,
                code,
                name.trim().isEmpty ? 'text' : name.trim(),
                style: DsTheme.mono(context),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Copies [text] and says so.
Future<void> copyWithNote(BuildContext context, String text) async {
  await Clipboard.setData(ClipboardData(text: text));
  if (!context.mounted) return;
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(content: Text(AppLocalizations.of(context).chatCopied)),
  );
}

/// Whether a long press is free for the message menu: on touch phones. On
/// desktop and the web a long press (a press-and-drag) selects text, so the
/// menu is left out there and selection works as usual.
bool get messageMenuOnLongPress =>
    !kIsWeb &&
    (defaultTargetPlatform == TargetPlatform.android ||
        defaultTargetPlatform == TargetPlatform.iOS);

/// A message with its long-press menu: Copy (the raw text), Copy as text
/// (a bot's markdown made plain) and Select text.
class MessageMenu extends StatelessWidget {
  const MessageMenu({
    super.key,
    required this.text,
    required this.child,
    this.markdown = false,
  });

  final String text;
  final Widget child;

  /// The text is markdown: offer "Copy as text" too.
  final bool markdown;

  @override
  Widget build(BuildContext context) {
    if (!messageMenuOnLongPress || text.trim().isEmpty) return child;
    return GestureDetector(
      behavior: HitTestBehavior.translucent,
      onLongPress: () => showMessageMenu(context, text, markdown: markdown),
      child: child,
    );
  }
}

/// The message menu as a bottom sheet.
Future<void> showMessageMenu(
  BuildContext context,
  String text, {
  bool markdown = false,
}) {
  final l10n = AppLocalizations.of(context);
  return showModalBottomSheet<void>(
    context: context,
    useSafeArea: true,
    builder: (sheet) {
      void then(Future<void> Function() action) {
        Navigator.of(sheet).pop();
        action();
      }

      return Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ListTile(
            leading: const Icon(Icons.content_copy_rounded),
            title: Text(l10n.chatCopy),
            onTap: () => then(() => copyWithNote(context, text)),
          ),
          if (markdown)
            ListTile(
              leading: const Icon(Icons.notes_rounded),
              title: Text(l10n.chatsCopyAsText),
              onTap: () =>
                  then(() => copyWithNote(context, markdownAsText(text))),
            ),
          ListTile(
            leading: const Icon(Icons.text_fields_rounded),
            title: Text(l10n.chatsSelectText),
            onTap: () => then(
              () => showDialog<void>(
                context: context,
                builder: (context) => AlertDialog(
                  content: SingleChildScrollView(child: SelectableText(text)),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.of(context).pop(),
                      child: Text(l10n.chatsDone),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      );
    },
  );
}
