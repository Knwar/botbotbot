import 'package:design_system/design_system.dart';
import 'package:material_ui/material_ui.dart';

import '../../../l10n/gen/app_localizations.dart';

/// Pairing with the companion (QR or URL + code). Built by the pairing card.
class PairingScreen extends StatelessWidget {
  const PairingScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.pairingTitle)),
      body: DsStateView(
        icon: Icons.qr_code_scanner,
        title: l10n.pairingComingSoon,
      ),
    );
  }
}
