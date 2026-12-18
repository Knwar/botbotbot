import 'package:companion_api/companion_api.dart' as api;
import 'package:design_system/design_system.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../data/remote/management.dart';
import '../../../l10n/gen/app_localizations.dart';
import '../../messaging/presentation/telegram_setup_screen.dart'
    show openLinkProvider;
import '../../settings/presentation/control_widgets.dart';
import '../../shared/error_state_view.dart';
import '../application/integrations_providers.dart';
import 'integrations_widgets.dart';

/// A memory provider's setup for a bot: install what it needs, fill in its
/// settings (secrets masked, never sent back), and save, which also puts it
/// in use. Takes a gateway restart.
class MemoryProviderScreen extends ConsumerStatefulWidget {
  const MemoryProviderScreen({
    super.key,
    required this.botId,
    required this.name,
  });

  final String botId;
  final String name;

  @override
  ConsumerState<MemoryProviderScreen> createState() =>
      _MemoryProviderScreenState();
}

class _MemoryProviderScreenState extends ConsumerState<MemoryProviderScreen> {
  final _edits = <String, String>{};
  final _controllers = <String, TextEditingController>{};
  bool _busy = false;
  api.MemoryProviderSetup? _setup;

  (String, String) get _id => (widget.botId, widget.name);
  api.ApiClient get _client => ref.read(apiClientProvider);

  @override
  void dispose() {
    for (final c in _controllers.values) {
      c.dispose();
    }
    super.dispose();
  }

  TextEditingController _controller(api.MemoryField f) =>
      _controllers.putIfAbsent(
        f.key,
        () => TextEditingController(
          text: f.kind == api.MemoryFieldKind.secret ? '' : f.value ?? '',
        ),
      );

  void _edit(String key, String value) => setState(() => _edits[key] = value);

  Future<void> _install() async {
    setState(() => _busy = true);
    try {
      final r = await manage(
        () => _client.setupMemoryProvider(
          id: widget.botId,
          name: widget.name,
          body: const api.SetupMemoryProviderRequest(),
        ),
      );
      if (!mounted) return;
      setState(() => _setup = r);
      ref.invalidate(memoryProvidersProvider(widget.botId));
    } on Object catch (e) {
      if (mounted) showControlError(context, e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _save(api.MemoryProviderConfig cfg) async {
    final l10n = AppLocalizations.of(context);
    setState(() => _busy = true);
    try {
      final r = await manage(
        () => _client.saveMemoryProvider(
          id: widget.botId,
          name: widget.name,
          body: api.MemoryProviderValues(
            values: memoryChanges(cfg.fields, _edits),
          ),
        ),
      );
      if (r.restartRequired) {
        ref.read(integrationsRestartProvider.notifier).mark();
      }
      ref
        ..invalidate(memoryProvidersProvider(widget.botId))
        ..invalidate(memoryProviderConfigProvider(_id));
      if (mounted) showControlDone(context, l10n.integMemorySaved(cfg.label));
    } on Object catch (e) {
      if (mounted) showControlError(context, e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final value = ref.watch(memoryProviderConfigProvider(_id));
    return Scaffold(
      appBar: AppBar(title: Text(value.value?.label ?? widget.name)),
      body: switch (value) {
        AsyncError(:final error) when !value.hasValue => ErrorStateView(
          error: error,
          onRetry: () => ref.invalidate(memoryProviderConfigProvider(_id)),
        ),
        AsyncData(value: final cfg) ||
        AsyncLoading(value: final cfg?) => _body(context, cfg),
        _ => DsStateView.loading(title: l10n.stateLoading),
      },
    );
  }

  Widget _body(BuildContext context, api.MemoryProviderConfig cfg) {
    final l10n = AppLocalizations.of(context);
    final p = DsPalette.of(context);
    final list = ref.watch(memoryProvidersProvider(widget.botId)).value;
    final info = list?.providers
        .where((x) => x.name == widget.name)
        .firstOrNull;
    final inUse = list?.active == widget.name;
    final shown = visibleMemoryFields(cfg.fields, {
      for (final f in cfg.fields) f.key: memoryFieldValue(f, _edits),
    });
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, DsSpacing.l),
      children: [
        const IntegrationsRestartCard(),
        if (inUse)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Align(
              alignment: Alignment.centerLeft,
              child: DsTag(l10n.integInUse, tone: DsTone.ok),
            ),
          ),
        if (info != null && info.hasSetupSteps) ...[
          DsSectionLabel(l10n.integMemoryDependencies),
          Text(
            info.dependenciesInstalled
                ? l10n.integMemoryDependenciesOk
                : l10n.integMemoryDependenciesMissing,
            style: TextStyle(
              fontSize: 13,
              color: info.dependenciesInstalled ? p.textMuted : p.warn,
            ),
          ),
          if (_busy && _setup == null) ...[
            const SizedBox(height: 8),
            const DsProgressBar(),
          ],
          if (_setup != null)
            for (final s in _setup!.steps)
              ControlRow(
                key: ValueKey('step-${s.name}'),
                title: s.name,
                monoTitle: true,
                subtitle: [s.status, ?s.detail].join('\n'),
                subtitleColor: s.status == 'failed' ? p.danger : null,
              ),
          const SizedBox(height: 8),
          OutlinedButton(
            key: const ValueKey('memory-install'),
            onPressed: _busy ? null : _install,
            child: Text(
              info.dependenciesInstalled
                  ? l10n.integMemoryReinstall
                  : l10n.integMemoryInstall,
            ),
          ),
        ],
        if (shown.isNotEmpty) DsSectionLabel(l10n.integMemorySettings),
        for (final f in shown) ..._field(context, f),
        const SizedBox(height: 20),
        FilledButton(
          key: const ValueKey('memory-save'),
          onPressed: _busy ? null : () => _save(cfg),
          child: Text(l10n.integMemorySaveUse),
        ),
        FieldHelp(l10n.integMemorySaveHint),
      ],
    );
  }

  List<Widget> _field(BuildContext context, api.MemoryField f) {
    final l10n = AppLocalizations.of(context);
    final label = f.required2 ? l10n.messagingRequiredLabel(f.label) : f.label;
    final help = [
      if (f.description.isNotEmpty) f.description,
      if (f.minimum != null && f.maximum != null)
        l10n.integRange('${f.minimum}', '${f.maximum}'),
    ].join(' ');
    final Widget input = switch (f.kind) {
      api.MemoryFieldKind.boolean => Align(
        alignment: Alignment.centerLeft,
        child: DsSwitch(
          key: ValueKey('field-${f.key}'),
          value: memoryFieldValue(f, _edits) == 'true',
          label: f.label,
          onChanged: _busy ? null : (v) => _edit(f.key, '$v'),
        ),
      ),
      api.MemoryFieldKind.select => DropdownButtonFormField<String>(
        key: ValueKey('field-${f.key}'),
        initialValue:
            f.options.any((o) => o.value == memoryFieldValue(f, _edits))
            ? memoryFieldValue(f, _edits)
            : null,
        items: [
          for (final o in f.options)
            DropdownMenuItem(value: o.value, child: Text(o.label)),
        ],
        onChanged: _busy ? null : (v) => _edit(f.key, v ?? ''),
      ),
      api.MemoryFieldKind.secret => SecretField(
        key: ValueKey('field-${f.key}'),
        controller: _controller(f),
        saved: f.set2,
        hintText: f.placeholder.isEmpty ? null : f.placeholder,
        onChanged: (v) => _edit(f.key, v.trim()),
      ),
      _ => TextField(
        key: ValueKey('field-${f.key}'),
        controller: _controller(f),
        autocorrect: false,
        keyboardType: f.kind == api.MemoryFieldKind.text
            ? TextInputType.text
            : const TextInputType.numberWithOptions(decimal: true),
        inputFormatters: f.kind == api.MemoryFieldKind.integer
            ? [FilteringTextInputFormatter.digitsOnly]
            : null,
        style: DsTheme.mono(context, size: 15),
        decoration: InputDecoration(
          hintText: f.placeholder.isEmpty ? null : f.placeholder,
        ),
        onChanged: (v) => _edit(f.key, v.trim()),
      ),
    };
    return [
      FieldLabel(label),
      input,
      if (help.isNotEmpty) FieldHelp(help),
      if (f.url != null)
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton(
            onPressed: () => ref.read(openLinkProvider)(Uri.parse(f.url!)),
            child: Text(l10n.integGetKey),
          ),
        ),
    ];
  }
}
