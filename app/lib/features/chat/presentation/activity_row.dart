import 'package:design_system/design_system.dart';
import 'package:material_ui/material_ui.dart';

import '../../../l10n/gen/app_localizations.dart';
import '../domain/thread.dart';

/// A tool name made readable when there is no label for it:
/// `home_assistant` → `Home assistant`.
String readableTool(String name) {
  final s = name.replaceAll(RegExp('[_.-]+'), ' ').trim();
  return s.isEmpty ? name : s[0].toUpperCase() + s.substring(1);
}

/// What the bot did in a turn, folded to one quiet line above its reply:
/// "Thinking…" or "Searching the web…" while it works, "Thought for 12s ·
/// 3 steps" after. Tapping it shows the thinking and each tool, in order.
class ActivityRow extends StatefulWidget {
  const ActivityRow({
    super.key,
    required this.activity,
    required this.live,
    this.startedAt,
    this.endedAt,
  });

  final TurnActivity activity;

  /// The turn is still running.
  final bool live;
  final DateTime? startedAt;
  final DateTime? endedAt;

  @override
  State<ActivityRow> createState() => _ActivityRowState();
}

class _ActivityRowState extends State<ActivityRow> {
  bool _open = false;

  String _summary(AppLocalizations l10n) {
    final a = widget.activity;
    if (widget.live) {
      final t = a.current;
      return t == null
          ? l10n.chatActivityThinking
          : l10n.chatActivityUsing(
              l10n.toolLabelLive(t.name, readableTool(t.name)),
            );
    }
    final start = widget.startedAt;
    final end = widget.endedAt;
    final secs = start != null && end != null
        ? end.difference(start).inSeconds.clamp(1, 359999)
        : 1;
    final head = a.hasThinking
        ? l10n.chatActivityThought(secs)
        : l10n.chatActivityWorked(secs);
    return a.toolCount == 0
        ? head
        : '$head · ${l10n.chatActivityTools(a.toolCount)}';
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final p = DsPalette.of(context);
    final theme = Theme.of(context);
    final items = widget.activity.items;
    final canOpen = items.isNotEmpty;
    final label = theme.textTheme.bodyMedium!.copyWith(
      color: p.textFaint,
      fontSize: 14,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Semantics(
          button: canOpen,
          expanded: canOpen ? _open : null,
          hint: canOpen ? l10n.chatActivityShow : null,
          child: InkWell(
            borderRadius: BorderRadius.circular(10),
            onTap: canOpen ? () => setState(() => _open = !_open) : null,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 36),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (widget.live)
                    _Pulse(color: p.accent)
                  else
                    Icon(
                      Icons.auto_awesome_outlined,
                      size: 15,
                      color: p.textFaint,
                    ),
                  const SizedBox(width: DsSpacing.s),
                  Flexible(
                    child: Text(
                      _summary(l10n),
                      style: widget.live
                          ? label.copyWith(color: p.textMuted)
                          : label,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  if (canOpen) ...[
                    const SizedBox(width: 2),
                    AnimatedRotation(
                      turns: _open ? 0.25 : 0,
                      duration: const Duration(milliseconds: 180),
                      child: Icon(
                        Icons.chevron_right_rounded,
                        size: 18,
                        color: p.textFaint,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
        AnimatedSize(
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOutCubic,
          alignment: Alignment.topLeft,
          child: !_open
              ? const SizedBox(width: double.infinity)
              : Container(
                  width: double.infinity,
                  margin: const EdgeInsets.only(top: DsSpacing.xs, left: 7),
                  padding: const EdgeInsets.only(left: 15),
                  decoration: BoxDecoration(
                    border: Border(
                      left: BorderSide(color: p.border, width: 1.5),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      for (final i in items)
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 6),
                          child: switch (i) {
                            ThoughtItem() => _Thought(
                              item: i,
                              live: widget.live,
                            ),
                            ToolItem() => _Tool(item: i),
                          },
                        ),
                    ],
                  ),
                ),
        ),
      ],
    );
  }
}

class _Thought extends StatelessWidget {
  const _Thought({required this.item, required this.live});
  final ThoughtItem item;
  final bool live;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final p = DsPalette.of(context);
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          item.text,
          style: theme.textTheme.bodyMedium?.copyWith(
            color: p.textMuted,
            fontSize: 14,
            height: 1.5,
          ),
        ),
        if (!item.full && !live)
          Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Text(
              l10n.chatActivityPreview,
              style: theme.textTheme.labelSmall,
            ),
          ),
      ],
    );
  }
}

class _Tool extends StatelessWidget {
  const _Tool({required this.item});
  final ToolItem item;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final p = DsPalette.of(context);
    final theme = Theme.of(context);
    final name = readableTool(item.name);
    final (icon, color) = switch (item.state) {
      ToolState.done => (Icons.check_rounded, p.textFaint),
      ToolState.failed => (Icons.close_rounded, p.danger),
      ToolState.running => (null, p.accent),
    };
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 2),
          child: SizedBox.square(
            dimension: 16,
            child: icon == null
                ? Padding(
                    padding: const EdgeInsets.all(2),
                    child: CircularProgressIndicator(
                      strokeWidth: 1.6,
                      color: color,
                    ),
                  )
                : Icon(icon, size: 16, color: color),
          ),
        ),
        const SizedBox(width: DsSpacing.s),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text.rich(
                TextSpan(
                  children: [
                    TextSpan(
                      text: item.state == ToolState.running
                          ? l10n.toolLabelLive(item.name, name)
                          : l10n.toolLabel(item.name, name),
                    ),
                    if (item.state == ToolState.failed)
                      TextSpan(
                        text: ' · ${l10n.chatActivityFailed}',
                        style: TextStyle(color: p.danger),
                      ),
                  ],
                ),
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: p.text,
                  fontSize: 14,
                ),
              ),
              if (item.preview case final preview?)
                Padding(
                  padding: const EdgeInsets.only(top: 2),
                  child: Text(
                    preview,
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    style: DsTheme.mono(
                      context,
                      size: 12,
                    ).copyWith(color: p.textFaint),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

/// A small breathing dot: the bot is working.
class _Pulse extends StatefulWidget {
  const _Pulse({required this.color});
  final Color color;

  @override
  State<_Pulse> createState() => _PulseState();
}

class _PulseState extends State<_Pulse> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  )..repeat(reverse: true);

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: 15,
    child: Center(
      child: FadeTransition(
        opacity: Tween(begin: 0.35, end: 1.0).animate(_c),
        child: Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(
            color: widget.color,
            shape: BoxShape.circle,
          ),
        ),
      ),
    ),
  );
}
