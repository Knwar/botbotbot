import 'dart:async';

import 'package:companion_api/companion_api.dart' as api;
import 'package:design_system/design_system.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router.dart';
import '../../../data/remote/management.dart';
import '../../../l10n/gen/app_localizations.dart';
import '../../messaging/presentation/telegram_setup_screen.dart'
    show openLinkProvider;
import '../../settings/presentation/control_widgets.dart';
import '../../shared/error_state_view.dart';
import '../application/integrations_providers.dart';
import 'integrations_widgets.dart';

/// One tool of a bot (Hermes's toolset setup): choose the provider, give it
/// its keys (masked, never sent back), pick a model where the tool has
/// some, and run the provider's install step with its progress.
class ToolsetScreen extends ConsumerStatefulWidget {
  const ToolsetScreen({super.key, required this.botId, required this.toolset});

  final String botId;
  final String toolset;

  /// How often an install step's progress is read.
  static const pollEvery = Duration(seconds: 2);

  @override
  ConsumerState<ToolsetScreen> createState() => _ToolsetScreenState();
}

enum _WebUse { both, search, extract }

class _ToolsetScreenState extends ConsumerState<ToolsetScreen> {
  bool _allBots = false;
  _WebUse _webUse = _WebUse.both;
  bool _busy = false;
  final _keys = <String, TextEditingController>{};
  api.ToolsetSetup? _setup;
  Timer? _poll;

  (String, String) get _id => (widget.botId, widget.toolset);
  api.ApiClient get _client => ref.read(apiClientProvider);

  @override
  void dispose() {
    _poll?.cancel();
    for (final c in _keys.values) {
      c.dispose();
    }
    super.dispose();
  }

  TextEditingController _key(String k) =>
      _keys.putIfAbsent(k, TextEditingController.new);

  Future<void> _run(Future<void> Function() call) async {
    setState(() => _busy = true);
    try {
      await call();
      ref.invalidate(botToolProvider(_id));
      ref.invalidate(botToolsProvider(widget.botId));
      await ref.read(botToolProvider(_id).future);
    } on Object catch (e) {
      if (mounted) showControlError(context, e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _choose(api.ToolProvider p) => _run(() async {
    final r = await manage(
      () => _client.setBotToolProvider(
        id: widget.botId,
        toolset: widget.toolset,
        body: api.SetBotToolProviderRequest(
          provider: p.name,
          capability: switch (_webUse) {
            _WebUse.both => null,
            _WebUse.search => api.SetBotToolProviderRequestCapability.search,
            _WebUse.extract => api.SetBotToolProviderRequestCapability.extract,
          },
          allBots: _allBots ? true : null,
        ),
      ),
    );
    if (r.needsSubscription && mounted) {
      showControlDone(
        context,
        AppLocalizations.of(context).integToolNeedsSubscription,
      );
    }
  });

  Future<void> _saveKeys(api.ToolProvider p) => _run(() async {
    final values = {
      for (final k in p.keys)
        if (_key(k.key).text.trim().isNotEmpty) k.key: _key(k.key).text.trim(),
    };
    if (values.isEmpty) return;
    await manage(
      () => _client.setBotToolKeys(
        id: widget.botId,
        toolset: widget.toolset,
        body: api.SetBotToolKeysRequest(
          values: values,
          allBots: _allBots ? true : null,
        ),
      ),
    );
    for (final k in p.keys) {
      _key(k.key).clear();
    }
    if (mounted) {
      showControlDone(context, AppLocalizations.of(context).integKeysSaved);
    }
  });

  Future<void> _setModel(String model) => _run(
    () => manage(
      () => _client.setBotToolModel(
        id: widget.botId,
        toolset: widget.toolset,
        body: api.SetBotToolModelRequest(
          model: model,
          allBots: _allBots ? true : null,
        ),
      ),
    ),
  );

  Future<void> _install(String key) async {
    setState(() => _busy = true);
    try {
      final s = await manage(
        () => _client.startBotToolSetup(
          id: widget.botId,
          toolset: widget.toolset,
          body: api.StartBotToolSetupRequest(key: key),
        ),
      );
      if (!mounted) return;
      setState(() => _setup = s);
      _poll?.cancel();
      _poll = Timer.periodic(ToolsetScreen.pollEvery, (_) => _read());
    } on Object catch (e) {
      if (mounted) showControlError(context, e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _read() async {
    try {
      final s = await manage(
        () =>
            _client.getBotToolSetup(id: widget.botId, toolset: widget.toolset),
      );
      if (!mounted) return;
      setState(() => _setup = s);
      if (!s.running) {
        _poll?.cancel();
        ref.invalidate(botToolProvider(_id));
      }
    } on Object {
      // A missed read: the next tick tries again.
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final value = ref.watch(botToolProvider(_id));
    return Scaffold(
      appBar: AppBar(title: Text(value.value?.label ?? widget.toolset)),
      body: switch (value) {
        AsyncError(:final error) when !value.hasValue => ErrorStateView(
          error: error,
          onRetry: () => ref.invalidate(botToolProvider(_id)),
        ),
        AsyncData(value: final t) ||
        AsyncLoading(value: final t?) => _body(context, t),
        _ => DsStateView.loading(title: l10n.stateLoading),
      },
    );
  }

  String _status(AppLocalizations l10n, api.ToolProvider p) =>
      p.needsSubscription
      ? l10n.integToolNeedsSubscription
      : switch (p.status) {
          api.ToolProviderStatus.ready => l10n.integProviderReady,
          api.ToolProviderStatus.needsKeys => l10n.integProviderNeedsKeys,
          api.ToolProviderStatus.needsAuth => l10n.integProviderNeedsAuth,
          api.ToolProviderStatus.needsSetup => l10n.integProviderNeedsSetup,
          _ => '',
        };

  Widget _body(BuildContext context, api.ToolsetDetail t) {
    final l10n = AppLocalizations.of(context);
    final p = DsPalette.of(context);
    final active = t.providers.where((x) => x.active).firstOrNull;
    final web = t.name == 'web';
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, DsSpacing.l),
      children: [
        if (t.description.isNotEmpty)
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 4, 4, 0),
            child: Text(
              t.description,
              style: TextStyle(fontSize: 14, color: p.textMuted),
            ),
          ),
        ControlRow(
          title: l10n.integApplyAllBots,
          subtitle: l10n.integApplyAllBotsHint,
          trailing: DsSwitch(
            value: _allBots,
            label: l10n.integApplyAllBots,
            onChanged: (v) => setState(() => _allBots = v),
          ),
        ),
        if (web) ...[
          DsSectionLabel(l10n.integWebUse),
          DsSegmented<_WebUse>(
            segments: [
              DsSegment(_WebUse.both, l10n.integWebBoth),
              DsSegment(_WebUse.search, l10n.integWebSearch),
              DsSegment(_WebUse.extract, l10n.integWebExtract),
            ],
            selected: _webUse,
            onChanged: (u) => setState(() => _webUse = u),
          ),
          if (t.searchBackend != null || t.extractBackend != null)
            FieldHelp(
              l10n.integWebBackends(
                t.searchBackend ?? l10n.integAuto,
                t.extractBackend ?? l10n.integAuto,
              ),
            ),
        ],
        DsSectionLabel(l10n.integProvider),
        for (final pr in t.providers)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: DsCard(
              key: ValueKey('provider-${pr.name}'),
              tone: pr.active ? DsTone.accent : DsTone.neutral,
              onTap: _busy || (pr.active && !web) ? null : () => _choose(pr),
              child: Row(
                children: [
                  Icon(
                    pr.active
                        ? Icons.radio_button_checked
                        : Icons.radio_button_unchecked,
                    color: pr.active ? p.accent : p.textMuted,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Wrap(
                          spacing: 8,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            Text(
                              pr.name,
                              style: const TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            if (pr.badge.isNotEmpty)
                              DsTag(pr.badge, tone: DsTone.neutral),
                          ],
                        ),
                        if (pr.tag.isNotEmpty)
                          Text(
                            pr.tag,
                            style: TextStyle(fontSize: 13, color: p.textMuted),
                          ),
                        if (_status(l10n, pr).isNotEmpty)
                          Text(
                            _status(l10n, pr),
                            style: TextStyle(
                              fontSize: 12,
                              color:
                                  pr.status == api.ToolProviderStatus.ready &&
                                      !pr.needsSubscription
                                  ? p.ok
                                  : p.warn,
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        if (active != null && active.keys.isNotEmpty) ..._keysSection(active),
        if (active != null && active.needsSubscription)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: OutlinedButton(
              onPressed: () => context.push(Routes.models),
              child: Text(l10n.integOpenModels),
            ),
          ),
        if (active?.postSetup != null) ..._setupSection(active!),
        if (t.models != null && t.models!.options.isNotEmpty)
          ..._modelsSection(t.models!),
      ],
    );
  }

  List<Widget> _keysSection(api.ToolProvider pr) {
    final l10n = AppLocalizations.of(context);
    return [
      DsSectionLabel(l10n.integKeys(pr.name)),
      for (final k in pr.keys) ...[
        FieldLabel(k.label.isEmpty ? k.key : k.label),
        SecretField(
          key: ValueKey('key-${k.key}'),
          controller: _key(k.key),
          saved: k.set2,
          onChanged: (_) => setState(() {}),
        ),
        if (k.url != null)
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton(
              onPressed: () => ref.read(openLinkProvider)(Uri.parse(k.url!)),
              child: Text(l10n.integGetKey),
            ),
          ),
      ],
      const SizedBox(height: 8),
      FilledButton(
        key: const ValueKey('save-keys'),
        onPressed:
            _busy || pr.keys.every((k) => _key(k.key).text.trim().isEmpty)
            ? null
            : () => _saveKeys(pr),
        child: Text(l10n.controlSave),
      ),
    ];
  }

  List<Widget> _setupSection(api.ToolProvider pr) {
    final l10n = AppLocalizations.of(context);
    final s = _setup;
    final running = s?.running ?? false;
    return [
      DsSectionLabel(l10n.integInstall),
      Text(
        pr.status == api.ToolProviderStatus.needsSetup
            ? l10n.integInstallNeeded(pr.name)
            : l10n.integInstallAgain(pr.name),
        style: TextStyle(fontSize: 13, color: DsPalette.of(context).textMuted),
      ),
      const SizedBox(height: 8),
      if (running) ...[const DsProgressBar(), const SizedBox(height: 8)],
      if (s != null && s.lines.isNotEmpty)
        DsCard(
          child: Text(
            s.lines.join('\n'),
            style: DsTheme.mono(context, size: 12),
          ),
        ),
      if (s != null && !s.running && s.exitCode != null)
        FieldHelp(
          s.exitCode == 0 ? l10n.integInstallDone : l10n.integInstallFailed,
        ),
      const SizedBox(height: 8),
      OutlinedButton(
        key: const ValueKey('run-setup'),
        onPressed: _busy || running ? null : () => _install(pr.postSetup!),
        child: Text(running ? l10n.integInstalling : l10n.integInstall),
      ),
    ];
  }

  List<Widget> _modelsSection(api.ToolModels m) {
    final l10n = AppLocalizations.of(context);
    final current = m.current ?? m.default2;
    return [
      DsSectionLabel(l10n.integModel),
      for (final (i, o) in m.options.indexed)
        ControlRow(
          key: ValueKey('model-${o.id}'),
          title: o.name.isEmpty ? o.id : o.name,
          subtitle: [
            o.id,
            if (o.speed.isNotEmpty) o.speed,
            if (o.price.isNotEmpty) o.price,
          ].join(' · '),
          divider: i != m.options.length - 1,
          onTap: _busy || o.id == current ? null : () => _setModel(o.id),
          trailing: Icon(
            o.id == current
                ? Icons.radio_button_checked
                : Icons.radio_button_unchecked,
            color: o.id == current
                ? DsPalette.of(context).accent
                : DsPalette.of(context).textMuted,
          ),
        ),
    ];
  }
}
