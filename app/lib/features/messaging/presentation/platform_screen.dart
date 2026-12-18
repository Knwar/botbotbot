import 'package:companion_api/companion_api.dart' as api;
import 'package:design_system/design_system.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../data/remote/management.dart';
import '../../../l10n/gen/app_localizations.dart';
import '../../settings/presentation/control_widgets.dart';
import '../../shared/error_state_view.dart';
import '../application/messaging_providers.dart';
import '../domain/platform_copy.dart';
import 'allowlist_field.dart';
import 'messaging_widgets.dart';
import 'telegram_setup_screen.dart';
import 'whatsapp_setup_screen.dart';

/// One messaging platform of a bot: how it is doing (and a test), on or
/// off, its settings as Hermes describes them, who may message the bot on
/// it, and Remove. Secrets are never shown: a saved one stays as it is
/// unless something new is typed.
class PlatformScreen extends ConsumerStatefulWidget {
  const PlatformScreen({
    super.key,
    required this.botId,
    required this.platformId,
  });

  final String botId;
  final String platformId;

  @override
  ConsumerState<PlatformScreen> createState() => _PlatformScreenState();
}

class _PlatformScreenState extends ConsumerState<PlatformScreen> {
  final _text = <String, TextEditingController>{};
  final _lists = <String, List<String>>{};
  final _shown = <String>{};
  var _busy = false;
  api.MessagingTest? _test;

  api.ApiClient get _client => ref.read(apiClientProvider);

  @override
  void dispose() {
    for (final c in _text.values) {
      c.dispose();
    }
    super.dispose();
  }

  TextEditingController _controller(String key) =>
      _text.putIfAbsent(key, TextEditingController.new);

  List<String> _list(api.MessagingField f) =>
      _lists.putIfAbsent(f.key, () => splitList(f.value));

  bool _dirty(api.MessagingPlatform p) =>
      _text.values.any((c) => c.text.trim().isNotEmpty) ||
      p.fields.any(
        (f) =>
            f.list &&
            _lists.containsKey(f.key) &&
            _lists[f.key]!.join(',') != splitList(f.value).join(','),
      );

  Future<void> _run(Future<void> Function() call) async {
    setState(() => _busy = true);
    try {
      await call();
    } on Object catch (e) {
      if (mounted) showControlError(context, e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _saved(api.MessagingSaved r) {
    final l10n = AppLocalizations.of(context);
    if (r.restartNeeded) {
      ref.read(pendingRestartProvider.notifier).mark(widget.botId);
    }
    ref.invalidate(botMessagingProvider(widget.botId));
    showControlDone(
      context,
      r.state == 'not_configured'
          ? l10n.messagingSavedNeedsSetup
          : r.restartNeeded
          ? l10n.messagingSavedRestart
          : l10n.messagingSaved,
    );
  }

  Future<void> _setEnabled(bool on) => _run(() async {
    final r = await manage(
      () => _client.updateMessagingPlatform(
        id: widget.botId,
        platform: widget.platformId,
        body: api.MessagingPlatformUpdate(enabled: on),
      ),
    );
    if (mounted) _saved(r);
  });

  Future<void> _save(api.MessagingPlatform p) => _run(() async {
    final values = <String, String>{};
    final clear = <String>[];
    for (final f in p.fields) {
      if (f.list) {
        final now = _lists[f.key];
        if (now == null || now.join(',') == splitList(f.value).join(',')) {
          continue;
        }
        if (now.isEmpty) {
          clear.add(f.key);
        } else {
          values[f.key] = now.join(',');
        }
      } else {
        final v = _text[f.key]?.text.trim() ?? '';
        if (v.isNotEmpty) values[f.key] = v;
      }
    }
    final r = await manage(
      () => _client.updateMessagingPlatform(
        id: widget.botId,
        platform: widget.platformId,
        body: api.MessagingPlatformUpdate(
          values: values,
          clear: clear,
          // Setting a platform up for the first time turns it on.
          enabled: isConnected(p) ? null : true,
        ),
      ),
    );
    if (!mounted) return;
    for (final c in _text.values) {
      c.clear();
    }
    _lists.clear();
    _saved(r);
  });

  Future<void> _runTest() => _run(() async {
    final r = await manage(
      () => _client.testMessagingPlatform(
        id: widget.botId,
        platform: widget.platformId,
      ),
    );
    if (mounted) setState(() => _test = r);
  });

  Future<void> _remove(api.MessagingPlatform p) async {
    final l10n = AppLocalizations.of(context);
    final sure = await confirmControlAction(
      context,
      title: l10n.messagingRemoveTitle(p.name),
      message: l10n.messagingRemoveMessage,
      confirmLabel: l10n.messagingRemove,
    );
    if (!sure || !mounted) return;
    await _run(() async {
      final r = await manage(
        () => _client.removeMessagingPlatform(
          id: widget.botId,
          platform: widget.platformId,
        ),
      );
      if (r.restartNeeded) {
        ref.read(pendingRestartProvider.notifier).mark(widget.botId);
      }
      ref.invalidate(botMessagingProvider(widget.botId));
      if (mounted) {
        showControlDone(context, l10n.messagingRemoved(p.name));
        Navigator.of(context).pop();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final messaging = ref.watch(botMessagingProvider(widget.botId));
    final p = messaging.value?.platforms
        .where((x) => x.id == widget.platformId)
        .firstOrNull;
    return Scaffold(
      appBar: AppBar(
        title: Text(p?.name ?? platformName(widget.platformId)),
        bottom: _busy
            ? const PreferredSize(
                preferredSize: Size.fromHeight(4),
                child: DsProgressBar(tone: DsTone.accent),
              )
            : null,
      ),
      body: switch (messaging) {
        AsyncValue(:final value?) when p != null => _content(context, value, p),
        AsyncValue(value: _?) => DsStateView(
          icon: Icons.search_off_rounded,
          title: l10n.messagingPlatformGone,
        ),
        AsyncValue(:final error?) => ErrorStateView(
          error: error,
          onRetry: () => ref.invalidate(botMessagingProvider(widget.botId)),
        ),
        _ => DsStateView.loading(title: l10n.messagingLoading),
      },
    );
  }

  Widget _content(
    BuildContext context,
    api.Messaging m,
    api.MessagingPlatform p,
  ) {
    final l10n = AppLocalizations.of(context);
    final pal = DsPalette.of(context);
    final status = statusOf(p);
    final basic = [
      for (final f in p.fields)
        if (!f.advanced) f,
    ];
    final advanced = [
      for (final f in p.fields)
        if (f.advanced) f,
    ];
    final test = _test;
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
      children: [
        Row(
          children: [
            PlatformIcon(p.id, size: 44),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                platformHelp(l10n, p),
                style: TextStyle(
                  fontSize: 14,
                  color: pal.textMuted,
                  height: 1.4,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        if (restartPending(
          ref.watch(pendingRestartProvider),
          widget.botId,
          m,
        )) ...[
          RestartToApply(botId: widget.botId),
          const SizedBox(height: 10),
        ],
        DsCard(
          tone: statusTone(status),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      statusLabel(l10n, status),
                      key: const ValueKey('platform-status'),
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  OutlinedButton(
                    key: const ValueKey('platform-test'),
                    onPressed: _busy || !p.enabled ? null : _runTest,
                    child: Text(l10n.messagingTest),
                  ),
                ],
              ),
              if (p.errorMessage case final e? when e.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(e, style: TextStyle(color: pal.danger)),
                ),
              if (test != null)
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(
                    test.message,
                    key: const ValueKey('platform-test-result'),
                    style: TextStyle(
                      color: !test.ok
                          ? pal.danger
                          : test.posture == 'deny_all'
                          ? pal.warn
                          : pal.ok,
                    ),
                  ),
                ),
            ],
          ),
        ),
        DsNavRow(
          label: l10n.messagingOn,
          divider: false,
          trailing: DsSwitch(
            key: const ValueKey('platform-enabled'),
            value: p.enabled,
            label: l10n.messagingOn,
            onChanged: _busy ? null : _setEnabled,
          ),
        ),
        if (p.id == 'telegram')
          _GuidedButton(
            key: const ValueKey('platform-telegram-guided'),
            icon: Icons.qr_code_rounded,
            label: l10n.messagingTelegramGuided,
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => TelegramSetupScreen(botId: widget.botId),
              ),
            ),
          ),
        if (p.id == 'whatsapp')
          _GuidedButton(
            key: const ValueKey('platform-whatsapp-guided'),
            icon: Icons.qr_code_rounded,
            label: p.whatsappMode == null
                ? l10n.messagingWhatsappLink
                : l10n.messagingWhatsappRelink,
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => WhatsAppSetupScreen(
                  botId: widget.botId,
                  relink: p.whatsappMode != null,
                ),
              ),
            ),
          ),
        if (basic.isNotEmpty) DsSectionLabel(l10n.messagingSettings),
        for (final f in basic) _field(context, f),
        if (advanced.isNotEmpty)
          Theme(
            data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
            child: ExpansionTile(
              key: const ValueKey('platform-advanced'),
              tilePadding: EdgeInsets.zero,
              childrenPadding: EdgeInsets.zero,
              title: Text(l10n.messagingMoreSettings),
              children: [for (final f in advanced) _field(context, f)],
            ),
          ),
        if (p.fields.isNotEmpty) ...[
          const SizedBox(height: 16),
          FilledButton(
            key: const ValueKey('platform-save'),
            onPressed: _busy || !_dirty(p) ? null : () => _save(p),
            child: Text(l10n.messagingSave),
          ),
        ],
        const SizedBox(height: 8),
        if (p.docsUrl case final url?)
          TextButton.icon(
            onPressed: () =>
                launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication),
            icon: const Icon(Icons.open_in_new_rounded, size: 18),
            label: Text(l10n.messagingDocs),
          ),
        if (isConnected(p))
          TextButton(
            key: const ValueKey('platform-remove'),
            style: TextButton.styleFrom(foregroundColor: pal.danger),
            onPressed: _busy ? null : () => _remove(p),
            child: Text(l10n.messagingRemove),
          ),
      ],
    );
  }

  Widget _field(BuildContext context, api.MessagingField f) {
    final l10n = AppLocalizations.of(context);
    final pal = DsPalette.of(context);
    final help = [
      if (f.description.isNotEmpty) f.description,
      if (f.help.isNotEmpty) f.help,
    ].join(' ');
    final Widget input;
    if (f.list) {
      input = AllowlistField(
        key: ValueKey('field-${f.key}'),
        entries: _list(f),
        onChanged: (v) => setState(() => _lists[f.key] = v),
      );
    } else {
      final shown = _shown.contains(f.key);
      input = TextField(
        key: ValueKey('field-${f.key}'),
        controller: _controller(f.key),
        obscureText: f.secret && !shown,
        autocorrect: false,
        enableSuggestions: false,
        onChanged: (_) => setState(() {}),
        style: DsTheme.mono(context, size: 15),
        decoration: InputDecoration(
          hintText: f.set2
              ? (f.secret
                    ? l10n.messagingSecretSaved
                    : l10n.messagingValueSaved)
              : null,
          suffixIcon: f.secret
              ? IconButton(
                  tooltip: shown ? l10n.messagingHide : l10n.messagingShow,
                  icon: Icon(
                    shown
                        ? Icons.visibility_off_outlined
                        : Icons.visibility_outlined,
                  ),
                  onPressed: () => setState(
                    () => shown ? _shown.remove(f.key) : _shown.add(f.key),
                  ),
                )
              : null,
        ),
      );
    }
    return Padding(
      padding: const EdgeInsets.only(top: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            f.required2 ? l10n.messagingRequiredLabel(f.label) : f.label,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w500,
              color: pal.textMuted,
            ),
          ),
          const SizedBox(height: 6),
          input,
          if (f.list)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text(
                l10n.messagingAllowlistHelp,
                style: TextStyle(fontSize: 12, color: pal.textMuted),
              ),
            ),
          if (help.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text(
                help,
                style: TextStyle(fontSize: 12, color: pal.textMuted),
              ),
            ),
          if (f.url case final url? when url.isNotEmpty)
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton(
                style: TextButton.styleFrom(padding: EdgeInsets.zero),
                onPressed: () => launchUrl(
                  Uri.parse(url),
                  mode: LaunchMode.externalApplication,
                ),
                child: Text(l10n.messagingWhereToGet),
              ),
            ),
        ],
      ),
    );
  }
}

class _GuidedButton extends StatelessWidget {
  const _GuidedButton({
    super.key,
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 8),
    child: OutlinedButton.icon(
      onPressed: onTap,
      icon: Icon(icon),
      label: Text(label),
    ),
  );
}
