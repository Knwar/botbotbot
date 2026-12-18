import 'package:design_system/design_system.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router.dart';
import '../../../data/remote/providers.dart';
import '../../../l10n/gen/app_localizations.dart';

/// The screen [child], unless the Hermes behind the server lacks [feature]
/// (an older Hermes, or one the server is not signed in to): then a screen
/// that says what is missing and why, with a way to Your Hermes. [child] is
/// not built then, so it asks the server nothing.
class HermesFeatureGate extends ConsumerWidget {
  const HermesFeatureGate({
    super.key,
    required this.feature,
    required this.child,
  });

  /// The feature's id in `features.hermes` (`library`, `usage`, ...).
  final String feature;
  final Widget child;

  IconData get _icon => switch (feature) {
    'library' => Icons.photo_library_outlined,
    'usage' => Icons.insights_outlined,
    'webhooks' => Icons.webhook_outlined,
    'messaging' => Icons.forum_outlined,
    _ => Icons.extension_outlined,
  };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    // Not known yet (the first open after a start): wait, rather than ask a
    // Hermes that may not have it. Unreachable: the screen says so itself.
    final caps = ref.watch(capabilitiesProvider);
    if (!caps.hasValue && caps.isLoading) {
      return Scaffold(
        appBar: AppBar(),
        body: DsStateView.loading(title: l10n.stateLoading),
      );
    }
    final off = ref.watch(hermesFeatureOffProvider(feature));
    if (off == null) return child;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.hermesFeatureName(feature))),
      body: DsStateView(
        key: ValueKey('feature-off-$feature'),
        icon: _icon,
        title: l10n.hermesFeatureName(feature),
        message: off.isEmpty
            ? l10n.hermesFeatureOffShort
            : l10n.hermesUnavailableHere(off),
        actionLabel: l10n.hermesTitle,
        onAction: () => context.push(Routes.yourHermes),
      ),
    );
  }
}
