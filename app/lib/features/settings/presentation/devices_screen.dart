import 'package:companion_api/companion_api.dart' show Device;
import 'package:design_system/design_system.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/auth/device_session.dart';
import '../../../data/remote/companion_gateway.dart' show OfflineError;
import '../../../data/remote/providers.dart';
import '../../../l10n/gen/app_localizations.dart';

/// `GET /devices`, newest state from the server each time it opens.
final devicesProvider = FutureProvider.autoDispose<List<Device>>(
  (ref) => ref.watch(deviceDirectoryProvider).listDevices(),
);

/// The phones paired with the server, with revoke (spec §8 "settings").
/// Revoking this phone signs it out and goes back to pairing.
class DevicesScreen extends ConsumerWidget {
  const DevicesScreen({super.key});

  Future<void> _revoke(
    BuildContext context,
    WidgetRef ref,
    Device device, {
    required bool self,
  }) async {
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.devicesRevokeTitle(device.name)),
        content: Text(
          self ? l10n.devicesRevokeSelfMessage : l10n.devicesRevokeMessage,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(l10n.devicesCancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(l10n.devicesRevoke),
          ),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await ref.read(deviceDirectoryProvider).revokeDevice(device.id);
      if (self) {
        // The router sends the app to pairing.
        await ref.read(deviceSessionProvider).authLost(revoked: true);
      } else {
        ref.invalidate(devicesProvider);
      }
    } on Object {
      messenger.showSnackBar(SnackBar(content: Text(l10n.devicesRevokeFailed)));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final devices = ref.watch(devicesProvider);
    final selfId = ref.watch(deviceIdProvider).value;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.settingsDevices)),
      body: devices.when(
        loading: () => DsStateView.loading(title: l10n.stateLoading),
        error: (e, _) => e is OfflineError
            ? DsStateView(
                icon: Icons.cloud_off,
                title: l10n.stateOfflineTitle,
                message: l10n.stateOfflineMessage,
                actionLabel: l10n.stateRetry,
                onAction: () => ref.invalidate(devicesProvider),
              )
            : DsStateView(
                icon: Icons.error_outline,
                title: l10n.stateErrorTitle,
                actionLabel: l10n.stateRetry,
                onAction: () => ref.invalidate(devicesProvider),
              ),
        data: (list) => list.isEmpty
            ? DsStateView(
                icon: Icons.devices,
                title: l10n.devicesEmptyTitle,
                message: l10n.devicesEmptyMessage,
              )
            : RefreshIndicator(
                onRefresh: () => ref.refresh(devicesProvider.future),
                child: ListView(
                  children: [
                    for (final d in list)
                      _DeviceTile(
                        device: d,
                        self: d.id == selfId,
                        onRevoke: () =>
                            _revoke(context, ref, d, self: d.id == selfId),
                      ),
                  ],
                ),
              ),
      ),
    );
  }
}

class _DeviceTile extends StatelessWidget {
  const _DeviceTile({
    required this.device,
    required this.self,
    required this.onRevoke,
  });

  final Device device;
  final bool self;
  final VoidCallback onRevoke;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final revoked = device.revokedAt != null;
    final seen = device.lastSeenAt == null
        ? l10n.devicesNeverSeen
        : l10n.devicesLastSeen(device.lastSeenAt!.toLocal());
    return ListTile(
      key: ValueKey('device-${device.id}'),
      leading: Icon(
        device.platform == 'ios' ? Icons.phone_iphone : Icons.phone_android,
      ),
      title: Text(
        self ? '${device.name} (${l10n.devicesThisPhone})' : device.name,
      ),
      subtitle: Text(l10n.devicesDeviceLine(device.platform, seen)),
      trailing: revoked
          ? Text(l10n.devicesRevoked)
          : TextButton(onPressed: onRevoke, child: Text(l10n.devicesRevoke)),
    );
  }
}
