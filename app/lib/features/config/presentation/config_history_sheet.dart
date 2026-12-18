import 'package:companion_api/companion_api.dart' as api;
import 'package:design_system/design_system.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../l10n/gen/app_localizations.dart';
import '../../shared/error_state_view.dart';
import '../application/config_providers.dart';

/// Earlier versions of [botId]'s config.yaml (kept before each save from
/// the app). Returns the text of the one to restore into the editor.
Future<String?> showConfigHistory(
  BuildContext context, {
  required String botId,
}) => showModalBottomSheet<String>(
  context: context,
  showDragHandle: true,
  isScrollControlled: true,
  builder: (context) => _HistorySheet(botId: botId),
);

class _HistorySheet extends ConsumerStatefulWidget {
  const _HistorySheet({required this.botId});
  final String botId;

  @override
  ConsumerState<_HistorySheet> createState() => _HistorySheetState();
}

class _HistorySheetState extends ConsumerState<_HistorySheet> {
  /// The revision open, or null for the list.
  int? _open;

  String _when(BuildContext context, DateTime at) {
    final local = at.toLocal();
    final m = MaterialLocalizations.of(context);
    return '${m.formatMediumDate(local)} · '
        '${m.formatTimeOfDay(TimeOfDay.fromDateTime(local))}';
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final open = _open;
    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.75,
      maxChildSize: 0.95,
      builder: (context, scroll) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(8, 0, 16, 8),
            child: Row(
              children: [
                if (open != null)
                  IconButton(
                    tooltip: l10n.controlBack,
                    icon: const Icon(Icons.arrow_back_rounded),
                    onPressed: () => setState(() => _open = null),
                  )
                else
                  const SizedBox(width: 8),
                Text(
                  l10n.controlConfigHistory,
                  style: DsTheme.display(
                    context,
                    size: 20,
                    weight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: open == null
                ? _list(context, scroll)
                : _revision(context, scroll, open),
          ),
        ],
      ),
    );
  }

  Widget _list(BuildContext context, ScrollController scroll) {
    final l10n = AppLocalizations.of(context);
    final revisions = ref.watch(configRevisionsProvider(widget.botId));
    return switch (revisions) {
      AsyncData(value: final list) when list.isEmpty => DsStateView(
        icon: Icons.history_rounded,
        title: l10n.controlConfigHistoryEmpty,
        message: l10n.controlConfigHistoryEmptyMessage,
      ),
      AsyncData(value: final list) => ListView(
        controller: scroll,
        children: [
          for (final r in list)
            ListTile(
              key: ValueKey('revision-${r.id}'),
              title: Text(_when(context, r.savedAt)),
              subtitle: Text(l10n.controlConfigRevisionSize(r.size)),
              trailing: const Icon(Icons.chevron_right_rounded),
              onTap: () => setState(() => _open = r.id),
            ),
        ],
      ),
      AsyncError(:final error) => ErrorStateView(
        error: error,
        onRetry: () => ref.invalidate(configRevisionsProvider(widget.botId)),
      ),
      _ => DsStateView.loading(title: l10n.stateLoading),
    };
  }

  Widget _revision(BuildContext context, ScrollController scroll, int id) {
    final l10n = AppLocalizations.of(context);
    final p = DsPalette.of(context);
    final revision = ref.watch(configRevisionProvider(id));
    return switch (revision) {
      AsyncData(value: final api.ConfigRevision r) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Text(
              _when(context, r.savedAt),
              style: TextStyle(fontSize: 13, color: p.textMuted),
            ),
          ),
          Expanded(
            child: Container(
              margin: const EdgeInsets.all(16),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: p.surface,
                borderRadius: BorderRadius.circular(14),
              ),
              child: SingleChildScrollView(
                controller: scroll,
                child: SelectableText(
                  r.yaml,
                  style: DsTheme.mono(context, size: 12),
                ),
              ),
            ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
              child: FilledButton(
                onPressed: () => Navigator.pop(context, r.yaml),
                child: Text(l10n.controlConfigRestore),
              ),
            ),
          ),
        ],
      ),
      AsyncError(:final error) => ErrorStateView(
        error: error,
        onRetry: () => ref.invalidate(configRevisionProvider(id)),
      ),
      _ => DsStateView.loading(title: l10n.stateLoading),
    };
  }
}
