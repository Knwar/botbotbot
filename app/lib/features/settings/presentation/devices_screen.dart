import 'package:companion_api/companion_api.dart' show Device;
import 'package:design_system/design_system.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/auth/device_session.dart';
import '../../../core/push/push_providers.dart';
import '../../../data/remote/providers.dart';
import '../../../hermes/auth/hermes_credential.dart';
import '../../../hermes/hermes_machine.dart';
import '../../../hermes/push/push_registrar.dart';
import '../../../l10n/gen/app_localizations.dart';
import '../../shared/error_state_view.dart';

/// `GET /devices`, newest state from the server each time it opens.
final devicesProvider = FutureProvider.autoDispose<List<Device>>(
  (ref) => ref.watch(deviceDirectoryProvider).listDevices(),
);

/// The phones paired with the server, with revoke (spec §8 "settings").
/// Revoking this phone signs it out and goes back to pairing.
///
/// A Hermes machine keeps no list of phones (each signs in on its own), so
/// there it shows this phone's sign-in, with sign-out
/// ([HermesSignInScreen]).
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
    final hermes = ref.watch(activeHermesMachineProvider);
    if (hermes != null) return HermesSignInScreen(machine: hermes);
    final l10n = AppLocalizations.of(context);
    final devices = ref.watch(devicesProvider);
    final selfId = ref.watch(deviceIdProvider).value;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.settingsDevices)),
      body: devices.when(
        loading: () => DsStateView.loading(title: l10n.stateLoading),
        error: (e, _) => ErrorStateView(
          error: e,
          onRetry: () => ref.invalidate(devicesProvider),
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

/// This phone's sign-in on a Hermes machine, and how many of its bots send
/// it notifications.
final hermesSignInProvider = FutureProvider.autoDispose
    .family<({HermesCredential? credential, int pushBots}), HermesMachine>((
      ref,
      machine,
    ) async {
      final pairings = await ref
          .watch(pushPairingStoreProvider)
          .of(machine.address);
      return (
        credential: await machine.credentials.read(),
        pushBots: pairings.where((p) => p.endpoint != null).length,
      );
    });

/// The devices screen on a Hermes machine: this phone only, with sign-out.
class HermesSignInScreen extends ConsumerWidget {
  const HermesSignInScreen({super.key, required this.machine});

  final HermesMachine machine;

  Future<void> _signOut(BuildContext context, WidgetRef ref) async {
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.devicesHermesSignOutTitle),
        content: Text(l10n.devicesHermesSignOutMessage),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(l10n.devicesCancel),
          ),
          FilledButton(
            key: const ValueKey('hermes-sign-out-confirm'),
            onPressed: () => Navigator.pop(context, true),
            child: Text(l10n.devicesHermesSignOut),
          ),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await PushRegistrar(
        machine.context,
        store: ref.read(pushPairingStoreProvider),
      ).unregister().catchError((Object _) {});
      await machine.signOut();
      // The router sends the app back to sign-in for this machine.
      await ref.read(deviceSessionProvider).authLost(server: machine.address);
    } on Object {
      messenger.showSnackBar(
        SnackBar(content: Text(l10n.devicesHermesSignOutFailed)),
      );
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final state = ref.watch(hermesSignInProvider(machine));
    return Scaffold(
      appBar: AppBar(title: Text(l10n.settingsDevices)),
      body: state.when(
        loading: () => DsStateView.loading(title: l10n.stateLoading),
        error: (e, _) => ErrorStateView(
          error: e,
          onRetry: () => ref.invalidate(hermesSignInProvider(machine)),
        ),
        data: (s) {
          final c = s.credential;
          final how = switch (c?.kind) {
            HermesSignInKind.browser => l10n.devicesHermesBrowser,
            HermesSignInKind.token => l10n.devicesHermesToken,
            _ => l10n.devicesHermesPassword,
          };
          final user = c?.userId;
          return ListView(
            padding: const EdgeInsets.symmetric(vertical: DsSpacing.s),
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  DsSpacing.screen,
                  DsSpacing.s,
                  DsSpacing.screen,
                  DsSpacing.m,
                ),
                child: Text(l10n.devicesHermesIntro),
              ),
              ListTile(
                key: const ValueKey('hermes-this-phone'),
                leading: const Icon(Icons.phone_android),
                title: Text(l10n.devicesThisPhone),
                subtitle: Text(
                  [
                    how,
                    if (user != null && user.isNotEmpty)
                      l10n.devicesHermesUser(user),
                    l10n.devicesHermesNotifications(s.pushBots),
                  ].join('\n'),
                ),
                isThreeLine: true,
                trailing: TextButton(
                  key: const ValueKey('hermes-sign-out'),
                  onPressed: c == null ? null : () => _signOut(context, ref),
                  child: Text(l10n.devicesHermesSignOut),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  DsSpacing.screen,
                  DsSpacing.m,
                  DsSpacing.screen,
                  DsSpacing.s,
                ),
                child: Text(
                  l10n.devicesHermesOtherPhones,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
