import 'package:design_system/design_system.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../data/providers.dart';
import '../../../data/remote/companion_gateway.dart' show OfflineError;
import '../../../data/remote/providers.dart';
import '../../../data/db/app_database.dart';
import '../../../l10n/gen/app_localizations.dart';
import '../../shared/error_state_view.dart';
import 'run_card.dart';

/// A bot's tasks: the runs list with a RunCard each, and "Run as task".
/// Hidden behind `features.runs` from `/capabilities`.
class RunsScreen extends ConsumerWidget {
  const RunsScreen({super.key, required this.botId, this.sessionId});

  final String botId;

  /// The bot's main session, sent as `X-Hermes-Session-Id` (spec §8).
  final String? sessionId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    if (!ref.watch(serverFeatureProvider(ServerFeature.runs))) {
      return Scaffold(
        appBar: AppBar(title: Text(l10n.runsTitle)),
        body: DsStateView(
          icon: Icons.block,
          title: l10n.runsUnavailableTitle,
          message: l10n.runsUnavailableMessage,
        ),
      );
    }
    final runs = ref.watch(botRunsProvider(botId));
    final offline = ref.watch(capabilitiesProvider).error is OfflineError;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.runsTitle)),
      floatingActionButton: FloatingActionButton.extended(
        key: const ValueKey('run-start'),
        onPressed: () => _start(context, ref),
        icon: const Icon(Icons.play_arrow),
        label: Text(l10n.runsStart),
      ),
      body: Column(
        children: [
          if (offline)
            MaterialBanner(
              content: Text(l10n.runsOffline),
              actions: const [SizedBox.shrink()],
            ),
          Expanded(
            child: runs.when(
              loading: () => DsStateView.loading(title: l10n.runsLoading),
              error: (e, _) => ErrorStateView(
                error: e,
                title: l10n.runsErrorTitle,
                onRetry: () => ref.invalidate(botRunsProvider(botId)),
              ),
              data: (list) => list.isEmpty
                  ? DsStateView(
                      icon: Icons.task_alt,
                      title: l10n.runsEmptyTitle,
                      message: l10n.runsEmptyMessage,
                    )
                  : ListView(
                      children: [
                        for (final r in list)
                          _ConnectedRunCard(key: ValueKey(r.runId), run: r),
                      ],
                    ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _start(BuildContext context, WidgetRef ref) async {
    final input = await showDialog<String>(
      context: context,
      builder: (context) => const _StartTaskDialog(),
    );
    if (input == null || input.isEmpty) return;
    await ref
        .read(runsRepositoryProvider)
        .startTask(botId: botId, sessionId: sessionId, input: input);
  }
}

/// Owns its text controller, so it is disposed with the dialog's exit
/// animation and not before.
class _StartTaskDialog extends StatefulWidget {
  const _StartTaskDialog();

  @override
  State<_StartTaskDialog> createState() => _StartTaskDialogState();
}

class _StartTaskDialogState extends State<_StartTaskDialog> {
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return AlertDialog(
      title: Text(l10n.runsStart),
      content: TextField(
        key: const ValueKey('run-input'),
        controller: _controller,
        autofocus: true,
        minLines: 1,
        maxLines: 5,
        decoration: InputDecoration(hintText: l10n.runsStartHint),
      ),
      actions: [
        TextButton(
          key: const ValueKey('run-send'),
          onPressed: () => Navigator.pop(context, _controller.text.trim()),
          child: Text(l10n.runsStartSend),
        ),
      ],
    );
  }
}

class _ConnectedRunCard extends ConsumerWidget {
  const _ConnectedRunCard({super.key, required this.run});

  final Run run;

  @override
  Widget build(BuildContext context, WidgetRef ref) => RunCard(
    run: run,
    steps: ref.watch(runStepsProvider(run.runId)).value ?? const [],
    stopping:
        ref.watch(stoppingRunsProvider).value?.contains(run.runId) ?? false,
    busyQueued:
        ref.watch(busyRunIdsProvider).value?.contains(run.runId) ?? false,
    onStop: () => ref.read(runsRepositoryProvider).stop(run.runId),
  );
}
