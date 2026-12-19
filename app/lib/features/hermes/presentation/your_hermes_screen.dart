import 'package:companion_api/companion_api.dart' as api;
import 'package:design_system/design_system.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../data/remote/management.dart';
import '../../../data/remote/providers.dart';
import '../../../l10n/gen/app_localizations.dart';
import '../../bots/application/bots_providers.dart';
import '../../settings/presentation/control_widgets.dart';
import '../../shared/error_state_view.dart';
import '../application/hermes_providers.dart';

/// Your Hermes: the active Hermes machine, each requirement with what to do
/// when it is missing, the features it has, its bots, this phone's sign-in,
/// and the setting changes the app makes only when the user confirms.
class YourHermesScreen extends ConsumerStatefulWidget {
  const YourHermesScreen({super.key});

  @override
  ConsumerState<YourHermesScreen> createState() => _YourHermesScreenState();
}

class _YourHermesScreenState extends ConsumerState<YourHermesScreen> {
  bool _busy = false;

  /// Everything that depends on which bots and features Hermes has.
  void _refreshAll() {
    ref
      ..invalidate(hermesConnectionProvider)
      ..invalidate(allBotsProvider)
      ..invalidate(capabilitiesProvider);
  }

  /// Runs a change; true when it went through (a failure is shown).
  Future<bool> _run(Future<void> Function() call, {String? done}) async {
    setState(() => _busy = true);
    try {
      await manage(call);
      _refreshAll();
      if (mounted && done != null) showControlDone(context, done);
      return true;
    } on Object catch (e) {
      if (mounted) showControlError(context, e);
      return false;
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _signOut() async {
    final l10n = AppLocalizations.of(context);
    final ok = await confirmControlAction(
      context,
      title: l10n.hermesSignOutTitle,
      message: l10n.hermesSignOutMessage,
      confirmLabel: l10n.hermesSignOut,
    );
    if (!ok) return;
    await _run(ref.read(apiClientProvider).signOutOfHermes);
  }

  Future<void> _fix(api.FixHermesFix fix) async {
    final l10n = AppLocalizations.of(context);
    final (title, message, confirm) = switch (fix) {
      api.FixHermesFix.approvals => (
        l10n.hermesFixApprovalsTitle,
        l10n.hermesFixApprovalsMessage,
        l10n.hermesFixConfirm,
      ),
      api.FixHermesFix.multiplex => (
        l10n.hermesFixMultiplexTitle,
        l10n.hermesFixMultiplexMessage,
        l10n.hermesFixRestartConfirm,
      ),
    };
    final ok = await confirmControlAction(
      context,
      title: title,
      message: message,
      confirmLabel: confirm,
    );
    if (!ok || !mounted) return;
    var restarting = false;
    final done = await _run(() async {
      final r = await ref
          .read(apiClientProvider)
          .fixHermes(fix: fix, body: const api.FixHermesRequest(confirm: true));
      restarting = r.restarting;
    });
    if (done && mounted) {
      showControlDone(
        context,
        restarting ? l10n.hermesFixRestarting : l10n.hermesFixDone,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final connection = ref.watch(hermesConnectionProvider);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.hermesTitle)),
      body: switch (connection) {
        AsyncValue(value: final c?) => RefreshIndicator(
          onRefresh: () => ref
              .refresh(hermesConnectionProvider.future)
              .then<void>((_) {}, onError: (_) {}),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, DsSpacing.l),
            children: _rows(context, c),
          ),
        ),
        AsyncValue(:final error?) => ErrorStateView(
          error: error,
          onRetry: () => ref.invalidate(hermesConnectionProvider),
        ),
        _ => DsStateView.loading(title: l10n.stateLoading),
      },
    );
  }

  List<Widget> _rows(BuildContext context, api.HermesConnection c) {
    final l10n = AppLocalizations.of(context);
    final p = DsPalette.of(context);
    final remote = c.mode == api.HermesConnectionMode.remote;
    final signIn = c.signIn;
    final signedIn = signIn == null || signIn.signedIn;
    return [
      Text(
        remote ? l10n.hermesModeRemote : l10n.hermesModeBundled,
        style: TextStyle(fontSize: 14, height: 1.45, color: p.textMuted),
      ),
      DsSectionLabel(l10n.hermesAddressesSection),
      DsNavRow(
        label: l10n.hermesWebAccess,
        value: c.webUrl ?? l10n.hermesNotKnown,
        monoValue: c.webUrl != null,
      ),
      DsNavRow(label: l10n.hermesApiServer, value: c.apiUrl, monoValue: true),
      DsNavRow(
        label: l10n.hermesVersion,
        value: c.version == null
            ? l10n.hermesNotKnown
            : l10n.hermesVersionValue(
                c.version!,
                c.versionStanding?.value ?? 'unknown',
              ),
        divider: false,
      ),
      if (signIn != null) ...[
        DsSectionLabel(l10n.hermesSignInSection),
        _signInSection(context, signIn),
      ],
      DsSectionLabel(l10n.hermesChecksSection),
      for (final check in c.checks)
        _CheckTile(
          check: check,
          action: remote && signedIn ? _fixFor(check) : null,
          busy: _busy,
          onFix: _fix,
        ),
      DsSectionLabel(l10n.hermesFeaturesSection),
      for (final (i, f) in c.features.indexed)
        ControlRow(
          key: ValueKey('feature-${f.id.value}'),
          title: l10n.hermesFeatureName(f.id.value),
          subtitle: f.available
              ? l10n.hermesFeatureOn
              : (f.reason == null || f.reason!.isEmpty)
              ? l10n.hermesFeatureOffShort
              : l10n.hermesFeatureOff(f.reason!),
          subtitleColor: f.available ? p.ok : p.warn,
          divider: i < c.features.length - 1,
        ),
      if (c.bots.isNotEmpty) ...[
        DsSectionLabel(l10n.hermesBotsSection),
        for (final (i, b) in c.bots.indexed)
          ControlRow(
            key: ValueKey('bot-${b.id}'),
            title: b.id,
            monoTitle: true,
            subtitle: b.ready
                ? l10n.hermesBotReady
                : (b.problem ?? l10n.hermesBotNotReady),
            subtitleColor: b.ready ? p.ok : p.warn,
            divider: i < c.bots.length - 1,
          ),
      ],
    ];
  }

  /// The change the app can make for [check], when it is not met.
  api.FixHermesFix? _fixFor(api.HermesCheck check) {
    if (check.status == api.HermesCheckStatus.ok) return null;
    return switch (check.id) {
      api.HermesCheckId.approvals
          when check.status == api.HermesCheckStatus.warn =>
        api.FixHermesFix.approvals,
      api.HermesCheckId.otherBots
          when check.status == api.HermesCheckStatus.warn =>
        api.FixHermesFix.multiplex,
      _ => null,
    };
  }

  Widget _signInSection(BuildContext context, api.HermesSignIn s) {
    final l10n = AppLocalizations.of(context);
    if (!s.signedIn) {
      return ControlRow(title: l10n.hermesSignedOut, divider: false);
    }
    return ControlRow(
      title: s.user == null
          ? l10n.hermesSignedIn
          : l10n.hermesSignedInAs(s.user!),
      divider: false,
      trailing: ControlPillButton(
        label: l10n.hermesSignOut,
        onPressed: _busy ? null : _signOut,
      ),
    );
  }
}

/// One requirement: its state, and when it is not met what to do about it
/// (and the change the app can make, behind a confirm).
class _CheckTile extends StatelessWidget {
  const _CheckTile({
    required this.check,
    required this.action,
    required this.busy,
    required this.onFix,
  });

  final api.HermesCheck check;
  final api.FixHermesFix? action;
  final bool busy;
  final ValueChanged<api.FixHermesFix> onFix;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final p = DsPalette.of(context);
    final tone = switch (check.status) {
      api.HermesCheckStatus.ok => DsTone.ok,
      api.HermesCheckStatus.missing => DsTone.danger,
      api.HermesCheckStatus.warn => DsTone.warn,
      _ => DsTone.neutral,
    };
    final ok = check.status == api.HermesCheckStatus.ok;
    final fixText =
        check.id == api.HermesCheckId.version &&
            check.status == api.HermesCheckStatus.warn
        ? l10n.hermesCheckVersionNewer
        : l10n.hermesCheckFix(check.id.value);
    final help = TextStyle(fontSize: 13, height: 1.45, color: p.textMuted);
    return Container(
      key: ValueKey('check-${check.id.value}'),
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 10),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: p.divider)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              DsStatusDot(tone: tone, size: 10),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  l10n.hermesCheckTitle(check.id.value),
                  style: const TextStyle(fontSize: 15),
                ),
              ),
              Text(
                l10n.hermesCheckStatus(check.status.value),
                style: TextStyle(
                  fontSize: 13,
                  color: ok ? p.ok : dsToneColor(p, tone),
                ),
              ),
            ],
          ),
          if (!ok) ...[
            if (fixText.isNotEmpty) ...[
              const SizedBox(height: 6),
              Text(fixText, style: help),
            ],
            if (check.detail != null) ...[
              const SizedBox(height: 4),
              Text(
                l10n.hermesCheckFound(check.detail!),
                style: DsTheme.mono(
                  context,
                  size: 12,
                ).copyWith(color: p.textMuted),
              ),
            ],
            if (action != null) ...[
              const SizedBox(height: 8),
              ControlPillButton(
                key: ValueKey('fix-${action!.value}'),
                label: switch (action!) {
                  api.FixHermesFix.approvals => l10n.hermesFixApprovals,
                  api.FixHermesFix.multiplex => l10n.hermesFixMultiplex,
                },
                onPressed: busy ? null : () => onFix(action!),
              ),
            ],
          ],
        ],
      ),
    );
  }
}
