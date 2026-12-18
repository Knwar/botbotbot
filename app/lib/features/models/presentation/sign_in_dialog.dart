import 'dart:async';

import 'package:companion_api/companion_api.dart' as api;
import 'package:design_system/design_system.dart';
import 'package:flutter/services.dart' show Clipboard, ClipboardData;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../data/remote/management.dart';
import '../../../l10n/gen/app_localizations.dart';
import '../../shared/error_state_view.dart';

/// Signs the machine in to a provider with a device code: shows the code
/// and the page to enter it on, and asks the machine every few seconds
/// whether it went through. Pops true once signed in.
class SignInDialog extends ConsumerStatefulWidget {
  const SignInDialog({super.key, required this.provider, required this.name});

  final api.StartProviderSignInProvider provider;
  final String name;

  @override
  ConsumerState<SignInDialog> createState() => _SignInDialogState();
}

enum _Ended { expired, failed }

class _SignInDialogState extends ConsumerState<SignInDialog> {
  api.SignIn? _signIn;
  Object? _error;
  _Ended? _ended;
  String? _detail;
  Timer? _timer;
  DateTime? _deadline;

  @override
  void initState() {
    super.initState();
    unawaited(_start());
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _start() async {
    setState(() {
      _signIn = null;
      _error = null;
      _ended = null;
      _detail = null;
    });
    try {
      final s = await manage(
        () => ref
            .read(apiClientProvider)
            .startProviderSignIn(provider: widget.provider),
      );
      if (!mounted) return;
      _deadline = DateTime.now().add(Duration(seconds: s.expiresIn.round()));
      setState(() => _signIn = s);
      _schedule(s);
    } on Object catch (e) {
      if (mounted) setState(() => _error = e);
    }
  }

  void _schedule(api.SignIn s) {
    final seconds = s.pollInterval.round().clamp(1, 30);
    _timer = Timer(Duration(seconds: seconds), () => _poll(s));
  }

  Future<void> _poll(api.SignIn s) async {
    try {
      final status = await manage(
        () => ref
            .read(apiClientProvider)
            .pollProviderSignIn(
              provider: widget.provider,
              sessionId: s.sessionId,
            ),
      );
      if (!mounted) return;
      switch (status.status) {
        case api.SignInStatusStatus.approved:
          Navigator.pop(context, true);
        case api.SignInStatusStatus.pending:
          final deadline = _deadline;
          if (deadline != null && DateTime.now().isAfter(deadline)) {
            setState(() => _ended = _Ended.expired);
          } else {
            _schedule(s);
          }
        case api.SignInStatusStatus.expired:
          setState(() => _ended = _Ended.expired);
        case api.SignInStatusStatus.error || api.SignInStatusStatus.cancelled:
          setState(() {
            _ended = _Ended.failed;
            _detail = status.error;
          });
      }
    } on Object {
      // A dropped poll is tried again; the deadline still ends it.
      if (mounted) _schedule(s);
    }
  }

  Future<void> _copy(String text) async {
    await Clipboard.setData(ClipboardData(text: text));
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(AppLocalizations.of(context).controlCopied)),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final p = DsPalette.of(context);
    final s = _signIn;
    final error = _error;
    final ended = _ended;
    final Widget content;
    if (error != null) {
      content = SizedBox(
        width: double.maxFinite,
        height: 320,
        child: ErrorStateView(error: error, onRetry: _start),
      );
    } else if (ended != null) {
      content = Text(
        ended == _Ended.expired
            ? l10n.controlSignInExpired
            : _detail ?? l10n.controlSignInFailed,
      );
    } else if (s == null) {
      content = const SizedBox(
        height: 120,
        child: Center(child: CircularProgressIndicator()),
      );
    } else {
      content = Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(l10n.controlSignInStep1),
          const SizedBox(height: DsSpacing.s),
          Row(
            children: [
              Expanded(
                child: SelectableText(
                  s.verificationUrl,
                  style: DsTheme.mono(context, size: 13),
                ),
              ),
              IconButton(
                tooltip: l10n.controlCopy,
                icon: const Icon(Icons.copy_rounded),
                onPressed: () => _copy(s.verificationUrl),
              ),
            ],
          ),
          if (s.userCode != null) ...[
            const SizedBox(height: DsSpacing.s),
            Text(l10n.controlSignInStep2),
            const SizedBox(height: DsSpacing.s),
            Row(
              children: [
                Expanded(
                  child: SelectableText(
                    s.userCode!,
                    style: DsTheme.mono(
                      context,
                      size: 24,
                      weight: FontWeight.w500,
                    ).copyWith(color: p.accent),
                  ),
                ),
                IconButton(
                  tooltip: l10n.controlCopy,
                  icon: const Icon(Icons.copy_rounded),
                  onPressed: () => _copy(s.userCode!),
                ),
              ],
            ),
          ],
          const SizedBox(height: DsSpacing.m),
          Row(
            children: [
              const SizedBox.square(
                dimension: 16,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
              const SizedBox(width: DsSpacing.s),
              Expanded(
                child: Text(
                  l10n.controlSignInWaiting,
                  style: TextStyle(color: p.textMuted),
                ),
              ),
            ],
          ),
        ],
      );
    }
    return AlertDialog(
      title: Text(l10n.controlSignInTitle(widget.name)),
      content: content,
      actions: [
        if (ended != null)
          TextButton(onPressed: _start, child: Text(l10n.stateRetry)),
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: Text(l10n.controlCancel),
        ),
      ],
    );
  }
}
