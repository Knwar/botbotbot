import 'package:companion_api/companion_api.dart' as api;
import 'package:design_system/design_system.dart';
import 'package:flutter/services.dart' show Clipboard, ClipboardData;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../l10n/gen/app_localizations.dart';
import '../../settings/presentation/control_widgets.dart';
import '../../shared/error_state_view.dart';
import '../application/machine_providers.dart';

/// A Hermes log of the active machine (agent, errors or gateway): the last
/// lines, a search, and copy. Secrets are blanked out before they are shown.
class LogsScreen extends ConsumerStatefulWidget {
  const LogsScreen({super.key});

  @override
  ConsumerState<LogsScreen> createState() => _LogsScreenState();
}

class _LogsScreenState extends ConsumerState<LogsScreen> {
  static const _lineChoices = [100, 200, 500];

  final _search = TextEditingController();
  LogsQuery _query = (file: api.GetLogsFile.agent, lines: 200, search: '');

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void _set(LogsQuery q) => setState(() => _query = q);

  Future<void> _copy(List<String> lines) async {
    await Clipboard.setData(ClipboardData(text: lines.join('\n')));
    if (mounted) {
      showControlDone(context, AppLocalizations.of(context).controlLogsCopied);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final p = DsPalette.of(context);
    final logs = ref.watch(logsProvider(_query));
    final q = _query;
    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.controlLogs),
        actions: [
          IconButton(
            tooltip: l10n.controlLogsCopy,
            icon: const Icon(Icons.copy_rounded),
            onPressed: logs.value == null
                ? null
                : () => _copy(logs.value!.lines),
          ),
          IconButton(
            tooltip: l10n.controlLogsRefresh,
            icon: const Icon(Icons.refresh_rounded),
            onPressed: () => ref.invalidate(logsProvider(q)),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
            child: DsSegmented<api.GetLogsFile>(
              segments: [
                for (final f in api.GetLogsFile.values)
                  DsSegment(f, l10n.controlLogsFile(f.value)),
              ],
              selected: q.file,
              onChanged: (f) =>
                  _set((file: f, lines: q.lines, search: q.search)),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 8, 8),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _search,
                    textInputAction: TextInputAction.search,
                    decoration: InputDecoration(
                      hintText: l10n.controlLogsSearch,
                      prefixIcon: const Icon(Icons.search_rounded),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(DsRadius.field),
                        borderSide: BorderSide.none,
                      ),
                    ),
                    onSubmitted: (s) =>
                        _set((file: q.file, lines: q.lines, search: s.trim())),
                  ),
                ),
                PopupMenuButton<int>(
                  tooltip: l10n.controlLogsLinesTooltip,
                  initialValue: q.lines,
                  onSelected: (n) =>
                      _set((file: q.file, lines: n, search: q.search)),
                  itemBuilder: (context) => [
                    for (final n in _lineChoices)
                      PopupMenuItem(
                        value: n,
                        child: Text(l10n.controlLogsLines(n)),
                      ),
                  ],
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    child: Text(
                      l10n.controlLogsLines(q.lines),
                      style: TextStyle(fontSize: 13, color: p.textMuted),
                    ),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: switch (logs) {
              AsyncData(value: final l) when l.lines.isEmpty => DsStateView(
                icon: Icons.notes_rounded,
                title: l10n.controlLogsEmpty,
              ),
              AsyncData(value: final l) => Container(
                margin: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                decoration: BoxDecoration(
                  color: p.surface,
                  borderRadius: BorderRadius.circular(DsRadius.card),
                ),
                child: SelectionArea(
                  child: ListView.builder(
                    padding: const EdgeInsets.all(12),
                    itemCount: l.lines.length,
                    itemBuilder: (context, i) => Text(
                      l.lines[i],
                      style: DsTheme.mono(context, size: 12),
                    ),
                  ),
                ),
              ),
              AsyncError(:final error) => ErrorStateView(
                error: error,
                onRetry: () => ref.invalidate(logsProvider(q)),
              ),
              _ => DsStateView.loading(title: l10n.stateLoading),
            },
          ),
        ],
      ),
    );
  }
}
