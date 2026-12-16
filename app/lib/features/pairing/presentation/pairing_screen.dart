import 'dart:io' show Platform;

import 'package:design_system/design_system.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router.dart';
import '../../../core/auth/device_session.dart';
import '../../../core/auth/pairing_link.dart';
import '../../../core/flavor/flavor.dart';
import '../../../core/network/failure.dart';
import '../../../l10n/gen/app_localizations.dart';
import '../data/pairing_service.dart';
import 'onboarding_header.dart';
import 'qr_scanner.dart';

/// Pairing with the companion: scan the QR, or paste the address and code
/// (spec §8). States: working (loading), the form with an error line
/// (error, offline), update needed, and the revoked / signed-out banner.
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
  bool _scan = true;
  bool _working = false;
  bool _offline = false;
  _Problem? _problem;
  // The scan that last failed: the camera keeps seeing the same QR, so it is
  // ignored until the user taps "Scan again" or switches tabs.
  String? _failedScan;
  UpdateNeeded? _update;

  @override
  void dispose() {
    _url.dispose();
    _code.dispose();
    _name.dispose();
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

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final Widget body;
    final update = _update;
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
    return Scaffold(body: SafeArea(child: body));
  }

  Widget _form(BuildContext context, AppLocalizations l10n) {
    final session = ref.watch(deviceSessionProvider);
    final problem = _problem;
    final theme = Theme.of(context);
    final p = DsPalette.of(context);
    const command = 'docker compose exec companion companion pair';
    return ListView(
      padding: const EdgeInsets.fromLTRB(
        DsSpacing.screen,
        DsSpacing.m,
        DsSpacing.screen,
        DsSpacing.l,
      ),
      children: [
        const OnboardingProgress(step: 1),
        const SizedBox(height: DsSpacing.xl),
        OnboardingIntro(
          title: l10n.pairingHeadline,
          body: Text.rich(
            _withCode(l10n.pairingIntro(command), command, context),
          ),
        ),
        const SizedBox(height: DsSpacing.l),
        if (session.state == PairingState.unpaired && _wasLost(session))
          Card(
            child: ListTile(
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
        const SizedBox(height: DsSpacing.s),
        SegmentedButton<bool>(
          segments: [
            ButtonSegment(
              value: true,
              icon: const Icon(Icons.qr_code_scanner),
              label: Text(l10n.pairingTabScan),
            ),
            ButtonSegment(
              value: false,
              icon: const Icon(Icons.keyboard),
              label: Text(l10n.pairingTabEnter),
            ),
          ],
          selected: {_scan},
          onSelectionChanged: (s) => setState(() {
            _scan = s.first;
            _failedScan = null;
            _problem = null;
            _offline = false;
          }),
        ),
        if (_offline) ...[
          const SizedBox(height: DsSpacing.m),
          _ErrorLine(
            icon: Icons.cloud_off,
            title: l10n.stateOfflineTitle,
            message: l10n.pairingErrorUnreachable,
          ),
        ] else if (problem != null) ...[
          const SizedBox(height: DsSpacing.m),
          _ErrorLine(
            icon: Icons.error_outline,
            title: l10n.stateErrorTitle,
            message: _message(l10n, problem),
          ),
        ],
        if (_scan && _failedScan != null) ...[
          const SizedBox(height: DsSpacing.s),
          OutlinedButton.icon(
            icon: const Icon(Icons.qr_code_scanner),
            label: Text(l10n.pairingScanAgain),
            onPressed: () => setState(() {
              _failedScan = null;
              _problem = null;
              _offline = false;
            }),
          ),
        ],
        const SizedBox(height: DsSpacing.m),
        if (_scan) ...[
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
                    child: ref.watch(qrScannerBuilderProvider)(
                      context,
                      _onScan,
                    ),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: DsSpacing.s),
          Text(l10n.pairingScanHint, style: theme.textTheme.bodyMedium),
        ] else ...[
          TextField(
            controller: _url,
            keyboardType: TextInputType.url,
            autocorrect: false,
            decoration: InputDecoration(labelText: l10n.pairingUrlLabel),
          ),
          const SizedBox(height: DsSpacing.m),
          TextField(
            controller: _code,
            autocorrect: false,
            textCapitalization: TextCapitalization.characters,
            decoration: InputDecoration(labelText: l10n.pairingCodeLabel),
          ),
          const SizedBox(height: DsSpacing.m),
          TextField(
            controller: _name,
            decoration: InputDecoration(
              labelText: l10n.pairingDeviceNameLabel,
              hintText: l10n.pairingDefaultDeviceName,
            ),
          ),
          const SizedBox(height: DsSpacing.m),
          FilledButton(
            onPressed: () =>
                _submit(PairingLink.fromFields(_url.text, _code.text)),
            child: Text(l10n.pairingSubmit),
          ),
        ],
      ],
    );
  }

  /// [text] with [code] set in the mono face.
  static TextSpan _withCode(String text, String code, BuildContext context) {
    final i = text.indexOf(code);
    if (i < 0) return TextSpan(text: text);
    return TextSpan(
      children: [
        TextSpan(text: text.substring(0, i)),
        TextSpan(
          text: code,
          style: DsTheme.mono(
            context,
            size: 14,
          ).copyWith(color: DsPalette.of(context).text),
        ),
        TextSpan(text: text.substring(i + code.length)),
      ],
    );
  }

  /// The banner shows after the server turned this phone away, not on a
  /// first launch.
  bool _wasLost(DeviceSession s) => s.lost;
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
    child: Card(
      color: Theme.of(context).colorScheme.errorContainer,
      child: ListTile(
        leading: Icon(icon),
        title: Text(title),
        subtitle: Text(message),
      ),
    ),
  );
}
