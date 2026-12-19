import 'dart:async';

import 'package:companion_api/companion_api.dart' as api;
import 'package:design_system/design_system.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../data/remote/management.dart';
import '../../../data/remote/providers.dart';
import '../../../l10n/gen/app_localizations.dart';
import '../../bots/application/bots_providers.dart';
import '../../bots/presentation/labeled_field.dart';
import '../../chat/presentation/chat_markdown.dart' show linkLauncherProvider;
import '../../settings/presentation/control_widgets.dart';
import '../../shared/error_state_view.dart';
import '../application/hermes_providers.dart';

/// How long the browser sign-in may take before the app gives up waiting.
const browserSignInTimeout = Duration(minutes: 5);

/// Your Hermes (docs/design/existing-hermes.md): the Hermes the companion
/// uses, each requirement with what to do when it is missing, the features
/// it has, its bots, the sign-in (an existing Hermes), and the permissions
/// and setting changes the companion makes only when the user confirms.
class YourHermesScreen extends ConsumerStatefulWidget {
  const YourHermesScreen({super.key});

  @override
  ConsumerState<YourHermesScreen> createState() => _YourHermesScreenState();
}

class _YourHermesScreenState extends ConsumerState<YourHermesScreen> {
  final _token = TextEditingController();
  final _user = TextEditingController();
  final _password = TextEditingController();
  String? _provider;
  bool _busy = false;
  bool _waitingForBrowser = false;

  @override
  void dispose() {
    _token.dispose();
    _user.dispose();
    _password.dispose();
    super.dispose();
  }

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

  Future<void> _signInWithToken() async {
    final token = _token.text.trim();
    if (token.isEmpty) return;
    final l10n = AppLocalizations.of(context);
    await _run(() async {
      await ref
          .read(apiClientProvider)
          .setHermesToken(body: api.SetHermesTokenRequest(token: token));
      _token.clear();
    }, done: l10n.hermesSignedInDone);
  }

  Future<void> _signInWithPassword() async {
    final user = _user.text.trim();
    final password = _password.text;
    if (user.isEmpty || password.isEmpty) return;
    final l10n = AppLocalizations.of(context);
    await _run(() async {
      await ref
          .read(apiClientProvider)
          .signInToHermes(
            body: api.SignInToHermesRequest(
              username: user,
              password: password,
              provider: _provider,
            ),
          );
      _password.clear();
    }, done: l10n.hermesSignedInDone);
  }

  /// RFC 8252: a listener on this phone's loopback catches Hermes's redirect;
  /// the companion holds the PKCE verifier and redeems the code.
  Future<void> _signInWithBrowser(String provider) async {
    final l10n = AppLocalizations.of(context);
    final client = ref.read(apiClientProvider);
    final launch = ref.read(linkLauncherProvider);
    setState(() {
      _busy = true;
      _waitingForBrowser = true;
    });
    LoopbackRedirect? redirect;
    try {
      redirect = await ref.read(loopbackRedirectProvider)(
        l10n.hermesBrowserDonePage,
      );
      final start = await manage(
        () => client.startHermesBrowserSignIn(
          body: api.StartHermesBrowserSignInRequest(
            redirectUri: redirect!.redirectUri,
            provider: provider,
          ),
        ),
      );
      await launch(Uri.parse(start.authorizeUrl));
      final back = await redirect.result.timeout(browserSignInTimeout);
      final code = back['code'];
      if (code == null || back['state'] != start.state) {
        if (mounted) showControlDone(context, l10n.hermesBrowserFailed);
        return;
      }
      await manage(
        () => client.completeHermesBrowserSignIn(
          body: api.CompleteHermesBrowserSignInRequest(
            code: code,
            state: start.state,
          ),
        ),
      );
      _refreshAll();
      if (mounted) showControlDone(context, l10n.hermesSignedInDone);
    } on TimeoutException {
      if (mounted) showControlDone(context, l10n.hermesBrowserFailed);
    } on Object catch (e) {
      if (mounted) showControlError(context, e);
    } finally {
      await redirect?.close();
      if (mounted) {
        setState(() {
          _busy = false;
          _waitingForBrowser = false;
        });
      }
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
      api.FixHermesFix.apiServer => (
        l10n.hermesFixApiServerTitle,
        l10n.hermesFixApiServerMessage,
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

  Future<void> _setConsent(api.SetHermesConsentName name, bool granted) => _run(
    () => ref
        .read(apiClientProvider)
        .setHermesConsent(
          name: name,
          body: api.SetHermesConsentRequest(granted: granted),
        ),
  );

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
    final consented = {
      for (final x in c.consents)
        if (x.granted) x.name,
    };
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
      // Only a companion asks for these; the app on its own has none.
      if (remote && c.consents.isNotEmpty) ...[
        DsSectionLabel(l10n.hermesPermissionsSection),
        ControlRow(
          title: l10n.hermesShareEndpoints,
          subtitle: l10n.hermesShareEndpointsHelp,
          trailing: DsSwitch(
            value: consented.contains(api.HermesConsentName.shareEndpoints),
            label: l10n.hermesShareEndpoints,
            onChanged: _busy
                ? null
                : (on) =>
                      _setConsent(api.SetHermesConsentName.shareEndpoints, on),
          ),
        ),
        ControlRow(
          key: const ValueKey('consent-mcp-redirect'),
          title: l10n.hermesMcpRedirect,
          subtitle: l10n.hermesMcpRedirectHelp,
          divider: false,
          trailing: DsSwitch(
            value: consented.contains(api.HermesConsentName.mcpSignInRedirect),
            label: l10n.hermesMcpRedirect,
            onChanged: _busy
                ? null
                : (on) => _setConsent(
                    api.SetHermesConsentName.mcpSignInRedirect,
                    on,
                  ),
          ),
        ),
      ],
    ];
  }

  /// The change the companion can make for [check], when it is not met.
  api.FixHermesFix? _fixFor(api.HermesCheck check) {
    if (check.status == api.HermesCheckStatus.ok) return null;
    return switch (check.id) {
      api.HermesCheckId.approvals
          when check.status == api.HermesCheckStatus.warn =>
        api.FixHermesFix.approvals,
      api.HermesCheckId.otherBots
          when check.status == api.HermesCheckStatus.warn =>
        api.FixHermesFix.multiplex,
      api.HermesCheckId.apiServer
          when check.status == api.HermesCheckStatus.missing =>
        api.FixHermesFix.apiServer,
      _ => null,
    };
  }

  Widget _signInSection(BuildContext context, api.HermesSignIn s) {
    final l10n = AppLocalizations.of(context);
    final p = DsPalette.of(context);
    final help = TextStyle(fontSize: 13, height: 1.45, color: p.textMuted);
    if (s.signedIn) {
      return ControlRow(
        title: s.fromEnv
            ? l10n.hermesSignedIn
            : s.user == null
            ? l10n.hermesSignedIn
            : l10n.hermesSignedInAs(s.user!),
        subtitle: s.fromEnv ? l10n.hermesSignedInFromEnv : null,
        divider: false,
        trailing: s.fromEnv
            ? null
            : ControlPillButton(
                label: l10n.hermesSignOut,
                onPressed: _busy ? null : _signOut,
              ),
      );
    }
    final passwordProviders = [
      for (final x in s.providers)
        if (x.password) x,
    ];
    final browserProviders = [
      for (final x in s.providers)
        if (!x.password) x,
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          l10n.hermesSignedOut,
          style: TextStyle(fontSize: 14, color: p.warn),
        ),
        const SizedBox(height: DsSpacing.m),
        ...switch (s.kind) {
          api.HermesSignInKind.token => [
            LabeledField(
              fieldKey: const ValueKey('hermes-token'),
              label: l10n.hermesTokenLabel,
              controller: _token,
              helperText: l10n.hermesTokenHelp,
              obscureText: true,
              mono: true,
              enabled: !_busy,
            ),
            const SizedBox(height: DsSpacing.m),
            FilledButton(
              key: const ValueKey('hermes-token-sign-in'),
              onPressed: _busy ? null : _signInWithToken,
              child: Text(l10n.hermesSignInButton),
            ),
          ],
          api.HermesSignInKind.password => [
            if (passwordProviders.length > 1) ...[
              DropdownButtonFormField<String>(
                initialValue: _provider ?? passwordProviders.first.name,
                decoration: InputDecoration(labelText: l10n.hermesProvider),
                items: [
                  for (final x in passwordProviders)
                    DropdownMenuItem(value: x.name, child: Text(x.displayName)),
                ],
                onChanged: _busy ? null : (v) => setState(() => _provider = v),
              ),
              const SizedBox(height: DsSpacing.m),
            ],
            LabeledField(
              fieldKey: const ValueKey('hermes-user'),
              label: l10n.hermesUsername,
              controller: _user,
              mono: true,
              enabled: !_busy,
            ),
            const SizedBox(height: DsSpacing.m),
            LabeledField(
              fieldKey: const ValueKey('hermes-password'),
              label: l10n.hermesPassword,
              controller: _password,
              obscureText: true,
              helperText: l10n.hermesPasswordHelp,
              enabled: !_busy,
            ),
            const SizedBox(height: DsSpacing.m),
            FilledButton(
              key: const ValueKey('hermes-password-sign-in'),
              onPressed: _busy ? null : _signInWithPassword,
              child: Text(l10n.hermesSignInButton),
            ),
          ],
          api.HermesSignInKind.browser => [
            if (browserProviders.isEmpty)
              Text(l10n.hermesNoBrowserSignIn, style: help)
            else ...[
              Text(l10n.hermesBrowserHelp, style: help),
              const SizedBox(height: DsSpacing.m),
              for (final x in browserProviders)
                Padding(
                  padding: const EdgeInsets.only(bottom: DsSpacing.s),
                  child: FilledButton(
                    key: ValueKey('hermes-browser-${x.name}'),
                    onPressed: _busy ? null : () => _signInWithBrowser(x.name),
                    child: Text(l10n.hermesBrowserButton(x.displayName)),
                  ),
                ),
              if (_waitingForBrowser)
                Text(l10n.hermesBrowserWaiting, style: help),
            ],
          ],
        },
      ],
    );
  }
}

/// One requirement: its state, and when it is not met what to do about it
/// (and the change the companion can make, behind a confirm).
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
                  api.FixHermesFix.apiServer => l10n.hermesFixApiServer,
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
