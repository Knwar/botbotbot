import 'dart:convert';

import 'package:design_system/design_system.dart';
import 'package:material_ui/material_ui.dart';

import '../../../l10n/gen/app_localizations.dart';
import '../domain/thread.dart';
import 'chat_markdown.dart';
import 'code_highlight.dart';

// ── Reading a tool's arguments and output ──────────────────────────────────

/// A tool's arguments as a map, when they are a JSON object.
Map<String, Object?>? toolArgsOf(String? args) {
  if (args == null) return null;
  try {
    final j = jsonDecode(args);
    return j is Map ? j.cast<String, Object?>() : null;
  } on FormatException {
    return null;
  }
}

/// The one line that says what a tool was asked: its command, path, query
/// or URL, else its first short argument, else Hermes's preview.
String? toolSummary(ToolItem t) {
  final args = toolArgsOf(t.args);
  if (args != null) {
    for (final k in const [
      'command',
      'cmd',
      'path',
      'file_path',
      'query',
      'q',
      'url',
      'pattern',
      'prompt',
      'code',
      'name',
    ]) {
      final v = args[k];
      if (v is String && v.trim().isNotEmpty) return _oneLine(v);
    }
    for (final v in args.values) {
      if (v is String && v.trim().isNotEmpty) return _oneLine(v);
    }
  }
  final p = t.preview;
  return p == null ? null : _oneLine(p);
}

String _oneLine(String s) {
  final line = s.trim().split('\n').first.trim();
  return line.length > 160 ? '${line.substring(0, 160)}…' : line;
}

/// How a tool's output is shown.
enum ToolOutputKind { diff, terminal, code, text }

/// What a tool's output is, judged from the tool and what it said.
({ToolOutputKind kind, String text, String? language}) toolOutputOf(
  ToolItem t,
) {
  var text = t.output ?? '';
  final args = toolArgsOf(t.args);
  // A JSON answer: its main text field is the output.
  try {
    final j = jsonDecode(text);
    if (j is Map) {
      for (final k in const [
        'diff',
        'output',
        'stdout',
        'content',
        'result',
        'text',
      ]) {
        final v = j[k];
        if (v is String && v.trim().isNotEmpty) {
          text = v;
          break;
        }
      }
      if (text == t.output) {
        text = const JsonEncoder.withIndent('  ').convert(j);
        return (kind: ToolOutputKind.code, text: text, language: 'json');
      }
    }
  } on FormatException {
    // Plain text.
  }
  if (looksLikeDiff(text)) {
    return (kind: ToolOutputKind.diff, text: text, language: null);
  }
  final name = t.name.toLowerCase();
  final command = args?['command'] ?? args?['cmd'];
  if (command is String ||
      const {
        'terminal',
        'shell',
        'bash',
        'execute_code',
        'process',
        'run_command',
      }.contains(name)) {
    return (kind: ToolOutputKind.terminal, text: text, language: null);
  }
  final path = args?['path'] ?? args?['file_path'];
  if (path is String && languageOfPath(path) != null) {
    return (
      kind: ToolOutputKind.code,
      text: text,
      language: languageOfPath(path),
    );
  }
  return (kind: ToolOutputKind.text, text: text, language: null);
}

/// Whether [text] is a unified diff.
bool looksLikeDiff(String text) {
  final lines = text.split('\n');
  return lines.any((l) => l.startsWith('@@ ')) ||
      (lines.any((l) => l.startsWith('--- ')) &&
          lines.any((l) => l.startsWith('+++ ')));
}

/// Images a tool's output names: web or `data:` URLs, and files on the
/// machine (`MEDIA:` paths or plain absolute paths) with an image extension.
({List<String> urls, List<String> paths}) toolImagesOf(String? output) {
  if (output == null) return (urls: const [], paths: const []);
  final urls = <String>{};
  final paths = <String>{};
  for (final m in _imageUrl.allMatches(output)) {
    urls.add(m[0]!);
  }
  for (final m in _imagePath.allMatches(output)) {
    final p = m[1]!;
    if (!urls.any((u) => u.endsWith(p))) paths.add(p);
  }
  return (urls: urls.take(6).toList(), paths: paths.take(6).toList());
}

final _imageUrl = RegExp(
  r'''data:image/[a-z+]+;base64,[A-Za-z0-9+/=]+|https?://[^\s"'<>)]+\.(?:png|jpe?g|gif|webp)(?:\?[^\s"'<>)]*)?''',
  caseSensitive: false,
);
final _imagePath = RegExp(
  r'''(?:MEDIA:|(?<=["'\s(]|^))(/[^\s"'<>:)]+\.(?:png|jpe?g|gif|webp))''',
  caseSensitive: false,
  multiLine: true,
);

// ── ANSI ───────────────────────────────────────────────────────────────────

final _sgr = RegExp('\x1B\\[([0-9;]*)m');
final _otherEscape = RegExp(
  '\x1B\\][^\x07\x1B]*(?:\x07|\x1B\\\\)|\x1B\\[[0-9;?]*[A-Za-ln-z]|\x1B\\[[0-9;]*\\?[0-9;]*m|\x1B[()][A-Za-z0-9]|\x1B[=>]',
);

/// [text] without terminal escape sequences.
String stripAnsi(String text) =>
    text.replaceAll(_sgr, '').replaceAll(_otherEscape, '');

/// One run of terminal output in one style: [color] is an ANSI colour
/// index (0-7 normal, 8-15 bright) or null for the default.
typedef AnsiRun = ({String text, int? color, bool bold});

/// Terminal output split into styled runs (SGR colours and bold); other
/// escape sequences are dropped.
List<AnsiRun> ansiRuns(String text) {
  final clean = text.replaceAll(_otherEscape, '');
  final runs = <AnsiRun>[];
  int? color;
  var bold = false;
  var at = 0;
  for (final m in _sgr.allMatches(clean)) {
    if (m.start > at) {
      runs.add((text: clean.substring(at, m.start), color: color, bold: bold));
    }
    final codes = m[1]!.isEmpty
        ? const [0]
        : m[1]!.split(';').map((c) => int.tryParse(c) ?? 0).toList();
    for (final c in codes) {
      if (c == 0) {
        color = null;
        bold = false;
      } else if (c == 1) {
        bold = true;
      } else if (c == 22) {
        bold = false;
      } else if (c >= 30 && c <= 37) {
        color = c - 30;
      } else if (c >= 90 && c <= 97) {
        color = c - 90 + 8;
      } else if (c == 39) {
        color = null;
      }
    }
    at = m.end;
  }
  if (at < clean.length) {
    runs.add((text: clean.substring(at), color: color, bold: bold));
  }
  return runs;
}

Color? _ansiColor(DsPaletteData p, int? c) =>
    switch (c == null ? null : c % 8) {
      null => null,
      0 => p.textFaint,
      1 => p.danger,
      2 => p.ok,
      3 => p.warn,
      4 => Color.lerp(p.text, p.accent, 0.45),
      5 => p.accent,
      6 => Color.lerp(p.ok, p.text, 0.4),
      _ => p.text,
    };

// ── Widgets ────────────────────────────────────────────────────────────────

/// A tool's details: what it was asked and what it answered, each in the
/// form that reads best (a command line, coloured terminal output, a
/// coloured diff, highlighted code, images).
class ToolDetails extends StatelessWidget {
  const ToolDetails({super.key, required this.item, required this.botId});

  final ToolItem item;

  /// Whose machine the files the output names are on.
  final String botId;

  /// Lines of output shown before "Show all".
  static const foldLines = 24;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final args = toolArgsOf(item.args);
    final command = args?['command'] ?? args?['cmd'];
    final out = item.output == null ? null : toolOutputOf(item);
    final images = toolImagesOf(item.output);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (command is String)
          _Block(
            label: l10n.chatToolInput,
            text: '\$ $command',
            copy: command,
            child: Text(command.trim(), style: DsTheme.mono(context, size: 12)),
          )
        else if (item.args != null)
          _Block(
            label: l10n.chatToolInput,
            text: item.args!,
            copy: item.args!,
            child: _FoldedText(
              text: args == null
                  ? item.args!
                  : const JsonEncoder.withIndent('  ').convert(args),
              build: (t) => Text.rich(
                highlightedSpan(
                  context,
                  t,
                  args == null ? 'text' : 'json',
                  style: DsTheme.mono(context, size: 12),
                ),
              ),
            ),
          ),
        if (out != null && out.text.trim().isNotEmpty)
          _Block(
            key: const ValueKey('tool-output'),
            label: l10n.chatToolOutput,
            text: out.text,
            copy: stripAnsi(out.text),
            child: _FoldedText(
              text: out.text,
              build: (t) => switch (out.kind) {
                ToolOutputKind.diff => DiffText(t),
                ToolOutputKind.terminal => AnsiText(t),
                ToolOutputKind.code => Text.rich(
                  highlightedSpan(
                    context,
                    t,
                    out.language,
                    style: DsTheme.mono(context, size: 12),
                  ),
                ),
                ToolOutputKind.text => Text(
                  stripAnsi(t),
                  style: DsTheme.mono(context, size: 12),
                ),
              },
            ),
          ),
        for (final url in images.urls)
          Padding(
            padding: const EdgeInsets.only(top: DsSpacing.s),
            child: GestureDetector(
              onTap: () {
                final image = chatImageProvider(url);
                if (image != null) showImageViewer(context, image);
              },
              child: ChatImage(url: url),
            ),
          ),
        for (final path in images.paths)
          Padding(
            padding: const EdgeInsets.only(top: DsSpacing.s),
            child: MediaChip(botId: botId, path: path),
          ),
      ],
    );
  }
}

/// A labelled, raised, sideways-scrolling block with a copy button.
class _Block extends StatelessWidget {
  const _Block({
    super.key,
    required this.label,
    required this.text,
    required this.child,
    required this.copy,
  });

  final String label;
  final String text;
  final String copy;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final p = DsPalette.of(context);
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(top: DsSpacing.s),
      decoration: BoxDecoration(
        color: p.surface,
        borderRadius: BorderRadius.circular(DsRadius.chip),
        border: Border.all(color: p.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 2, 2, 0),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    label,
                    style: Theme.of(context).textTheme.labelSmall,
                  ),
                ),
                IconButton(
                  visualDensity: VisualDensity.compact,
                  icon: const Icon(Icons.content_copy_rounded, size: 14),
                  color: p.textFaint,
                  tooltip: l10n.chatCopy,
                  onPressed: () => copyWithNote(context, copy),
                ),
              ],
            ),
          ),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.fromLTRB(12, 0, 12, 10),
            child: child,
          ),
        ],
      ),
    );
  }
}

/// Long text folded to its first [ToolDetails.foldLines] lines, with
/// "Show all".
class _FoldedText extends StatefulWidget {
  const _FoldedText({required this.text, required this.build});
  final String text;
  final Widget Function(String text) build;

  @override
  State<_FoldedText> createState() => _FoldedTextState();
}

class _FoldedTextState extends State<_FoldedText> {
  var _all = false;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final lines = widget.text.split('\n');
    final fold = !_all && lines.length > ToolDetails.foldLines;
    final shown = fold
        ? lines.take(ToolDetails.foldLines).join('\n')
        : widget.text;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        widget.build(shown),
        if (fold)
          TextButton(
            key: const ValueKey('tool-output-more'),
            style: TextButton.styleFrom(
              padding: EdgeInsets.zero,
              visualDensity: VisualDensity.compact,
            ),
            onPressed: () => setState(() => _all = true),
            child: Text(
              l10n.chatToolShowAll(lines.length - ToolDetails.foldLines),
            ),
          ),
      ],
    );
  }
}

/// Terminal output in monospace, in its colours.
class AnsiText extends StatelessWidget {
  const AnsiText(this.text, {super.key});
  final String text;

  @override
  Widget build(BuildContext context) {
    final p = DsPalette.of(context);
    return Text.rich(
      TextSpan(
        style: DsTheme.mono(context, size: 12),
        children: [
          for (final r in ansiRuns(text))
            TextSpan(
              text: r.text,
              style: TextStyle(
                color: _ansiColor(p, r.color),
                fontWeight: r.bold ? FontWeight.w700 : null,
              ),
            ),
        ],
      ),
    );
  }
}

/// A unified diff: added lines green, removed red, hunks in the accent.
class DiffText extends StatelessWidget {
  const DiffText(this.text, {super.key});
  final String text;

  @override
  Widget build(BuildContext context) {
    final p = DsPalette.of(context);
    final mono = DsTheme.mono(context, size: 12);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final line in stripAnsi(text).split('\n'))
          Container(
            color: line.startsWith('+') && !line.startsWith('+++')
                ? p.okSurface
                : line.startsWith('-') && !line.startsWith('---')
                ? p.dangerSurface
                : null,
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Text(
              line,
              style: mono.copyWith(
                color: line.startsWith('@@')
                    ? p.accent
                    : line.startsWith('+++') || line.startsWith('---')
                    ? p.textMuted
                    : line.startsWith('+')
                    ? p.ok
                    : line.startsWith('-')
                    ? p.danger
                    : null,
              ),
            ),
          ),
      ],
    );
  }
}
