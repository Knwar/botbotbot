import 'package:design_system/design_system.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../l10n/gen/app_localizations.dart';
import 'router.dart';

class NotFoundScreen extends StatelessWidget {
  const NotFoundScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(),
      body: DsStateView(
        icon: Icons.explore_off_outlined,
        title: l10n.notFoundTitle,
        actionLabel: l10n.notFoundHome,
        onAction: () => context.go(Routes.home),
      ),
    );
  }
}
