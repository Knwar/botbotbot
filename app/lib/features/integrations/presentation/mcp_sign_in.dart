import 'dart:async';

import 'package:companion_api/companion_api.dart' as api;
import 'package:design_system/design_system.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router.dart';
import '../../../data/remote/companion_gateway.dart';
import '../../../data/remote/management.dart';
import '../../../l10n/gen/app_localizations.dart';
import '../../capabilities/application/capabilities_providers.dart';
import '../../messaging/presentation/telegram_setup_screen.dart'
    show openLinkProvider;

/// How often a sign-in's state is read while the browser is open.
const mcpSignInPollEvery = Duration(seconds: 2);

/// Signs [bot] in to the MCP server [name] (OAuth): starts the sign-in on
/// the machine, opens the provider's page in the browser, and waits for the
/// machine to get the answer. True once signed in.
Future<bool> signInToMcpServer(
  BuildContext context, {
  required String name,
  required String bot,
}) async {
  final ok = await showDialog<bool>(
    context: context,
    barrierDismissible: false,
    builder: (_) => _SignInDialog(name: name, bot: bot),
  );
  return ok ?? false;
}

class _SignInDialog extends ConsumerStatefulWidget {
  const _SignInDialog({required this.name, required this.bot});

  final String name;
  final String bot;

  @override
  ConsumerState<_SignInDialog> createState() => _SignInDialogState();
}

class _SignInDialogState extends ConsumerState<_SignInDialog> {
  api.McpSignIn? _flow;
  Object? _error;
  Timer? _poll;

  api.ApiClient get _client => ref.read(apiClientProvider);

  @override
  void initState() {
    super.initState();
    unawaited(_start());
  }

  @override
  void dispose() {
    _poll?.cancel();
    super.dispose();
  }

  Future<void> _start() async {
    try {
      final f = await manage(
        () => _client.startMcpSignIn(
          name: widget.name,
          body: api.StartMcpSignInRequest(bot: widget.bot),
        ),
      );
      if (!mounted) return;
      setState(() => _flow = f);
      if (f.authorizationUrl != null) await _open();
      _poll = Timer.periodic(mcpSignInPollEvery, (_) => _read());
    } on Object catch (e) {
      if (mounted) setState(() => _error = e);
    }
  }

  Future<void> _open() async {
    final url = _flow?.authorizationUrl;
    if (url != null) await ref.read(openLinkProvider)(Uri.parse(url));
  }

  Future<void> _read() async {
    final f = _flow;
    if (f == null) return;
    try {
      final next = await manage(
        () => _client.getMcpSignIn(
          name: widget.name,
          flowId: f.flowId,
          bot: f.bot,
        ),
      );
      if (!mounted) return;
      setState(
        () => _flow = next.authorizationUrl == null
            ? next.copyWith(authorizationUrl: f.authorizationUrl)
            : next,
      );
      if (next.status == api.McpSignInStatus.approved ||
          next.status == api.McpSignInStatus.error) {
        _poll?.cancel();
        ref.invalidate(mcpServersProvider);
      }
    } on Object catch (e) {
      _poll?.cancel();
      if (mounted) setState(() => _error = e);
    }
  }

  Future<void> _cancel() async {
    _poll?.cancel();
    final f = _flow;
    if (f != null && f.status != api.McpSignInStatus.approved) {
      try {
        await manage(
          () => _client.cancelMcpSignIn(
            name: widget.name,
            flowId: f.flowId,
            bot: f.bot,
          ),
        );
      } on Object {
        // The sign-in expires on the machine anyway.
      }
    }
    if (mounted) Navigator.pop(context, false);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final p = DsPalette.of(context);
    final f = _flow;
    final done = f?.status == api.McpSignInStatus.approved;
    final failed = _error != null || f?.status == api.McpSignInStatus.error;
    final String text;
    if (_error != null) {
      final e = _error;
      text = e is RejectedError && e.detail != null
          ? e.detail!
          : l10n.integSignInFailed;
    } else if (f == null) {
      text = l10n.integSignInStarting;
    } else {
      text = switch (f.status) {
        api.McpSignInStatus.approved => l10n.integSignInDone(widget.name),
        api.McpSignInStatus.error => f.error ?? l10n.integSignInFailed,
        _ => l10n.integSignInWaiting,
      };
    }
    return AlertDialog(
      title: Text(l10n.integSignInTitle(widget.name)),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            text,
            key: const ValueKey('sign-in-state'),
            style: TextStyle(color: failed ? p.danger : null),
          ),
          if (!done && !failed) ...[
            const SizedBox(height: 12),
            const DsProgressBar(),
          ],
        ],
      ),
      actions: [
        // An existing Hermes: the user has not allowed the change yet.
        if (_error case RejectedError(code: 'consent_required'))
          TextButton(
            key: const ValueKey('sign-in-your-hermes'),
            onPressed: () {
              Navigator.pop(context, false);
              GoRouter.of(context).push(Routes.yourHermes);
            },
            child: Text(l10n.hermesTitle),
          ),
        if (!done && !failed && f?.authorizationUrl != null)
          TextButton(onPressed: _open, child: Text(l10n.integSignInOpen)),
        if (done)
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(l10n.controlDone),
          )
        else
          TextButton(onPressed: _cancel, child: Text(l10n.controlCancel)),
      ],
    );
  }
}
