import 'dart:async';

import 'package:companion_api/companion_api.dart' as api;
import 'package:design_system/design_system.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../data/remote/management.dart';
import '../../../l10n/gen/app_localizations.dart';
import '../../settings/presentation/control_widgets.dart';
import '../application/messaging_providers.dart';
import 'qr_code.dart';

/// Linking WhatsApp: Hermes's WhatsApp bridge shows a QR code, which
/// WhatsApp on the phone with the bot's number scans (Linked devices). Once
/// linked, Save turns WhatsApp on; people not allowed yet ask to pair and
/// show in Needs you.
class WhatsAppSetupScreen extends ConsumerStatefulWidget {
  const WhatsAppSetupScreen({
    super.key,
    required this.botId,
    this.relink = false,
  });

  final String botId;

  /// A number is linked already: unlink it and link again.
  final bool relink;

  static const pollEvery = Duration(seconds: 2);

  @override
  ConsumerState<WhatsAppSetupScreen> createState() =>
      _WhatsAppSetupScreenState();
}

class _WhatsAppSetupScreenState extends ConsumerState<WhatsAppSetupScreen> {
  var _mode = api.WhatsAppSetupStartMode.bot;
  api.WhatsAppSetup? _setup;
  var _busy = false;
  var _done = false;
  Timer? _poll;
  late final api.ApiClient _client;

  @override
  void initState() {
    super.initState();
    _client = ref.read(apiClientProvider);
  }

  @override
  void dispose() {
    _poll?.cancel();
    final s = _setup;
    if (s != null && !_done && s.status != 'connected') {
      unawaited(
        _client
            .cancelWhatsAppSetup(id: widget.botId, setupId: s.setupId)
            .then((_) {}, onError: (_) {}),
      );
    }
    super.dispose();
  }

  static bool _final(String status) =>
      const {'connected', 'error', 'expired', 'cancelled'}.contains(status);

  Future<void> _start() async {
    setState(() => _busy = true);
    try {
      final s = await manage(
        () => _client.startWhatsAppSetup(
          id: widget.botId,
          body: api.WhatsAppSetupStart(mode: _mode, reset: widget.relink),
        ),
      );
      if (!mounted) return;
      setState(() => _setup = s);
      if (!_final(s.status)) _schedule();
    } on Object catch (e) {
      if (mounted) showControlError(context, e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _schedule() {
    _poll?.cancel();
    _poll = Timer(WhatsAppSetupScreen.pollEvery, _check);
  }

  Future<void> _check() async {
    final s = _setup;
    if (s == null || !mounted) return;
    try {
      final now = await manage(
        () => _client.getWhatsAppSetup(id: widget.botId, setupId: s.setupId),
      );
      if (!mounted) return;
      setState(() => _setup = now);
      if (!_final(now.status)) _schedule();
    } on Object {
      if (mounted) _schedule();
    }
  }

  Future<void> _apply() async {
    final s = _setup;
    if (s == null) return;
    final l10n = AppLocalizations.of(context);
    setState(() => _busy = true);
    try {
      final r = await manage(
        () => _client.applyWhatsAppSetup(
          id: widget.botId,
          setupId: s.setupId,
          body: api.WhatsAppSetupApply(
            mode: _mode == api.WhatsAppSetupStartMode.selfChat
                ? api.WhatsAppSetupApplyMode.selfChat
                : api.WhatsAppSetupApplyMode.bot,
          ),
        ),
      );
      _done = true;
      if (r.restartNeeded) {
        ref.read(pendingRestartProvider.notifier).mark(widget.botId);
      }
      ref.invalidate(botMessagingProvider(widget.botId));
      if (!mounted) return;
      showControlDone(context, l10n.messagingWhatsappDone);
      Navigator.of(context).pop();
    } on Object catch (e) {
      if (mounted) showControlError(context, e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final p = DsPalette.of(context);
    final s = _setup;
    final muted = TextStyle(fontSize: 14, color: p.textMuted, height: 1.4);
    final children = <Widget>[];
    if (s == null) {
      children.addAll([
        Text(l10n.messagingWhatsappIntro, style: muted),
        const SizedBox(height: 16),
        DsSegmented<api.WhatsAppSetupStartMode>(
          segments: [
            DsSegment(
              api.WhatsAppSetupStartMode.bot,
              l10n.messagingWhatsappModeBot,
            ),
            DsSegment(
              api.WhatsAppSetupStartMode.selfChat,
              l10n.messagingWhatsappModeSelf,
            ),
          ],
          selected: _mode,
          onChanged: (m) => setState(() => _mode = m),
        ),
        const SizedBox(height: 10),
        Text(
          _mode == api.WhatsAppSetupStartMode.bot
              ? l10n.messagingWhatsappModeBotHelp
              : l10n.messagingWhatsappModeSelfHelp,
          style: muted,
        ),
        const SizedBox(height: 20),
        FilledButton(
          key: const ValueKey('whatsapp-start'),
          onPressed: _busy ? null : _start,
          child: Text(l10n.messagingWhatsappShowQr),
        ),
      ]);
    } else {
      switch (s.status) {
        case 'connected':
          children.addAll([
            DsCard(
              tone: DsTone.ok,
              child: Text(
                l10n.messagingWhatsappLinked(
                  [
                    ?s.accountName,
                    if (s.accountPhone case final phone?) '+$phone',
                  ].join(' · '),
                ),
                key: const ValueKey('whatsapp-linked'),
              ),
            ),
            const SizedBox(height: 10),
            Text(l10n.messagingWhatsappSaveHelp, style: muted),
            const SizedBox(height: 16),
            FilledButton(
              key: const ValueKey('whatsapp-apply'),
              onPressed: _busy ? null : _apply,
              child: Text(l10n.messagingSave),
            ),
          ]);
        case 'error' || 'expired' || 'cancelled':
          children.addAll([
            DsStateView(
              icon: s.status == 'error'
                  ? Icons.error_outline_rounded
                  : Icons.timer_off_outlined,
              title: s.status == 'error'
                  ? l10n.messagingWhatsappFailed
                  : l10n.messagingSetupExpired,
              message: s.error ?? l10n.messagingSetupExpiredMessage,
            ),
            FilledButton(
              key: const ValueKey('whatsapp-again'),
              onPressed: _busy ? null : _start,
              child: Text(l10n.messagingStartAgain),
            ),
          ]);
        default:
          final qr = s.qrPayload;
          children.addAll([
            if (qr == null || qr.isEmpty)
              Row(
                children: [
                  const SizedBox.square(
                    dimension: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(l10n.messagingWhatsappStarting, style: muted),
                  ),
                ],
              )
            else ...[
              Text(l10n.messagingWhatsappScanHelp, style: muted),
              const SizedBox(height: 16),
              Center(child: QrCode(qr, key: const ValueKey('whatsapp-qr'))),
              const SizedBox(height: 12),
              Text(l10n.messagingWhatsappSecondScreen, style: muted),
            ],
          ]);
      }
    }
    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.messagingWhatsappTitle),
        bottom: _busy
            ? const PreferredSize(
                preferredSize: Size.fromHeight(4),
                child: DsProgressBar(tone: DsTone.accent),
              )
            : null,
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
        children: children,
      ),
    );
  }
}
