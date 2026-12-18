import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../data/remote/management.dart';
import '../../../l10n/gen/app_localizations.dart';
import '../../bots/application/bots_providers.dart';
import '../../settings/presentation/control_widgets.dart';

/// Asks, then restarts the Hermes gateway (running turns finish first).
/// True when the restart was accepted.
Future<bool> confirmAndRestartGateway(
  BuildContext context,
  WidgetRef ref,
) async {
  final l10n = AppLocalizations.of(context);
  final ok = await confirmControlAction(
    context,
    title: l10n.controlRestartTitle,
    message: l10n.controlRestartMessage,
    confirmLabel: l10n.controlRestart,
  );
  if (!ok) return false;
  try {
    await manage(() => ref.read(apiClientProvider).restartGateway());
    ref.invalidate(machineProvider);
    if (context.mounted) showControlDone(context, l10n.controlRestarting);
    return true;
  } on Object catch (e) {
    if (context.mounted) showControlError(context, e);
    return false;
  }
}
