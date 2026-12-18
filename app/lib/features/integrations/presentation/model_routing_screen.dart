import 'package:companion_api/companion_api.dart' as api;
import 'package:design_system/design_system.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../data/remote/management.dart';
import '../../../l10n/gen/app_localizations.dart';
import '../../bots/application/bots_providers.dart';
import '../../messaging/presentation/allowlist_field.dart';
import '../../models/application/models_providers.dart';
import '../../models/presentation/model_picker.dart';
import '../../settings/presentation/control_widgets.dart';
import '../../shared/error_state_view.dart';
import '../application/integrations_providers.dart';
import 'integrations_widgets.dart';

typedef _Fallback = ({String provider, String model, bool custom});

/// Fallback models (tried in order when the main model fails) and how
/// OpenRouter picks the provider that serves a request. For one bot or all.
class ModelRoutingScreen extends ConsumerStatefulWidget {
  const ModelRoutingScreen({super.key, this.botId});

  final String? botId;

  @override
  ConsumerState<ModelRoutingScreen> createState() => _ModelRoutingScreenState();
}

class _ModelRoutingScreenState extends ConsumerState<ModelRoutingScreen> {
  late String? _bot = widget.botId;
  String? _loadedFor;
  var _fallbacks = <_Fallback>[];
  String _sort = '';
  var _only = <String>[];
  var _ignore = <String>[];
  var _order = <String>[];
  bool _requireParameters = false;
  bool _denyDataCollection = false;
  bool _busy = false;

  String get _key => _bot ?? '';
  List<String>? get _bots => _bot == null ? null : [_bot!];

  void _load(api.ModelRouting r) {
    _loadedFor = _key;
    _fallbacks = [
      for (final f in r.fallbacks)
        (provider: f.provider, model: f.model, custom: f.custom),
    ];
    _sort = r.routing.sort;
    _only = [...r.routing.only];
    _ignore = [...r.routing.ignore];
    _order = [...r.routing.order];
    _requireParameters = r.routing.requireParameters;
    _denyDataCollection = r.routing.denyDataCollection;
  }

  Future<void> _addFallback() async {
    final l10n = AppLocalizations.of(context);
    final models = await ref.read(modelsProvider.future);
    if (!mounted) return;
    final picked = await pickModel(
      context,
      title: l10n.integFallbackAdd,
      models: models,
    );
    if (picked == null || !mounted) return;
    final (provider, model) = picked;
    if (_fallbacks.any((f) => f.provider == provider && f.model == model)) {
      return;
    }
    setState(
      () => _fallbacks = [
        ..._fallbacks,
        (provider: provider, model: model, custom: false),
      ],
    );
  }

  void _move(int i, int by) => setState(() {
    final next = [..._fallbacks];
    final f = next.removeAt(i);
    next.insert(i + by, f);
    _fallbacks = next;
  });

  Future<void> _save(Future<api.RestartRequired> Function() call) async {
    final l10n = AppLocalizations.of(context);
    setState(() => _busy = true);
    try {
      final r = await manage(call);
      if (r.restartRequired) {
        ref.read(integrationsRestartProvider.notifier).mark();
      }
      ref.invalidate(modelRoutingProvider(_key));
      if (mounted) showControlDone(context, l10n.integSaved);
    } on Object catch (e) {
      if (mounted) showControlError(context, e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _saveFallbacks() => _save(
    () => ref
        .read(apiClientProvider)
        .setModelFallbacks(
          body: api.FallbacksUpdate(
            fallbacks: [
              for (final f in _fallbacks)
                api.FallbackModel(provider: f.provider, model: f.model),
            ],
            bots: _bots,
          ),
        ),
  );

  Future<void> _saveRouting() => _save(
    () => ref
        .read(apiClientProvider)
        .setModelRouting(
          body: api.ProviderRoutingUpdate(
            sort: _sort,
            only: _only,
            ignore: _ignore,
            order: _order,
            requireParameters: _requireParameters,
            denyDataCollection: _denyDataCollection,
            bots: _bots,
          ),
        ),
  );

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final bots = ref.watch(botsProvider).value ?? const <api.Bot>[];
    final value = ref.watch(modelRoutingProvider(_key));
    if (value case AsyncData(value: final r) when _loadedFor != _key) {
      _load(r);
    }
    return Scaffold(
      appBar: AppBar(title: Text(l10n.integRouting)),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          BotSelector(
            bots: bots,
            selected: _bot,
            onChanged: (b) => setState(() => _bot = b),
          ),
          const IntegrationsRestartCard(),
          Expanded(
            child: switch (value) {
              AsyncError(:final error) when !value.hasValue => ErrorStateView(
                error: error,
                onRetry: () => ref.invalidate(modelRoutingProvider(_key)),
              ),
              _ when _loadedFor == _key => _body(context),
              _ => DsStateView.loading(title: l10n.stateLoading),
            },
          ),
        ],
      ),
    );
  }

  Widget _body(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final p = DsPalette.of(context);
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, DsSpacing.l),
      children: [
        DsSectionLabel(l10n.integFallbacks),
        Text(
          l10n.integFallbacksIntro,
          style: TextStyle(fontSize: 13, color: p.textMuted),
        ),
        if (_fallbacks.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Text(l10n.integFallbacksNone),
          ),
        for (final (i, f) in _fallbacks.indexed)
          ControlRow(
            key: ValueKey('fallback-${f.provider}-${f.model}'),
            title: f.model,
            monoTitle: true,
            subtitle: [
              '${i + 1}. ${f.provider}',
              if (f.custom) l10n.integFallbackCustom,
            ].join(' · '),
            divider: i != _fallbacks.length - 1,
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  tooltip: l10n.integMoveUp,
                  icon: const Icon(Icons.arrow_upward_rounded),
                  onPressed: i == 0 ? null : () => _move(i, -1),
                ),
                IconButton(
                  tooltip: l10n.integMoveDown,
                  icon: const Icon(Icons.arrow_downward_rounded),
                  onPressed: i == _fallbacks.length - 1
                      ? null
                      : () => _move(i, 1),
                ),
                IconButton(
                  tooltip: l10n.integRemove,
                  icon: const Icon(Icons.close_rounded),
                  onPressed: () =>
                      setState(() => _fallbacks = [..._fallbacks]..removeAt(i)),
                ),
              ],
            ),
          ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: OutlinedButton(
                key: const ValueKey('fallback-add'),
                onPressed: _busy ? null : _addFallback,
                child: Text(l10n.integFallbackAdd),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: FilledButton(
                key: const ValueKey('fallbacks-save'),
                onPressed: _busy ? null : _saveFallbacks,
                child: Text(l10n.controlSave),
              ),
            ),
          ],
        ),
        DsSectionLabel(l10n.integOpenRouter),
        Text(
          l10n.integOpenRouterIntro,
          style: TextStyle(fontSize: 13, color: p.textMuted),
        ),
        FieldLabel(l10n.integSortBy),
        DsSegmented<String>(
          segments: [
            DsSegment('', l10n.integSortDefault),
            DsSegment('price', l10n.integSortPrice),
            DsSegment('throughput', l10n.integSortThroughput),
            DsSegment('latency', l10n.integSortLatency),
          ],
          selected: _sort,
          onChanged: (s) => setState(() => _sort = s),
        ),
        FieldLabel(l10n.integRoutingOnly),
        AllowlistField(
          key: const ValueKey('routing-only'),
          entries: _only,
          hintText: l10n.integProviderHint,
          emptyText: l10n.integRoutingAny,
          onChanged: (v) => setState(() => _only = v),
        ),
        FieldLabel(l10n.integRoutingIgnore),
        AllowlistField(
          key: const ValueKey('routing-ignore'),
          entries: _ignore,
          hintText: l10n.integProviderHint,
          emptyText: l10n.integRoutingNone,
          onChanged: (v) => setState(() => _ignore = v),
        ),
        FieldLabel(l10n.integRoutingOrder),
        AllowlistField(
          key: const ValueKey('routing-order'),
          entries: _order,
          hintText: l10n.integProviderHint,
          emptyText: l10n.integRoutingNone,
          onChanged: (v) => setState(() => _order = v),
        ),
        ControlRow(
          title: l10n.integRequireParameters,
          subtitle: l10n.integRequireParametersHint,
          trailing: DsSwitch(
            value: _requireParameters,
            label: l10n.integRequireParameters,
            onChanged: (v) => setState(() => _requireParameters = v),
          ),
        ),
        ControlRow(
          title: l10n.integDenyDataCollection,
          subtitle: l10n.integDenyDataCollectionHint,
          divider: false,
          trailing: DsSwitch(
            value: _denyDataCollection,
            label: l10n.integDenyDataCollection,
            onChanged: (v) => setState(() => _denyDataCollection = v),
          ),
        ),
        const SizedBox(height: 8),
        FilledButton(
          key: const ValueKey('routing-save'),
          onPressed: _busy ? null : _saveRouting,
          child: Text(l10n.controlSave),
        ),
        FieldHelp(l10n.integRoutingRestartHint),
      ],
    );
  }
}
