import 'dart:io' show Platform;

import 'package:design_system/design_system.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router.dart';
import '../../../core/auth/device_session.dart';
import '../../../core/auth/device_token_store.dart';
import '../../../core/auth/pairing_link.dart';
import '../../../core/flavor/flavor.dart';
import '../../../core/network/failure.dart';
import '../../../data/remote/providers.dart';
import '../../../l10n/gen/app_localizations.dart';
import '../../machine/application/machine_providers.dart';
import '../../settings/presentation/control_widgets.dart';
import '../data/pairing_service.dart';
import 'qr_scanner.dart';

/// Connect (design: Connect): pairs this phone with a machine's companion,
/// from its address and one-time pairing code or from the QR it shows, and
/// lists the machines already paired (one is used again with a tap; one
/// whose token was refused is paired again). Pairing adds a machine: the
/// others stay paired. States: working (loading), the form with an error
/// line (error, offline), update needed, and the revoked / signed-out banner.
class PairingScreen extends ConsumerStatefulWidget {
  const PairingScreen({super.key});

  @override
  ConsumerState<PairingScreen> createState() => _PairingScreenState();
}

enum _Problem { input, qr, codeInvalid, codeUsed, codeExpired, busy, other }

class _PairingScreenState extends ConsumerState<PairingScreen> {
  final _url = TextEditingController();
  final _code = TextEditingController();
  final _name = TextEditingController();
  final _codeFocus = FocusNode();
  bool _scan = false;
  bool _working = false;
  bool _offline = false;
  _Problem? _problem;
  // The scan that last failed: the camera keeps seeing the same QR, so it is
  // ignored until the user taps "Scan again" or leaves the scanner.
  String? _failedScan;
  UpdateNeeded? _update;

  @override
  void dispose() {
    _url.dispose();
    _code.dispose();
    _name.dispose();
    _codeFocus.dispose();
    super.dispose();
  }

  Future<void> _onScan(String text) async {
    if (_working || text == _failedScan) return;
    await _submit(PairingLink.fromQr(text), onInvalid: _Problem.qr);
    if (mounted && (_problem != null || _offline)) {
      setState(() => _failedScan = text);
    }
  }

  Future<void> _submit(
    PairingLink? link, {
    _Problem onInvalid = _Problem.input,
  }) async {
    if (_working) return;
    if (link == null) {
      setState(() {
        _problem = onInvalid;
        _offline = false;
      });
      return;
    }
    final name = _name.text.trim().isEmpty
        ? AppLocalizations.of(context).pairingDefaultDeviceName
        : _name.text.trim();
    final previous = ref.read(serverUrlProvider).value;
    setState(() {
      _working = true;
      _problem = null;
      _offline = false;
    });
    try {
      final outcome = await ref
          .read(pairingServiceProvider)
          .pair(link, deviceName: name, platform: _platform());
      if (!mounted) return;
      switch (outcome) {
        case Paired():
          ref.invalidate(pairedMachinesProvider);
          if (previous != null && previous != link.baseUrl) {
            ref.read(machineSwitcherProvider).movePush(previous).ignore();
          }
          context.go(
            ref.read(flavorProvider) == Flavor.store
                ? Routes.home
                : Routes.pushSetupOnboarding,
          );
        case final UpdateNeeded u:
          setState(() => _update = u);
      }
    } on Failure catch (f) {
      if (!mounted) return;
      setState(() {
        _offline = f is Offline;
        _problem = f is Offline ? null : _problemOf(f);
      });
    } finally {
      if (mounted) setState(() => _working = false);
    }
  }

  /// Uses a machine paired before; one without a token is paired again from
  /// its address.
  Future<void> _useMachine(PairedMachine m) async {
    try {
      if (await ref.read(machineSwitcherProvider).activate(m.url)) {
        if (mounted) context.go(Routes.home);
        return;
      }
    } on Object catch (e) {
      if (mounted) showControlError(context, e);
      return;
    }
    if (!mounted) return;
    setState(() {
      _scan = false;
      _url.text = m.url;
    });
    _codeFocus.requestFocus();
  }

  static String _platform() {
    final os = Platform.operatingSystem.toLowerCase();
    return RegExp(r'^[a-z0-9_-]{1,32}$').hasMatch(os) ? os : 'other';
  }

  static _Problem _problemOf(Failure f) => switch (f) {
    Busy() => _Problem.busy,
    _ => switch (f.code) {
      'pairing_code_invalid' => _Problem.codeInvalid,
      'pairing_code_used' => _Problem.codeUsed,
      'pairing_code_expired' => _Problem.codeExpired,
      _ => _Problem.other,
    },
  };

  String _message(AppLocalizations l10n, _Problem p) => switch (p) {
    _Problem.input => l10n.pairingInvalidInput,
    _Problem.qr => l10n.pairingInvalidQr,
    _Problem.codeInvalid => l10n.pairingErrorCodeInvalid,
    _Problem.codeUsed => l10n.pairingErrorCodeUsed,
    _Problem.codeExpired => l10n.pairingErrorCodeExpired,
    _Problem.busy => l10n.pairingErrorBusy,
    _Problem.other => l10n.pairingErrorUnreachable,
  };

  void _setScan(bool scan) => setState(() {
    _scan = scan;
    _failedScan = null;
    _problem = null;
    _offline = false;
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final update = _update;
    final Widget body;
    if (_working) {
      body = DsStateView.loading(title: l10n.pairingWorking);
    } else if (update != null) {
      body = DsStateView(
        icon: Icons.system_update,
        title: l10n.pairingUpdateTitle,
        message: l10n.pairingUpdateMessage(update.minAppVersion ?? 'none'),
        actionLabel: l10n.stateRetry,
        onAction: () => setState(() => _update = null),
      );
    } else {
      body = _form(context, l10n);
    }
    final busy = _working || update != null;
    return Scaffold(
      // Reached from Machines ("Add a machine"): back returns there.
      appBar: context.canPop() ? AppBar() : null,
      body: SafeArea(child: body),
      bottomNavigationBar: busy ? null : _footer(context, l10n),
    );
  }

  Widget _footer(BuildContext context, AppLocalizations l10n) {
    final p = DsPalette.of(context);
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (!_scan)
              FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: p.text,
                  foregroundColor: p.background,
                  minimumSize: const Size.fromHeight(52),
                ),
                onPressed: () =>
                    _submit(PairingLink.fromFields(_url.text, _code.text)),
                child: Text(l10n.controlConnect),
              ),
            TextButton(
              onPressed: () => _showGuide(context),
              child: Text(l10n.controlConnectGuide),
            ),
          ],
        ),
      ),
    );
  }

  Widget _form(BuildContext context, AppLocalizations l10n) {
    final session = ref.watch(deviceSessionProvider);
    final problem = _problem;
    final p = DsPalette.of(context);
    final active = ref.watch(serverUrlProvider).value;
    final known = ref.watch(pairedMachinesProvider).value ?? const [];
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 24, 20, DsSpacing.l),
      children: [
        Row(
          children: [
            const BotFace(
              color: DsBotColors.yellow,
              face: DsFace.zigzag,
              size: 48,
            ),
            const SizedBox(width: 12),
            Text(l10n.appTitle, style: DsTheme.display(context, size: 22)),
          ],
        ),
        const SizedBox(height: 28),
        Semantics(
          header: true,
          child: Text(
            l10n.controlConnectTitle,
            style: DsTheme.display(context, size: 32),
          ),
        ),
        const SizedBox(height: DsSpacing.s),
        Text(
          l10n.controlConnectIntro,
          style: TextStyle(fontSize: 15, height: 1.45, color: p.textMuted),
        ),
        if (session.state == PairingState.unpaired && session.lost) ...[
          const SizedBox(height: DsSpacing.m),
          DsCard(
            tone: DsTone.warn,
            child: ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.phonelink_erase),
              title: Text(
                session.revoked
                    ? l10n.pairingRevokedTitle
                    : l10n.pairingSignedOutTitle,
              ),
              subtitle: Text(
                session.revoked
                    ? l10n.pairingRevokedMessage
                    : l10n.pairingSignedOutMessage,
              ),
            ),
          ),
        ],
        if (known.isNotEmpty) ...[
          DsSectionLabel(l10n.controlConnectKnown),
          for (final m in known)
            Padding(
              padding: const EdgeInsets.only(bottom: DsSpacing.s),
              child: _KnownMachine(
                machine: m,
                active: m.url == active && session.state == PairingState.paired,
                onUse: () => _useMachine(m),
              ),
            ),
        ],
        DsSectionLabel(
          known.isEmpty
              ? l10n.controlConnectManual
              : l10n.controlConnectAnother,
        ),
        if (_offline)
          _ErrorLine(
            icon: Icons.cloud_off,
            title: l10n.stateOfflineTitle,
            message: l10n.pairingErrorUnreachable,
          )
        else if (problem != null)
          _ErrorLine(
            icon: Icons.error_outline,
            title: l10n.stateErrorTitle,
            message: _message(l10n, problem),
          ),
        if (_offline || problem != null) const SizedBox(height: DsSpacing.s),
        if (_scan) ..._scanner(context, l10n) else ..._fields(context, l10n),
      ],
    );
  }

  List<Widget> _fields(BuildContext context, AppLocalizations l10n) => [
    TextField(
      controller: _url,
      keyboardType: TextInputType.url,
      autocorrect: false,
      style: DsTheme.mono(context, size: 14),
      decoration: InputDecoration(
        labelText: l10n.controlConnectAddress,
        hintText: l10n.controlConnectAddressHint,
      ),
    ),
    const SizedBox(height: DsSpacing.s + 4),
    TextField(
      controller: _code,
      focusNode: _codeFocus,
      autocorrect: false,
      textCapitalization: TextCapitalization.characters,
      decoration: InputDecoration(
        labelText: l10n.pairingCodeLabel,
        hintText: l10n.controlConnectCodeHint,
      ),
    ),
    const SizedBox(height: DsSpacing.s + 4),
    TextField(
      controller: _name,
      decoration: InputDecoration(
        labelText: l10n.pairingDeviceNameLabel,
        hintText: l10n.pairingDefaultDeviceName,
      ),
    ),
    const SizedBox(height: DsSpacing.s + 4),
    OutlinedButton.icon(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size.fromHeight(48),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(DsRadius.field),
        ),
      ),
      icon: const Icon(Icons.qr_code_scanner_rounded, size: 18),
      label: Text(l10n.controlConnectScan),
      onPressed: () => _setScan(true),
    ),
  ];

  List<Widget> _scanner(BuildContext context, AppLocalizations l10n) {
    final p = DsPalette.of(context);
    return [
      if (_failedScan != null) ...[
        OutlinedButton.icon(
          icon: const Icon(Icons.qr_code_scanner),
          label: Text(l10n.pairingScanAgain),
          onPressed: () => setState(() {
            _failedScan = null;
            _problem = null;
            _offline = false;
          }),
        ),
        const SizedBox(height: DsSpacing.s),
      ],
      Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 300),
          child: AspectRatio(
            aspectRatio: 1,
            child: DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(DsRadius.sheet),
                border: Border.all(color: p.border),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(DsRadius.sheet),
                child: ref.watch(qrScannerBuilderProvider)(context, _onScan),
              ),
            ),
          ),
        ),
      ),
      const SizedBox(height: DsSpacing.s),
      Text(l10n.pairingScanHint, style: TextStyle(color: p.textMuted)),
      const SizedBox(height: DsSpacing.s),
      TextButton(
        onPressed: () => _setScan(false),
        child: Text(l10n.pairingTypeInstead),
      ),
    ];
  }

  /// The setup guide: what to run on the machine to get a pairing code.
  void _showGuide(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    const command = 'docker compose exec companion companion pair';
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                l10n.controlConnectGuideTitle,
                style: DsTheme.display(
                  context,
                  size: 20,
                  weight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: DsSpacing.s),
              Text(l10n.controlConnectGuideBody),
              const SizedBox(height: DsSpacing.m),
              Text(l10n.pairingIntro(command)),
              const SizedBox(height: DsSpacing.s),
              SelectableText(command, style: DsTheme.mono(context, size: 13)),
              const SizedBox(height: DsSpacing.m),
              Text(
                l10n.pairingPrivacy,
                style: TextStyle(color: DsPalette.of(context).textMuted),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// A machine paired before: used again with a tap when its token is still
/// good, paired again from its address otherwise.
class _KnownMachine extends ConsumerWidget {
  const _KnownMachine({
    required this.machine,
    required this.active,
    required this.onUse,
  });

  final PairedMachine machine;
  final bool active;
  final VoidCallback onUse;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final p = DsPalette.of(context);
    final signedIn =
        ref.watch(machineSignedInProvider(machine.url)).value ?? true;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: p.surface,
        borderRadius: BorderRadius.circular(DsRadius.card),
      ),
      child: Row(
        children: [
          DsIconTile(
            icon: Icons.computer_rounded,
            tone: signedIn ? DsTone.neutral : DsTone.warn,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  machineLabel(machine),
                  style: DsTheme.mono(
                    context,
                    size: 15,
                    weight: FontWeight.w500,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                Text(
                  active
                      ? l10n.controlMachineActive
                      : signedIn
                      ? serverHost(machine.url)
                      : l10n.controlMachineSignedOut,
                  style: TextStyle(fontSize: 13, color: p.textMuted),
                ),
              ],
            ),
          ),
          if (!active)
            FilledButton(
              style: FilledButton.styleFrom(minimumSize: const Size(64, 40)),
              onPressed: onUse,
              child: Text(
                signedIn
                    ? l10n.controlConnectUse
                    : l10n.controlMachinePairAgain,
              ),
            ),
        ],
      ),
    );
  }
}

class _ErrorLine extends StatelessWidget {
  const _ErrorLine({
    required this.icon,
    required this.title,
    required this.message,
  });

  final IconData icon;
  final String title;
  final String message;

  @override
  Widget build(BuildContext context) => Semantics(
    liveRegion: true,
    child: DsCard(
      tone: DsTone.danger,
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
      child: ListTile(
        leading: Icon(icon),
        title: Text(title),
        subtitle: Text(message),
      ),
    ),
  );
}
