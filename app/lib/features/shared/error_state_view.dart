import 'package:design_system/design_system.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/remote/companion_gateway.dart' show OfflineError;
import '../../l10n/gen/app_localizations.dart';

/// The error state of any screen: "you're offline" for a lost connection and
/// a generic "something went wrong" for everything else, each with a retry.
/// The error itself is never shown (spec §8: the UI never sees raw
/// exceptions); [title] only replaces the generic heading.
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
    return DsStateView(
      icon: Icons.error_outline,
      title: title ?? l10n.stateErrorTitle,
      actionLabel: l10n.stateRetry,
      onAction: onRetry,
    );
  }
}
