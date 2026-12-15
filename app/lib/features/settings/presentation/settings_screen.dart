import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router.dart';
import '../../../core/flavor/flavor.dart';
import '../../../data/remote/providers.dart';
import '../../../core/push/push_provider.dart';
import '../../../l10n/gen/app_localizations.dart';

/// Settings. The server, the device list and revoke arrive with the settings
/// card; for now it shows which build this is and how push is delivered.
class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final flavor = ref.watch(flavorProvider);
    final push = ref.watch(pushProviderProvider);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.settingsTitle)),
      body: ListView(
        children: [
          ListTile(
            leading: const Icon(Icons.dns_outlined),
            title: Text(l10n.settingsServer),
            subtitle: Text(
              ref.watch(serverUrlProvider).value ?? l10n.settingsNoServer,
            ),
          ),
          ListTile(
            leading: const Icon(Icons.devices_outlined),
            title: Text(l10n.settingsDevices),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => context.push(Routes.devices),
          ),
          ListTile(
            leading: const Icon(Icons.info_outline),
            title: Text(l10n.settingsBuild),
            subtitle: Text(l10n.flavorName(flavor.name)),
          ),
          ListTile(
            leading: const Icon(Icons.notifications_outlined),
            title: Text(l10n.settingsPush),
            subtitle: Text(l10n.pushStatus(push.status.name)),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => context.push(Routes.pushSetup),
          ),
        ],
      ),
    );
  }
}
