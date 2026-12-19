import 'package:design_system/design_system.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../app/router.dart';
import '../../../core/auth/device_session.dart';
import '../../../core/auth/device_token_store.dart';
import '../../../data/remote/providers.dart';
import '../../../hermes/auth/hermes_address.dart';
import '../../../hermes/auth/hermes_sign_in.dart';
import '../../../hermes/auth/loopback_redirect.dart';
import '../../../hermes/backend/handlers/capabilities_handler.dart'
    show testedHermesMin;
import '../../../hermes/hermes_errors.dart';
import '../../../hermes/push/push_relay_settings.dart';
import '../../../l10n/gen/app_localizations.dart';
import '../../machine/application/machine_providers.dart';
import '../../settings/presentation/control_widgets.dart';
import '../data/hermes_connect.dart';
import 'qr_scanner.dart';

/// Opens Hermes's sign-in page in the system browser. Tests replace it.
final hermesBrowserProvider = Provider<BrowserOpener>(
  (ref) => (uri) async {
    if (!await launchUrl(uri, mode: LaunchMode.externalApplication)) {
      throw const HermesSignInUnavailable('no browser on this phone');
    }
  },
);

/// Add a Hermes machine (design: Connect): the machine's Web Access address
/// (typed or from a QR code), then sign in there: username and password,
/// a login provider in the browser, or an access token. The machines added
/// before are listed (one is used again with a tap; one whose sign-in ended
/// is signed in to again). Adding a machine keeps the others.
///
/// States: the address form, checking (loading), the sign-in form,
/// signing in (loading), waiting for the browser, an error line on either
/// form (offline, not Hermes, too old, refused, rate limited), and the
/// signed-out banner.
class PairingScreen extends ConsumerStatefulWidget {
  const PairingScreen({super.key, this.address});

  /// Starts on the sign-in for this address (signing in again).
  final String? address;

  @override
  ConsumerState<PairingScreen> createState() => _PairingScreenState();
}

enum _Problem {
  address,
  qr,
  unreachable,
  notHermes,
  tooOld,
  empty,
  refused,
  tokenRefused,
  rateLimited,
  cancelled,
  noOptions,
  other,
}

enum _Busy { checking, signingIn, browser }

class _PairingScreenState extends ConsumerState<PairingScreen> {
  final _address = TextEditingController();
  final _username = TextEditingController();
  final _password = TextEditingController();
  final _token = TextEditingController();
  final _addressFocus = FocusNode();
  bool _scan = false;
  bool _useToken = false;
  _Busy? _busy;
  _Problem? _problem;
  String? _tooOld;
  // The scan that last failed: the camera keeps seeing the same QR, so it is
  // ignored until the user taps "Scan again" or leaves the scanner.
  String? _failedScan;

  /// The machine being signed in to, once its address answered.
  String? _machine;
  HermesSignInOptions? _options;

  /// The relay and ntfy addresses a machine link (scanned or pasted) gave,
  /// kept for that machine once signed in.
  ({String address, PushRelaySettings settings})? _linkPush;

  @override
  void initState() {
    super.initState();
    final address = widget.address;
    if (address != null) {
      _address.text = address;
      WidgetsBinding.instance.addPostFrameCallback((_) => _check(address));
    }
  }

  @override
  void dispose() {
    _address.dispose();
    _username.dispose();
    _password.dispose();
    _token.dispose();
    _addressFocus.dispose();
    super.dispose();
  }

  HermesConnect get _connect => ref.read(hermesConnectProvider);

  Future<void> _onScan(String text) async {
    if (_busy != null || text == _failedScan) return;
    final address = HermesAddress.fromScan(text);
    if (address == null) {
      setState(() {
        _problem = _Problem.qr;
        _failedScan = text;
      });
      return;
    }
    _address.text = address;
    await _check(text);
    if (mounted && _problem != null) setState(() => _failedScan = text);
  }

  /// Looks up what the machine at [input] offers, then shows its sign-in.
  /// [input] is an address, or a machine link (the setup QR code's text,
  /// also pasted into the address field), whose relay and ntfy addresses
  /// are kept for the sign-in.
  Future<void> _check(String input) async {
    if (_busy != null) return;
    final address =
        HermesAddress.fromScan(input) ?? HermesAddress.normalize(input);
    if (address == null) {
      setState(() => _problem = _Problem.address);
      return;
    }
    final push = PushRelaySettings.fromLink(input);
    if (push != null) {
      _linkPush = (address: address, settings: push);
      _address.text = address;
    }
    setState(() {
      _busy = _Busy.checking;
      _problem = null;
    });
    try {
      final options = await _connect.discover(address);
      if (!mounted) return;
      setState(() {
        _machine = address;
        _options = options;
        _scan = false;
        _useToken = options.providers.isEmpty && options.tokenAccepted;
        if (options.providers.isEmpty && !options.tokenAccepted) {
          _problem = _Problem.noOptions;
        }
      });
    } on HermesTooOld catch (e) {
      if (mounted) {
        setState(() {
          _problem = _Problem.tooOld;
          _tooOld = e.version;
        });
      }
    } on HermesException catch (e) {
      if (mounted) setState(() => _problem = _problemOf(e));
    } finally {
      if (mounted) setState(() => _busy = null);
    }
  }

  Future<void> _signIn(
    Future<void> Function(HermesConnect c, String address) run, {
    _Busy busy = _Busy.signingIn,
  }) async {
    final address = _machine;
    if (address == null || _busy != null) return;
    final previous = ref.read(serverUrlProvider).value;
    setState(() {
      _busy = busy;
      _problem = null;
    });
    try {
      await run(_connect, address);
      final push = _linkPush;
      if (push != null && push.address == address) {
        await ref
            .read(pushRelaySettingsStoreProvider)
            .write(address, push.settings);
      }
      if (!mounted) return;
      ref.invalidate(pairedMachinesProvider);
      if (previous != null && previous != address) {
        ref.read(machineSwitcherProvider).movePush(previous).ignore();
      }
      context.go(Routes.home);
    } on HermesException catch (e) {
      if (mounted) setState(() => _problem = _problemOf(e));
    } finally {
      if (mounted) setState(() => _busy = null);
    }
  }

  void _withPassword(HermesLoginProvider provider) {
    if (_username.text.trim().isEmpty || _password.text.isEmpty) {
      setState(() => _problem = _Problem.empty);
      return;
    }
    _signIn(
      (c, a) => c.withPassword(
        a,
        username: _username.text.trim(),
        password: _password.text,
        provider: provider.name,
      ),
    );
  }

  void _withBrowser(HermesLoginProvider? provider) {
    final l10n = AppLocalizations.of(context);
    final open = ref.read(hermesBrowserProvider);
    _signIn(
      (c, a) => c.withBrowser(
        a,
        open: open,
        provider: provider?.name,
        donePage: BrowserDonePage(
          title: l10n.hermesSignInBrowserDoneTitle,
          message: l10n.hermesSignInBrowserDoneMessage,
        ),
      ),
      busy: _Busy.browser,
    );
  }

  void _withToken() {
    if (_token.text.trim().isEmpty) {
      setState(() => _problem = _Problem.tokenRefused);
      return;
    }
    _signIn((c, a) => c.withToken(a, _token.text.trim()));
  }

  /// Uses a machine added before; one whose sign-in ended is signed in to
  /// again. A companion machine from before is added again: its Hermes has
  /// its own address, so the address field is where to start.
  Future<void> _useMachine(PairedMachine m) async {
    if (m.companion) {
      setState(() {
        _scan = false;
        _problem = null;
      });
      _addressFocus.requestFocus();
      return;
    }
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
    _address.text = m.url;
    setState(() => _scan = false);
    await _check(m.url);
  }

  _Problem _problemOf(HermesException e) => switch (e) {
    HermesUnreachable() || HermesTimeout() => _Problem.unreachable,
    HermesNotHermes() => _Problem.notHermes,
    HermesSignInRefused() =>
      _useToken ? _Problem.tokenRefused : _Problem.refused,
    HermesSignInRateLimited() => _Problem.rateLimited,
    HermesSignInCancelled() => _Problem.cancelled,
    HermesSignInUnavailable() => _Problem.noOptions,
    _ => _Problem.other,
  };

  String _message(AppLocalizations l10n, _Problem p) => switch (p) {
    _Problem.address => l10n.hermesConnectInvalidAddress,
    _Problem.qr => l10n.hermesConnectInvalidQr,
    _Problem.unreachable => l10n.hermesConnectUnreachable,
    _Problem.notHermes => l10n.hermesConnectNotHermes,
    _Problem.tooOld => l10n.hermesConnectTooOld(
      _tooOld ?? '?',
      testedHermesMin,
    ),
    _Problem.empty => l10n.hermesSignInEmpty,
    _Problem.refused => l10n.hermesSignInRefused,
    _Problem.tokenRefused => l10n.hermesSignInTokenRefused,
    _Problem.rateLimited => l10n.hermesSignInRateLimited,
    _Problem.cancelled => l10n.hermesSignInCancelled,
    _Problem.noOptions => l10n.hermesSignInNoOptions,
    _Problem.other => l10n.hermesSignInFailed,
  };

  void _setScan(bool scan) => setState(() {
    _scan = scan;
    _failedScan = null;
    _problem = null;
  });

  void _backToAddress() => setState(() {
    _machine = null;
    _options = null;
    _problem = null;
    _password.clear();
    _token.clear();
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final Widget body = switch (_busy) {
      _Busy.checking => DsStateView.loading(title: l10n.hermesConnectChecking),
      _Busy.signingIn => DsStateView.loading(title: l10n.hermesSignInWorking),
      _Busy.browser => DsStateView.loading(
        title: l10n.hermesSignInBrowserWaiting,
      ),
      null =>
        _options == null
            ? _addressForm(context, l10n)
            : _signInForm(context, l10n),
    };
    return Scaffold(
      // Reached from Machines ("Add a machine"): back returns there.
      appBar: context.canPop() ? AppBar() : null,
      body: SafeArea(child: body),
      bottomNavigationBar: _busy != null || _options != null
          ? null
          : _footer(context, l10n),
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
                onPressed: () => _check(_address.text),
                child: Text(l10n.hermesConnectContinue),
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

  Widget _header(BuildContext context, String title, String intro) {
    final p = DsPalette.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const BotFace(
              color: DsBotColors.yellow,
              face: DsFace.zigzag,
              size: 48,
            ),
            const SizedBox(width: 12),
            Text(
              AppLocalizations.of(context).appTitle,
              style: DsTheme.display(context, size: 22),
            ),
          ],
        ),
        const SizedBox(height: 28),
        Semantics(
          header: true,
          child: Text(title, style: DsTheme.display(context, size: 32)),
        ),
        const SizedBox(height: DsSpacing.s),
        Text(
          intro,
          style: TextStyle(fontSize: 15, height: 1.45, color: p.textMuted),
        ),
      ],
    );
  }

  Widget _problemLine(AppLocalizations l10n) {
    final problem = _problem;
    if (problem == null) return const SizedBox.shrink();
    final offline = problem == _Problem.unreachable;
    return Padding(
      padding: const EdgeInsets.only(bottom: DsSpacing.s),
      child: _ErrorLine(
        icon: offline ? Icons.cloud_off : Icons.error_outline,
        title: offline ? l10n.stateOfflineTitle : l10n.stateErrorTitle,
        message: _message(l10n, problem),
      ),
    );
  }

  Widget _addressForm(BuildContext context, AppLocalizations l10n) {
    final session = ref.watch(deviceSessionProvider);
    final active = ref.watch(serverUrlProvider).value;
    final known = ref.watch(pairedMachinesProvider).value ?? const [];
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 24, 20, DsSpacing.l),
      children: [
        _header(context, l10n.hermesConnectTitle, l10n.hermesConnectIntro),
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
                    : l10n.hermesSignedOutMessage,
              ),
            ),
          ),
        ],
        if (known.any((m) => m.companion)) ...[
          const SizedBox(height: DsSpacing.m),
          DsCard(
            key: const ValueKey('companion-machines'),
            tone: DsTone.warn,
            child: ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.swap_horiz_rounded),
              title: Text(l10n.hermesConnectCompanionTitle),
              subtitle: Text(l10n.hermesConnectCompanionMessage),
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
        _problemLine(l10n),
        if (_scan)
          ..._scanner(context, l10n)
        else
          ..._addressField(context, l10n),
      ],
    );
  }

  List<Widget> _addressField(BuildContext context, AppLocalizations l10n) => [
    TextField(
      key: const ValueKey('hermes-address'),
      controller: _address,
      focusNode: _addressFocus,
      keyboardType: TextInputType.url,
      autocorrect: false,
      style: DsTheme.mono(context, size: 14),
      onSubmitted: _check,
      decoration: InputDecoration(
        labelText: l10n.hermesConnectAddress,
        hintText: l10n.controlConnectAddressHint,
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
      label: Text(l10n.hermesConnectScan),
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
      Text(l10n.hermesConnectScanHint, style: TextStyle(color: p.textMuted)),
      const SizedBox(height: DsSpacing.s),
      TextButton(
        onPressed: () => _setScan(false),
        child: Text(l10n.hermesConnectTypeInstead),
      ),
    ];
  }

  Widget _signInForm(BuildContext context, AppLocalizations l10n) {
    final options = _options!;
    final machine = _machine!;
    final passwordProvider = options.passwordProviders.firstOrNull;
    final browser = options.browserProviders.toList();
    final p = DsPalette.of(context);
    final button = FilledButton.styleFrom(
      backgroundColor: p.text,
      foregroundColor: p.background,
      minimumSize: const Size.fromHeight(52),
    );
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 24, 20, DsSpacing.l),
      children: [
        _header(
          context,
          l10n.hermesSignInTitle,
          l10n.hermesSignInOn(serverHost(machine), options.version),
        ),
        const SizedBox(height: DsSpacing.m),
        _problemLine(l10n),
        if (_useToken) ...[
          TextField(
            key: const ValueKey('hermes-token'),
            controller: _token,
            autocorrect: false,
            obscureText: true,
            style: DsTheme.mono(context, size: 14),
            onSubmitted: (_) => _withToken(),
            decoration: InputDecoration(
              labelText: l10n.hermesSignInToken,
              helperText: l10n.hermesSignInTokenHint,
            ),
          ),
          const SizedBox(height: DsSpacing.m),
          FilledButton(
            style: button,
            onPressed: _withToken,
            child: Text(l10n.hermesSignInSubmit),
          ),
          if (options.providers.isNotEmpty)
            TextButton(
              onPressed: () => setState(() {
                _useToken = false;
                _problem = null;
              }),
              child: Text(l10n.hermesSignInUsePassword),
            ),
        ] else ...[
          if (passwordProvider != null) ...[
            TextField(
              key: const ValueKey('hermes-username'),
              controller: _username,
              autocorrect: false,
              textInputAction: TextInputAction.next,
              autofillHints: const [AutofillHints.username],
              decoration: InputDecoration(labelText: l10n.hermesSignInUsername),
            ),
            const SizedBox(height: DsSpacing.s + 4),
            TextField(
              key: const ValueKey('hermes-password'),
              controller: _password,
              obscureText: true,
              autofillHints: const [AutofillHints.password],
              onSubmitted: (_) => _withPassword(passwordProvider),
              decoration: InputDecoration(labelText: l10n.hermesSignInPassword),
            ),
            const SizedBox(height: DsSpacing.m),
            FilledButton(
              style: button,
              onPressed: () => _withPassword(passwordProvider),
              child: Text(l10n.hermesSignInSubmit),
            ),
            const SizedBox(height: DsSpacing.s),
          ],
          for (final b in browser) ...[
            OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                minimumSize: const Size.fromHeight(48),
              ),
              icon: const Icon(Icons.open_in_browser, size: 18),
              label: Text(l10n.hermesSignInWith(b.displayName)),
              onPressed: () => _withBrowser(b),
            ),
            const SizedBox(height: DsSpacing.s),
          ],
          if (options.tokenAccepted)
            TextButton(
              onPressed: () => setState(() {
                _useToken = true;
                _problem = null;
              }),
              child: Text(l10n.hermesSignInUseToken),
            ),
        ],
        TextButton(
          onPressed: _backToAddress,
          child: Text(l10n.hermesSignInOtherAddress),
        ),
      ],
    );
  }

  /// The setup guide: what the machine needs before the phone can sign in.
  void _showGuide(BuildContext context) {
    final l10n = AppLocalizations.of(context);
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
              Text(l10n.hermesConnectGuideBody),
            ],
          ),
        ),
      ),
    );
  }
}

/// A machine added before: used again with a tap when its sign-in still
/// holds, signed in to again otherwise. A companion machine from before is
/// added again.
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
    final companion = machine.companion;
    final signedIn =
        !companion &&
        (ref.watch(machineSignedInProvider(machine.url)).value ?? true);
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
                      : companion
                      ? l10n.controlMachineAddAgain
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
              key: ValueKey('known-${machine.url}'),
              style: FilledButton.styleFrom(minimumSize: const Size(64, 40)),
              onPressed: onUse,
              child: Text(
                companion
                    ? l10n.controlConnectAddAgain
                    : signedIn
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
