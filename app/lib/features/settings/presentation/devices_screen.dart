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

/// Devices: this phone's sign-in on the active Hermes machine, with
/// sign-out. Hermes keeps no list of phones (each signs in on its own).
class DevicesScreen extends ConsumerWidget {
  const DevicesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final hermes = ref.watch(activeHermesMachineProvider);
    if (hermes != null) return HermesSignInScreen(machine: hermes);
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.settingsDevices)),
      body: DsStateView.loading(title: l10n.stateLoading),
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
