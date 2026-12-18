import 'package:companion_api/companion_api.dart' as api;
import 'package:design_system/design_system.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router.dart';
import '../../../data/remote/management.dart';
import '../../../data/remote/providers.dart';
import '../../../l10n/gen/app_localizations.dart';
import '../../bots/application/bots_providers.dart';
import '../../settings/presentation/control_widgets.dart';
import '../../shared/bot_avatar.dart';
import '../../shared/error_state_view.dart';
import '../application/models_providers.dart';
import 'model_picker.dart';
import 'sign_in_dialog.dart';

/// Models and providers (design: Models): the default model and what
/// scheduled tasks use, the providers with their state (keys saved, signed
/// in), bots on another model, and the machine's API keys (set or clear;
/// a value is never shown).
class ModelsScreen extends ConsumerStatefulWidget {
  const ModelsScreen({super.key, this.showKeys = false});

  /// Opened from Settings' "API keys": scrolled to the keys.
  final bool showKeys;

  @override
  ConsumerState<ModelsScreen> createState() => _ModelsScreenState();
}

class _ModelsScreenState extends ConsumerState<ModelsScreen> {
  final _keysKey = GlobalKey();
  bool _scrolledToKeys = false;
  bool _advanced = false;

  api.ApiClient get _client => ref.read(apiClientProvider);

  Future<void> _change(Future<void> Function() call, {String? done}) async {
    try {
      await call();
      if (done != null && mounted) showControlDone(context, done);
    } on Object catch (e) {
      if (mounted) showControlError(context, e);
    }
  }

  Future<void> _changeDefault(api.Models models) async {
    final l10n = AppLocalizations.of(context);
    final choice = await pickModel(
      context,
      title: l10n.controlModelsPickDefault,
      models: models,
      current: (models.default2.provider, models.default2.model),
    );
    if (choice == null) return;
    await _change(() async {
      await manage(
        () => _client.setDefaultModel(
          body: api.ModelChoice(provider: choice.$1, model: choice.$2),
        ),
      );
      ref
        ..invalidate(modelsProvider)
        ..invalidate(allBotsProvider);
    });
  }

  /// Makes one of [server]'s models the default model.
  Future<void> _useServer(api.Models models, api.ModelEndpoint server) async {
    final l10n = AppLocalizations.of(context);
    final choice = await pickModel(
      context,
      title: l10n.controlServerPickDefault(server.name),
      models: models.copyWith(
        providers: [
          for (final p in models.providers)
            if (p.id == server.id) p,
        ],
      ),
      current: (models.default2.provider, models.default2.model),
    );
    if (choice == null) return;
    await _change(() async {
      await manage(
        () => _client.setDefaultModel(
          body: api.ModelChoice(provider: choice.$1, model: choice.$2),
        ),
      );
      ref
        ..invalidate(modelsProvider)
        ..invalidate(modelEndpointsProvider)
        ..invalidate(allBotsProvider);
    });
  }

  Future<void> _setScheduled(api.Models models, bool pinned) async {
    final l10n = AppLocalizations.of(context);
    api.ScheduledModel body;
    if (pinned) {
      final s = models.scheduled;
      final choice = await pickModel(
        context,
        title: l10n.controlModelsPickScheduled,
        models: models,
        current: s.provider == null || s.model == null
            ? null
            : (s.provider!, s.model!),
      );
      if (choice == null) return;
      body = api.ScheduledModel(
        mode: api.ScheduledModelMode.pinned,
        provider: choice.$1,
        model: choice.$2,
      );
    } else {
      body = const api.ScheduledModel(mode: api.ScheduledModelMode.default2);
    }
    await _change(() async {
      await manage(() => _client.setScheduledModel(body: body));
      ref.invalidate(modelsProvider);
    });
  }

  Future<void> _setKey(String name) async {
    final l10n = AppLocalizations.of(context);
    final value = await showDialog<String>(
      context: context,
      builder: (context) => _KeyDialog(name: name),
    );
    if (value == null || value.isEmpty) return;
    await _change(() async {
      await manage(
        () => _client.setKey(
          name: name,
          body: api.KeyValue(value: value),
        ),
      );
      ref
        ..invalidate(keysProvider)
        ..invalidate(modelsProvider);
    }, done: l10n.controlKeySaved(name));
  }

  Future<void> _clearKey(String name) async {
    final l10n = AppLocalizations.of(context);
    final ok = await confirmControlAction(
      context,
      title: l10n.controlKeyClearTitle(name),
      message: l10n.controlKeyClearMessage,
      confirmLabel: l10n.controlKeyClear,
    );
    if (!ok) return;
    await _change(() async {
      await manage(() => _client.deleteKey(name: name));
      ref
        ..invalidate(keysProvider)
        ..invalidate(modelsProvider);
    }, done: l10n.controlKeyCleared(name));
  }

  Future<void> _signIn(api.ModelProvider provider) async {
    final id = signInProviderOf(provider.id);
    if (id == null) return;
    final ok = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (context) => SignInDialog(provider: id, name: provider.name),
    );
    if (ok == true) {
      ref.invalidate(modelsProvider);
      if (mounted) {
        showControlDone(
          context,
          AppLocalizations.of(context).controlSignInDone(provider.name),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final models = ref.watch(modelsProvider);
    final keys = ref.watch(keysProvider);
    if (widget.showKeys && !_scrolledToKeys && keys.hasValue) {
      _scrolledToKeys = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        final target = _keysKey.currentContext;
        if (target != null && target.mounted) {
          Scrollable.ensureVisible(target);
        }
      });
    }
    return Scaffold(
      appBar: AppBar(title: Text(l10n.controlSettingsModels)),
      body: switch (models) {
        AsyncError(:final error) when !models.hasValue => ErrorStateView(
          error: error,
          onRetry: () => ref
            ..invalidate(modelsProvider)
            ..invalidate(modelEndpointsProvider)
            ..invalidate(keysProvider),
        ),
        AsyncData(value: final m) ||
        AsyncLoading(value: final m?) => RefreshIndicator(
          onRefresh: () async {
            ref
              ..invalidate(keysProvider)
              ..invalidate(modelEndpointsProvider);
            await ref
                .refresh(modelsProvider.future)
                .then<void>((_) {}, onError: (_) {});
          },
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(16, 4, 16, DsSpacing.l),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                ..._modelSection(context, m),
                ..._keySection(context, keys),
              ],
            ),
          ),
        ),
        _ => DsStateView.loading(title: l10n.stateLoading),
      },
    );
  }

  List<Widget> _modelSection(BuildContext context, api.Models m) {
    final l10n = AppLocalizations.of(context);
    final p = DsPalette.of(context);
    final bots = ref.watch(botsProvider).value ?? const <api.Bot>[];
    final pinned = m.scheduled.mode == api.ScheduledModelMode.pinned;
    final servers = ref.watch(modelEndpointsProvider);
    // A local model server is listed under its own section, not twice.
    final serverIds = {for (final e in servers.value ?? const []) e.id};
    final providers = [
      for (final provider in m.providers)
        if (!serverIds.contains(provider.id)) provider,
    ];
    return [
      Container(
        padding: const EdgeInsets.fromLTRB(16, 14, 14, 14),
        decoration: BoxDecoration(
          color: p.surface,
          borderRadius: BorderRadius.circular(DsRadius.card),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l10n.controlModelsDefault,
                    style: TextStyle(fontSize: 13, color: p.textMuted),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    m.default2.model,
                    style: DsTheme.mono(
                      context,
                      size: 20,
                      weight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    l10n.controlModelsDefaultLine(
                      m.default2.providerName,
                      m.default2.bots.length,
                    ),
                    style: TextStyle(fontSize: 13, color: p.textMuted),
                  ),
                ],
              ),
            ),
            FilledButton(
              onPressed: () => _changeDefault(m),
              child: Text(l10n.controlModelsChange),
            ),
          ],
        ),
      ),
      const SizedBox(height: 14),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4),
        child: Text(
          l10n.controlModelsScheduled,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w500,
            color: p.textMuted,
          ),
        ),
      ),
      const SizedBox(height: DsSpacing.s),
      DsSegmented<bool>(
        segments: [
          DsSegment(false, l10n.controlModelsScheduledDefault),
          DsSegment(true, l10n.controlModelsScheduledPinned),
        ],
        selected: pinned,
        // Pinned again picks another model; the default needs no picking.
        onChanged: (v) {
          if (v || pinned) _setScheduled(m, v);
        },
      ),
      if (pinned && m.scheduled.model != null)
        Padding(
          padding: const EdgeInsets.fromLTRB(4, 8, 4, 0),
          child: Text(
            l10n.controlModelsPinnedTo(m.scheduled.model!),
            style: TextStyle(fontSize: 13, color: p.textMuted),
          ),
        ),
      DsSectionLabel(l10n.controlModelsProviders),
      for (final (i, provider) in providers.indexed)
        _providerRow(context, provider, last: i == providers.length - 1),
      ..._serverSection(context, m, servers),
      if (m.botsOnOtherModel.isNotEmpty) ...[
        DsSectionLabel(l10n.controlModelsOtherBots),
        for (final b in m.botsOnOtherModel)
          _otherBotRow(
            context,
            b,
            bots.where((x) => x.id == b.botId).firstOrNull,
          ),
      ],
      Padding(
        padding: const EdgeInsets.fromLTRB(4, 12, 4, 0),
        child: Text(
          l10n.controlModelsKeysNote,
          style: TextStyle(fontSize: 13, height: 1.45, color: p.textMuted),
        ),
      ),
    ];
  }

  Widget _providerRow(
    BuildContext context,
    api.ModelProvider provider, {
    required bool last,
  }) {
    final l10n = AppLocalizations.of(context);
    final p = DsPalette.of(context);
    final keyName = provider.keyName;
    final status = switch (provider.status) {
      api.ModelProviderStatus.connected => l10n.controlProviderConnected(
        provider.models.length,
      ),
      api.ModelProviderStatus.unreachable => l10n.controlProviderUnreachable,
      api.ModelProviderStatus.keySaved => l10n.controlProviderKeySaved,
      api.ModelProviderStatus.notSetUp => l10n.controlProviderNotSetUp,
      api.ModelProviderStatus.signedIn => l10n.controlProviderSignedIn,
      api.ModelProviderStatus.notSignedIn => l10n.controlProviderNotSignedIn,
    };
    final color = switch (provider.status) {
      api.ModelProviderStatus.unreachable => p.danger,
      _ when providerUsable(provider) => p.ok,
      _ => p.textMuted,
    };
    final Widget? action = switch (provider.kind) {
      api.ModelProviderKind.key when keyName != null => ControlPillButton(
        label: provider.status == api.ModelProviderStatus.keySaved
            ? l10n.controlKeyReplace
            : l10n.controlProviderAdd,
        onPressed: () => _setKey(keyName),
      ),
      api.ModelProviderKind.signin
          when provider.status != api.ModelProviderStatus.signedIn &&
              signInProviderOf(provider.id) != null =>
        ControlPillButton(
          label: l10n.controlProviderSignIn,
          onPressed: () => _signIn(provider),
        ),
      _ => null,
    };
    return ControlRow(
      title: provider.name,
      subtitle: status,
      subtitleColor: color,
      trailing: action,
      divider: !last,
    );
  }

  List<Widget> _serverSection(
    BuildContext context,
    api.Models m,
    AsyncValue<List<api.ModelEndpoint>> servers,
  ) {
    final l10n = AppLocalizations.of(context);
    final p = DsPalette.of(context);
    final list = servers.value;
    final off = ref.watch(hermesFeatureOffProvider('local_models'));
    if (off != null) {
      return [
        DsSectionLabel(l10n.controlServersSection),
        Padding(
          key: const ValueKey('servers-unavailable'),
          padding: const EdgeInsets.fromLTRB(4, 0, 4, 4),
          child: Text(
            off.isEmpty
                ? l10n.hermesFeatureOffShort
                : l10n.hermesUnavailableHere(off),
            style: TextStyle(fontSize: 13, height: 1.45, color: p.warn),
          ),
        ),
      ];
    }
    return [
      DsSectionLabel(l10n.controlServersSection),
      Padding(
        padding: const EdgeInsets.fromLTRB(4, 0, 4, 4),
        child: Text(
          l10n.controlServersNote,
          style: TextStyle(fontSize: 13, height: 1.45, color: p.textMuted),
        ),
      ),
      if (servers.hasError && list == null)
        ControlRow(
          title: l10n.controlLoadFailed,
          divider: false,
          trailing: ControlPillButton(
            label: l10n.stateRetry,
            onPressed: () => ref.invalidate(modelEndpointsProvider),
          ),
        )
      else if (list == null)
        const Padding(
          padding: EdgeInsets.all(DsSpacing.m),
          child: Center(child: CircularProgressIndicator()),
        )
      else
        for (final e in list)
          ControlRow(
            key: ValueKey('server-${e.id}'),
            title: e.name,
            subtitle: [
              l10n.controlServerLine(e.baseUrl, e.models.length),
              if (e.isDefault) l10n.controlServerIsDefault,
              if (!e.editable) l10n.controlServerFromDeploy,
            ].join('\n'),
            subtitleColor: e.isDefault ? p.ok : null,
            onTap: e.editable
                ? () => context.push(Routes.modelServer(e.id))
                : null,
            trailing: e.isDefault || e.models.isEmpty
                ? (e.editable
                      ? Icon(Icons.chevron_right_rounded, color: p.textMuted)
                      : null)
                : ControlPillButton(
                    label: l10n.controlServerUse,
                    onPressed: () => _useServer(m, e),
                  ),
          ),
      Align(
        alignment: Alignment.centerLeft,
        child: TextButton.icon(
          key: const ValueKey('server-add'),
          onPressed: () => context.push(Routes.newModelServer),
          icon: const Icon(Icons.add_rounded),
          label: Text(l10n.controlServersAdd),
        ),
      ),
    ];
  }

  Widget _otherBotRow(BuildContext context, api.BotModel b, api.Bot? bot) {
    final l10n = AppLocalizations.of(context);
    final p = DsPalette.of(context);
    return InkWell(
      onTap: () => context.push(Routes.botProfile(b.botId)),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
        child: Row(
          children: [
            if (bot != null) ...[
              BotAvatar(bot: bot, size: 36),
              const SizedBox(width: 12),
            ],
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    bot?.displayName ?? b.botId,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  Text(
                    l10n.controlModelsPinnedTo(b.model),
                    style: TextStyle(fontSize: 13, color: p.textMuted),
                  ),
                ],
              ),
            ),
            Icon(Icons.chevron_right_rounded, color: p.textMuted),
          ],
        ),
      ),
    );
  }

  List<Widget> _keySection(
    BuildContext context,
    AsyncValue<List<api.KeyStatus>> keys,
  ) {
    final l10n = AppLocalizations.of(context);
    final list = keys.value;
    final shown = [
      for (final k in list ?? const <api.KeyStatus>[])
        if (_advanced || !k.advanced || k.isSet) k,
    ];
    final hidden = (list?.length ?? 0) - shown.length;
    return [
      DsSectionLabel(l10n.controlSettingsKeys, key: _keysKey),
      if (keys.hasError && list == null)
        ControlRow(
          title: l10n.controlLoadFailed,
          divider: false,
          trailing: ControlPillButton(
            label: l10n.stateRetry,
            onPressed: () => ref.invalidate(keysProvider),
          ),
        )
      else if (list == null)
        const Padding(
          padding: EdgeInsets.all(DsSpacing.m),
          child: Center(child: CircularProgressIndicator()),
        )
      else ...[
        for (final k in shown)
          ControlRow(
            key: ValueKey('key-${k.name}'),
            title: k.name,
            monoTitle: true,
            subtitle: k.isSet
                ? l10n.controlKeySetLine(k.description)
                : l10n.controlKeyNotSetLine(k.description),
            subtitleColor: k.isSet ? DsPalette.of(context).ok : null,
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (k.isSet)
                  IconButton(
                    tooltip: l10n.controlKeyClear,
                    icon: const Icon(Icons.delete_outline_rounded),
                    onPressed: () => _clearKey(k.name),
                  ),
                ControlPillButton(
                  label: k.isSet ? l10n.controlKeyReplace : l10n.controlKeySet,
                  onPressed: () => _setKey(k.name),
                ),
              ],
            ),
          ),
        if (hidden > 0 || _advanced)
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton(
              onPressed: () => setState(() => _advanced = !_advanced),
              child: Text(
                _advanced
                    ? l10n.controlKeysHideAdvanced
                    : l10n.controlKeysShowAdvanced(hidden),
              ),
            ),
          ),
      ],
    ];
  }
}

/// Asks for a key's value: obscured, never echoed back or kept.
class _KeyDialog extends StatefulWidget {
  const _KeyDialog({required this.name});
  final String name;

  @override
  State<_KeyDialog> createState() => _KeyDialogState();
}

class _KeyDialogState extends State<_KeyDialog> {
  final _value = TextEditingController();

  @override
  void dispose() {
    _value.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return AlertDialog(
      title: Text(l10n.controlKeyDialogTitle(widget.name)),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextField(
            controller: _value,
            obscureText: true,
            autocorrect: false,
            enableSuggestions: false,
            autofocus: true,
            decoration: InputDecoration(labelText: l10n.controlKeyValueLabel),
          ),
          const SizedBox(height: DsSpacing.s),
          Text(
            l10n.controlKeyDialogNote,
            style: TextStyle(
              fontSize: 13,
              color: DsPalette.of(context).textMuted,
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(l10n.controlCancel),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, _value.text.trim()),
          child: Text(l10n.controlSave),
        ),
      ],
    );
  }
}
