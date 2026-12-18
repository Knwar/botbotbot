import 'package:material_ui/material_ui.dart';

import 'theme.dart';
import 'tokens.dart';

/// A screen's big title (Chats, Activity, Settings), with an optional
/// widget at the end of the row.
class DsScreenTitle extends StatelessWidget {
  const DsScreenTitle(this.title, {super.key, this.trailing});

  final String title;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(DsSpacing.screen, 12, 16, 0),
    child: SizedBox(
      height: 44,
      child: Row(
        children: [
          Expanded(
            child: Semantics(
              header: true,
              child: Text(title, style: DsTheme.display(context)),
            ),
          ),
          ?trailing,
        ],
      ),
    ),
  );
}

/// A small upper-case section heading ("TASK THREADS · 3").
class DsSectionLabel extends StatelessWidget {
  const DsSectionLabel(this.text, {super.key, this.padding});

  final String text;
  final EdgeInsetsGeometry? padding;

  @override
  Widget build(BuildContext context) => Padding(
    padding: padding ?? const EdgeInsets.fromLTRB(4, 18, 4, 4),
    child: Semantics(
      header: true,
      child: Text(text.toUpperCase(), style: DsTheme.sectionLabel(context)),
    ),
  );
}

/// The on/off switch of the design: 48 × 28, accent when on.
class DsSwitch extends StatelessWidget {
  const DsSwitch({
    super.key,
    required this.value,
    required this.onChanged,
    required this.label,
  });

  final bool value;

  /// Null disables it.
  final ValueChanged<bool>? onChanged;

  /// What it turns on and off, for screen readers.
  final String label;

  @override
  Widget build(BuildContext context) {
    final p = DsPalette.of(context);
    final enabled = onChanged != null;
    return Semantics(
      toggled: value,
      enabled: enabled,
      label: label,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: enabled ? () => onChanged!(!value) : null,
        child: SizedBox(
          width: 56,
          height: 44,
          child: Center(
            child: Opacity(
              opacity: enabled ? 1 : 0.45,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 150),
                width: 48,
                height: 28,
                padding: const EdgeInsets.all(3),
                decoration: BoxDecoration(
                  color: value ? p.accent : p.borderStrong,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: AnimatedAlign(
                  duration: const Duration(milliseconds: 150),
                  alignment: value
                      ? Alignment.centerRight
                      : Alignment.centerLeft,
                  child: Container(
                    width: 22,
                    height: 22,
                    decoration: BoxDecoration(
                      color: value ? p.onAccent : p.text,
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// A filter pill (All · Running 2 · Needs you 1): filled when selected.
class DsFilterPill extends StatelessWidget {
  const DsFilterPill({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
    this.height = 34,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final double height;

  @override
  Widget build(BuildContext context) {
    final p = DsPalette.of(context);
    return Semantics(
      selected: selected,
      button: true,
      child: Material(
        color: selected ? p.text : const Color(0x00000000),
        shape: StadiumBorder(
          side: selected ? BorderSide.none : BorderSide(color: p.border),
        ),
        child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: onTap,
          child: Container(
            height: height,
            padding: const EdgeInsets.symmetric(horizontal: 14),
            alignment: Alignment.center,
            child: Text(
              label,
              style: TextStyle(
                fontFamily: DsFonts.sans,
                package: DsFonts.package,
                fontSize: 13,
                fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                color: selected ? p.background : p.text,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// A chip that is on or off (Tools it can use): accent outline when on.
class DsToggleChip extends StatelessWidget {
  const DsToggleChip({
    super.key,
    required this.label,
    required this.selected,
    required this.onChanged,
  });

  final String label;
  final bool selected;
  final ValueChanged<bool>? onChanged;

  @override
  Widget build(BuildContext context) {
    final p = DsPalette.of(context);
    return Semantics(
      toggled: selected,
      button: true,
      child: Material(
        color: selected ? p.accentSurface : const Color(0x00000000),
        shape: StadiumBorder(
          side: BorderSide(color: selected ? p.accent : p.border),
        ),
        child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: onChanged == null ? null : () => onChanged!(!selected),
          child: Container(
            constraints: const BoxConstraints(minHeight: 36),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            child: Text(
              label,
              style: TextStyle(
                fontFamily: DsFonts.sans,
                package: DsFonts.package,
                fontSize: 13,
                fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                color: selected ? p.accent : p.textMuted,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// One choice of a [DsSegmented].
class DsSegment<T> {
  const DsSegment(this.value, this.label, {this.icon});
  final T value;
  final String label;
  final IconData? icon;
}

/// Mutually exclusive choices on a track (Fresh · Clone a bot · Template).
class DsSegmented<T> extends StatelessWidget {
  const DsSegmented({
    super.key,
    required this.segments,
    required this.selected,
    required this.onChanged,
    this.height = 40,
    this.expand = true,
    this.mono = false,
  });

  final List<DsSegment<T>> segments;
  final T selected;
  final ValueChanged<T>? onChanged;
  final double height;

  /// Segments share the width; otherwise each is as wide as its label.
  final bool expand;

  /// Labels in the monospace face (profile names).
  final bool mono;

  @override
  Widget build(BuildContext context) {
    final p = DsPalette.of(context);
    Widget seg(DsSegment<T> s) {
      final on = s.value == selected;
      final style = mono
          ? DsTheme.mono(
              context,
              size: 13,
              weight: on ? FontWeight.w500 : FontWeight.w400,
            ).copyWith(color: on ? p.text : p.textMuted, height: 1)
          : TextStyle(
              fontFamily: DsFonts.sans,
              package: DsFonts.package,
              fontSize: 14,
              fontWeight: on ? FontWeight.w600 : FontWeight.w500,
              color: on ? p.text : p.textMuted,
            );
      final child = Semantics(
        selected: on,
        button: true,
        inMutuallyExclusiveGroup: true,
        child: Material(
          color: on ? p.border : const Color(0x00000000),
          borderRadius: BorderRadius.circular(height / 2 > 9 ? 9 : height / 2),
          child: InkWell(
            borderRadius: BorderRadius.circular(9),
            onTap: onChanged == null ? null : () => onChanged!(s.value),
            child: Container(
              height: height,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              alignment: Alignment.center,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (s.icon != null) ...[
                    Icon(s.icon, size: 15, color: style.color),
                    const SizedBox(width: 6),
                  ],
                  Flexible(
                    child: Text(
                      s.label,
                      style: style,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
      return expand ? Expanded(child: child) : child;
    }

    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: p.surface,
        borderRadius: BorderRadius.circular(DsRadius.field),
      ),
      child: Row(
        mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min,
        children: [for (final s in segments) seg(s)],
      ),
    );
  }
}

/// A settings-style row: label, value and a chevron, a hairline below.
class DsNavRow extends StatelessWidget {
  const DsNavRow({
    super.key,
    required this.label,
    this.value,
    this.onTap,
    this.monoLabel = false,
    this.monoValue = false,
    this.divider = true,
    this.valueColor,
    this.leading,
    this.trailing,
  });

  final String label;
  final String? value;
  final VoidCallback? onTap;
  final bool monoLabel;
  final bool monoValue;
  final bool divider;
  final Color? valueColor;
  final Widget? leading;

  /// Replaces the chevron.
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final p = DsPalette.of(context);
    final theme = Theme.of(context);
    return InkWell(
      onTap: onTap,
      child: Container(
        constraints: const BoxConstraints(minHeight: 50),
        padding: const EdgeInsets.symmetric(horizontal: 4),
        decoration: BoxDecoration(
          border: divider ? Border(bottom: BorderSide(color: p.divider)) : null,
        ),
        child: Row(
          children: [
            if (leading != null) ...[leading!, const SizedBox(width: 12)],
            Expanded(
              child: Text(
                label,
                style: monoLabel
                    ? DsTheme.mono(context, size: 14)
                    : theme.textTheme.bodyMedium?.copyWith(fontSize: 15),
              ),
            ),
            if (value != null) ...[
              const SizedBox(width: 10),
              Flexible(
                child: Text(
                  value!,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.end,
                  style: monoValue
                      ? DsTheme.mono(
                          context,
                          size: 13,
                        ).copyWith(color: valueColor ?? p.textMuted)
                      : theme.textTheme.bodyMedium?.copyWith(
                          fontSize: 14,
                          color: valueColor ?? p.textMuted,
                        ),
                ),
              ),
            ],
            const SizedBox(width: 6),
            trailing ??
                (onTap == null
                    ? const SizedBox.shrink()
                    : Icon(
                        Icons.chevron_right_rounded,
                        size: 20,
                        color: p.textMuted,
                      )),
          ],
        ),
      ),
    );
  }
}

/// A number over a label (3 Tasks · 6 Threads · 42 Memories).
class DsStatTile extends StatelessWidget {
  const DsStatTile({
    super.key,
    required this.value,
    required this.label,
    this.onTap,
  });

  final String value;
  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final p = DsPalette.of(context);
    return Material(
      color: p.surface,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 12),
          child: Column(
            children: [
              Text(
                value,
                style: DsTheme.display(
                  context,
                  size: 20,
                  weight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                label,
                style: TextStyle(
                  fontFamily: DsFonts.sans,
                  package: DsFonts.package,
                  fontSize: 12,
                  color: p.textMuted,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The tone of a status: what colour a dot, tag or card takes.
enum DsTone { neutral, accent, ok, warn, danger }

Color dsToneColor(DsPaletteData p, DsTone tone) => switch (tone) {
  DsTone.neutral => p.textMuted,
  DsTone.accent => p.accent,
  DsTone.ok => p.ok,
  DsTone.warn => p.warn,
  DsTone.danger => p.danger,
};

/// A small round status light (online, running).
class DsStatusDot extends StatelessWidget {
  const DsStatusDot({super.key, this.tone = DsTone.ok, this.size = 8});
  final DsTone tone;
  final double size;

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(
      color: dsToneColor(DsPalette.of(context), tone),
      shape: BoxShape.circle,
    ),
  );
}

/// An unread count on accent (the "1" next to a chat).
class DsCountBadge extends StatelessWidget {
  const DsCountBadge(this.count, {super.key});
  final int count;

  @override
  Widget build(BuildContext context) {
    final p = DsPalette.of(context);
    return Container(
      constraints: const BoxConstraints(minWidth: 20),
      height: 20,
      padding: const EdgeInsets.symmetric(horizontal: 6),
      decoration: BoxDecoration(
        color: p.accent,
        borderRadius: BorderRadius.circular(10),
      ),
      alignment: Alignment.center,
      child: Text(
        count > 99 ? '99+' : '$count',
        style: TextStyle(
          fontFamily: DsFonts.sans,
          package: DsFonts.package,
          fontSize: 12,
          fontWeight: FontWeight.w700,
          color: p.onAccent,
        ),
      ),
    );
  }
}

/// An outlined tag ("Needs you"), or filled with a dot ("Running a task").
class DsTag extends StatelessWidget {
  const DsTag(
    this.label, {
    super.key,
    this.tone = DsTone.warn,
    this.filled = false,
    this.trailing,
  });

  final String label;
  final DsTone tone;
  final bool filled;

  /// More text after the label (a machine name in mono).
  final InlineSpan? trailing;

  @override
  Widget build(BuildContext context) {
    final p = DsPalette.of(context);
    final c = dsToneColor(p, tone);
    final fill = switch (tone) {
      DsTone.ok => p.okSurface,
      DsTone.warn => p.warnSurface,
      DsTone.danger => p.dangerSurface,
      DsTone.accent => p.accentSurface,
      DsTone.neutral => p.surfaceRaised,
    };
    final style = TextStyle(
      fontFamily: DsFonts.sans,
      package: DsFonts.package,
      fontSize: 12,
      fontWeight: FontWeight.w600,
      color: c,
    );
    return Container(
      height: filled ? 28 : 20,
      padding: EdgeInsets.symmetric(horizontal: filled ? 12 : 8),
      decoration: BoxDecoration(
        color: filled ? fill : null,
        border: filled ? null : Border.all(color: c),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (filled) ...[
            DsStatusDot(tone: tone, size: 7),
            const SizedBox(width: 6),
          ],
          Flexible(
            child: Text.rich(
              TextSpan(text: label, children: [?trailing]),
              style: style,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}

/// A bordered card with an optional tone and an upper-case header line
/// (TASK CREATED, NEEDS YOUR OK · RUN IN SANDBOX).
class DsCard extends StatelessWidget {
  const DsCard({
    super.key,
    required this.child,
    this.tone = DsTone.neutral,
    this.header,
    this.headerIcon,
    this.padding = const EdgeInsets.all(14),
    this.onTap,
  });

  final Widget child;
  final DsTone tone;
  final String? header;
  final IconData? headerIcon;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final p = DsPalette.of(context);
    final (bg, border, headerColor) = switch (tone) {
      DsTone.warn => (p.warnSurface, p.warnBorder, p.warn),
      DsTone.danger => (p.dangerSurface, p.dangerBorder, p.danger),
      DsTone.ok => (p.okSurface, p.border, p.ok),
      DsTone.accent => (p.accentSurface, p.accent, p.accent),
      DsTone.neutral => (p.chrome, p.border, p.textMuted),
    };
    final content = Padding(
      padding: padding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          if (header != null) ...[
            Row(
              children: [
                if (headerIcon != null) ...[
                  Icon(headerIcon, size: 14, color: headerColor),
                  const SizedBox(width: 8),
                ],
                Expanded(
                  child: Text(
                    header!.toUpperCase(),
                    style: DsTheme.sectionLabel(context)
                        .copyWith(color: headerColor),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
          ],
          child,
        ],
      ),
    );
    return Material(
      color: bg,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(DsRadius.card),
        side: BorderSide(color: border),
      ),
      clipBehavior: Clip.antiAlias,
      child: onTap == null ? content : InkWell(onTap: onTap, child: content),
    );
  }
}

/// A tinted square holding an icon (the machine tile on Settings).
class DsIconTile extends StatelessWidget {
  const DsIconTile({
    super.key,
    required this.icon,
    this.tone = DsTone.ok,
    this.size = 44,
  });

  final IconData icon;
  final DsTone tone;
  final double size;

  @override
  Widget build(BuildContext context) {
    final p = DsPalette.of(context);
    final bg = switch (tone) {
      DsTone.ok => p.okSurface,
      DsTone.warn => p.warnSurface,
      DsTone.danger => p.dangerSurface,
      DsTone.accent => p.accentSurface,
      DsTone.neutral => p.surfaceRaised,
    };
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(DsRadius.field),
      ),
      child: Icon(icon, size: size / 2, color: dsToneColor(p, tone)),
    );
  }
}

/// A thin progress bar (Running · step 4 of 9). Null [value] runs on.
class DsProgressBar extends StatelessWidget {
  const DsProgressBar({super.key, this.value, this.tone = DsTone.ok});
  final double? value;
  final DsTone tone;

  @override
  Widget build(BuildContext context) {
    final p = DsPalette.of(context);
    return ClipRRect(
      borderRadius: BorderRadius.circular(2),
      child: LinearProgressIndicator(
        value: value,
        minHeight: 4,
        color: dsToneColor(p, tone),
        backgroundColor: p.surfaceRaised,
      ),
    );
  }
}
