import 'dart:async';

import 'package:companion_api/companion_api.dart' as api;
import 'package:design_system/design_system.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../data/remote/management.dart';
import '../../../l10n/gen/app_localizations.dart';
import '../../bots/application/bots_providers.dart';
import '../../bots/presentation/labeled_field.dart';
import '../../settings/presentation/control_widgets.dart';
import '../application/messaging_providers.dart';
import 'allowlist_field.dart';
import 'qr_code.dart';

/// Opens a link in the app that handles it (Telegram). A provider so tests
/// see the link instead of leaving the app.
final openLinkProvider = Provider<Future<bool> Function(Uri)>(
  (ref) =>
      (uri) => launchUrl(uri, mode: LaunchMode.externalApplication),
);

/// Telegram's guided setup: Telegram makes a new bot for you (no BotFather
/// token to copy). Open the link in Telegram, or scan the code from another
/// device, confirm there, then choose who may message the bot.
class TelegramSetupScreen extends ConsumerStatefulWidget {
  const TelegramSetupScreen({super.key, required this.botId});

  final String botId;

  /// How often the setup is checked while Telegram is open.
  static const pollEvery = Duration(seconds: 2);

  @override
  ConsumerState<TelegramSetupScreen> createState() =>
      _TelegramSetupScreenState();
}

class _TelegramSetupScreenState extends ConsumerState<TelegramSetupScreen> {
  final _name = TextEditingController();
  api.TelegramSetup? _setup;
  api.TelegramSetupStatus? _status;
  List<String> _allowed = const [];
  var _busy = false;
  var _done = false;
  Timer? _poll;

  /// Read once: the screen still cancels its setup while it is disposed.
  late final api.ApiClient _client;

  @override
  void initState() {
    super.initState();
    _client = ref.read(apiClientProvider);
    // The bot's own name, once known, unless something was typed already.
    ref.listenManual(botProvider(widget.botId), (_, bot) {
      final name = bot.value?.displayName;
      if (name != null && _name.text.isEmpty) _name.text = name;
    }, fireImmediately: true);
  }

  @override
  void dispose() {
    _poll?.cancel();
    _name.dispose();
    final setup = _setup;
    if (setup != null && !_done) {
      // Best effort: Hermes lets an abandoned setup expire anyway.
      unawaited(
        _client
            .cancelTelegramSetup(id: widget.botId, setupId: setup.setupId)
            .then((_) {}, onError: (_) {}),
      );
    }
    super.dispose();
  }

  Future<void> _start() async {
    setState(() => _busy = true);
    try {
      final s = await manage(
        () => _client.startTelegramSetup(
          id: widget.botId,
          body: api.TelegramSetupStart(botName: _name.text.trim()),
        ),
      );
      if (!mounted) return;
      setState(() {
        _setup = s;
        _status = null;
      });
      _schedule();
    } on Object catch (e) {
      if (mounted) showControlError(context, e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _schedule() {
    _poll?.cancel();
    _poll = Timer(TelegramSetupScreen.pollEvery, _check);
  }

  Future<void> _check() async {
    final setup = _setup;
    if (setup == null || !mounted) return;
    try {
      final s = await manage(
        () =>
            _client.getTelegramSetup(id: widget.botId, setupId: setup.setupId),
      );
      if (!mounted) return;
      setState(() {
        _status = s;
        if (s.status == api.TelegramSetupStatusStatus.ready &&
            _allowed.isEmpty &&
            s.ownerUserId != null) {
          _allowed = [s.ownerUserId!];
        }
      });
      if (s.status == api.TelegramSetupStatusStatus.waiting) _schedule();
    } on Object {
      // A blip: keep waiting.
      if (mounted) _schedule();
    }
  }

  Future<void> _apply() async {
    final setup = _setup;
    if (setup == null) return;
    final l10n = AppLocalizations.of(context);
    setState(() => _busy = true);
    try {
      final r = await manage(
        () => _client.applyTelegramSetup(
          id: widget.botId,
          setupId: setup.setupId,
          body: api.TelegramSetupApply(allowedUserIds: _allowed),
        ),
      );
      _done = true;
      if (r.restartNeeded) {
        ref.read(pendingRestartProvider.notifier).mark(widget.botId);
      }
      ref.invalidate(botMessagingProvider(widget.botId));
      if (!mounted) return;
      showControlDone(
        context,
        l10n.messagingTelegramDone(r.botUsername ?? _status?.botUsername ?? ''),
      );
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
    final setup = _setup;
    final status = _status?.status;
    final muted = TextStyle(fontSize: 14, color: p.textMuted, height: 1.4);
    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.messagingTelegramTitle),
        bottom: _busy
            ? const PreferredSize(
                preferredSize: Size.fromHeight(4),
                child: DsProgressBar(tone: DsTone.accent),
              )
            : null,
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
        children: [
          if (setup == null) ...[
            Text(l10n.messagingTelegramIntro, style: muted),
            const SizedBox(height: 16),
            LabeledField(
              fieldKey: const ValueKey('telegram-bot-name'),
              label: l10n.messagingTelegramBotName,
              controller: _name,
            ),
            const SizedBox(height: 16),
            FilledButton(
              key: const ValueKey('telegram-start'),
              onPressed: _busy ? null : _start,
              child: Text(l10n.messagingTelegramStart),
            ),
          ] else if (status == api.TelegramSetupStatusStatus.expired) ...[
            DsStateView(
              icon: Icons.timer_off_outlined,
              title: l10n.messagingSetupExpired,
              message: l10n.messagingSetupExpiredMessage,
            ),
            FilledButton(
              onPressed: _busy ? null : _start,
              child: Text(l10n.messagingStartAgain),
            ),
          ] else if (status == api.TelegramSetupStatusStatus.ready) ...[
            DsCard(
              tone: DsTone.ok,
              child: Text(
                l10n.messagingTelegramReady(_status?.botUsername ?? ''),
                key: const ValueKey('telegram-ready'),
              ),
            ),
            DsSectionLabel(l10n.messagingWhoCanMessage),
            Text(l10n.messagingTelegramAllowedHelp, style: muted),
            const SizedBox(height: 8),
            AllowlistField(
              entries: _allowed,
              onChanged: (v) => setState(() => _allowed = v),
            ),
            const SizedBox(height: 16),
            FilledButton(
              key: const ValueKey('telegram-apply'),
              onPressed: _busy || _allowed.isEmpty ? null : _apply,
              child: Text(l10n.messagingSave),
            ),
          ] else ...[
            Text(l10n.messagingTelegramOpenHelp, style: muted),
            const SizedBox(height: 16),
            FilledButton.icon(
              key: const ValueKey('telegram-open'),
              onPressed: () =>
                  ref.read(openLinkProvider)(Uri.parse(setup.deepLink)),
              icon: const Icon(Icons.open_in_new_rounded),
              label: Text(l10n.messagingTelegramOpen),
            ),
            const SizedBox(height: 20),
            Text(l10n.messagingTelegramScanHelp, style: muted),
            const SizedBox(height: 12),
            Center(child: QrCode(setup.qrPayload)),
            const SizedBox(height: 20),
            Row(
              children: [
                const SizedBox.square(
                  dimension: 16,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(l10n.messagingTelegramWaiting, style: muted),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
