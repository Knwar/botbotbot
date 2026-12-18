import 'package:companion_api/companion_api.dart' as api;
import 'package:design_system/design_system.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../data/remote/management.dart';
import '../../../l10n/gen/app_localizations.dart';
import '../../settings/presentation/control_widgets.dart';
import '../../shared/error_state_view.dart';
import '../application/capabilities_providers.dart';

/// Opens [HubSheet]; skills install for [botId], or for every bot.
Future<void> showHubSheet(BuildContext context, {String? botId}) =>
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (context) => HubSheet(botId: botId),
    );

/// The skills hub: featured skills, a search, and install (in the
/// background on the machine; the list of skills shows it when done).
class HubSheet extends ConsumerStatefulWidget {
  const HubSheet({super.key, this.botId});

  final String? botId;

  @override
  ConsumerState<HubSheet> createState() => _HubSheetState();
}

class _HubSheetState extends ConsumerState<HubSheet> {
  String _query = '';
  final _started = <String>{};

  Future<void> _install(api.HubSkill s) async {
    final l10n = AppLocalizations.of(context);
    setState(() => _started.add(s.identifier));
    try {
      final botId = widget.botId;
      await manage(
        () => ref
            .read(apiClientProvider)
            .installHubSkill(
              body: api.HubInstall(
                identifier: s.identifier,
                bots: botId == null ? null : [botId],
              ),
            ),
      );
      if (mounted) showControlDone(context, l10n.controlHubInstalling(s.name));
    } on Object catch (e) {
      if (!mounted) return;
      setState(() => _started.remove(s.identifier));
      showControlError(context, e);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final p = DsPalette.of(context);
    final results = ref.watch(hubSearchProvider(_query));
    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.85,
      maxChildSize: 0.95,
      builder: (context, scroll) => Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
              child: Text(
                l10n.controlHubTitle,
                style: DsTheme.display(
                  context,
                  size: 20,
                  weight: FontWeight.w600,
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
              child: TextField(
                textInputAction: TextInputAction.search,
                decoration: InputDecoration(
                  hintText: l10n.controlHubSearch,
                  prefixIcon: const Icon(Icons.search_rounded),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(DsRadius.field),
                    borderSide: BorderSide.none,
                  ),
                ),
                onSubmitted: (q) => setState(() => _query = q.trim()),
              ),
            ),
            Expanded(
              child: switch (results) {
                AsyncData(value: final list) when list.isEmpty => DsStateView(
                  icon: Icons.search_off_rounded,
                  title: l10n.controlCapNoMatch,
                ),
                AsyncData(value: final list) => ListView(
                  controller: scroll,
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
                  children: [
                    for (final (i, s) in list.indexed)
                      ControlRow(
                        key: ValueKey('hub-${s.identifier}'),
                        title: s.name,
                        monoTitle: true,
                        subtitle: [
                          s.description,
                          ?s.trustLevel,
                        ].where((x) => x.isNotEmpty).join(' · '),
                        divider: i < list.length - 1,
                        trailing: _started.contains(s.identifier)
                            ? Icon(Icons.check_rounded, color: p.ok)
                            : ControlPillButton(
                                label: l10n.controlHubInstall,
                                onPressed: () => _install(s),
                              ),
                      ),
                  ],
                ),
                AsyncError(:final error) => ErrorStateView(
                  error: error,
                  onRetry: () => ref.invalidate(hubSearchProvider(_query)),
                ),
                _ => DsStateView.loading(title: l10n.stateLoading),
              },
            ),
          ],
        ),
      ),
    );
  }
}
