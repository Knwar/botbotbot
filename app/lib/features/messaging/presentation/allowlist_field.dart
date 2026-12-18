import 'package:design_system/design_system.dart';
import 'package:material_ui/material_ui.dart';

import '../../../l10n/gen/app_localizations.dart';

/// An allowlist (user or chat IDs) as one chip per entry, with a field to
/// add more. Pasting "a, b, c" adds three.
class AllowlistField extends StatefulWidget {
  const AllowlistField({
    super.key,
    required this.entries,
    required this.onChanged,
    this.hintText,
    this.emptyText,
  });

  final List<String> entries;
  final ValueChanged<List<String>> onChanged;

  /// Replace the field's hint and the empty line (lists other than IDs).
  final String? hintText;
  final String? emptyText;

  @override
  State<AllowlistField> createState() => _AllowlistFieldState();
}

class _AllowlistFieldState extends State<AllowlistField> {
  final _add = TextEditingController();

  @override
  void dispose() {
    _add.dispose();
    super.dispose();
  }

  void _commit() {
    final fresh = [
      for (final v in _add.text.split(RegExp(r'[,\s]+')))
        if (v.trim().isNotEmpty && !widget.entries.contains(v.trim())) v.trim(),
    ];
    _add.clear();
    if (fresh.isNotEmpty) widget.onChanged([...widget.entries, ...fresh]);
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final p = DsPalette.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (widget.entries.isEmpty)
          Text(
            widget.emptyText ?? l10n.messagingAllowlistEmpty,
            style: TextStyle(fontSize: 14, color: p.textMuted),
          )
        else
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final e in widget.entries)
                InputChip(
                  key: ValueKey('allow-$e'),
                  label: Text(e, style: DsTheme.mono(context, size: 13)),
                  deleteButtonTooltipMessage: l10n.messagingAllowlistRemove(e),
                  onDeleted: () => widget.onChanged([
                    for (final x in widget.entries)
                      if (x != e) x,
                  ]),
                ),
            ],
          ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: TextField(
                key: const ValueKey('allow-add-field'),
                controller: _add,
                autocorrect: false,
                style: DsTheme.mono(context, size: 15),
                decoration: InputDecoration(
                  hintText: widget.hintText ?? l10n.messagingAllowlistAddHint,
                ),
                onChanged: (_) => setState(() {}),
                onSubmitted: (_) => _commit(),
              ),
            ),
            const SizedBox(width: 8),
            IconButton.filledTonal(
              key: const ValueKey('allow-add'),
              tooltip: l10n.messagingAllowlistAdd,
              onPressed: _add.text.trim().isEmpty ? null : _commit,
              icon: const Icon(Icons.add_rounded),
            ),
          ],
        ),
      ],
    );
  }
}
