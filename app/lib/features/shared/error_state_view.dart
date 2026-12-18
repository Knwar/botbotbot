import 'package:design_system/design_system.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/remote/companion_gateway.dart'
    show OfflineError, RejectedError;
import '../../data/remote/management.dart' show isManagementNotSetUp;
import '../../l10n/gen/app_localizations.dart';

/// The error state of any screen: "you're offline" for a lost connection,
/// "management is off" when the machine has no Hermes management, and a
/// generic "something went wrong" for everything else, each with a retry.
/// Raw exceptions are never shown (spec §8); a server refusal's `detail`
/// (written for people) is. [title] only replaces the generic heading.
class ErrorStateView extends StatelessWidget {
  const ErrorStateView({
    super.key,
    required this.error,
    required this.onRetry,
    this.title,
  });

  final Object error;
  final VoidCallback onRetry;
  final String? title;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    if (error is OfflineError) {
      return DsStateView(
        icon: Icons.cloud_off,
        title: l10n.stateOfflineTitle,
        message: l10n.stateOfflineMessage,
        actionLabel: l10n.stateRetry,
        onAction: onRetry,
      );
    }
    if (isManagementNotSetUp(error)) {
      return DsStateView(
        icon: Icons.settings_suggest_outlined,
        title: l10n.stateManagementOffTitle,
        message: l10n.stateManagementOffMessage,
        actionLabel: l10n.stateRetry,
        onAction: onRetry,
      );
    }
    final e = error;
    return DsStateView(
      icon: Icons.error_outline,
      title: title ?? l10n.stateErrorTitle,
      message: e is RejectedError ? e.detail : null,
      actionLabel: l10n.stateRetry,
      onAction: onRetry,
    );
  }
}
