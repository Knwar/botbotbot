import 'package:companion_api/companion_api.dart' as api;
import 'package:design_system/design_system.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../data/remote/companion_gateway.dart' show RemoteError;
import '../../../data/remote/management.dart';
import '../../../l10n/gen/app_localizations.dart';
import '../../bots/application/bots_providers.dart';
import '../../bots/presentation/labeled_field.dart';
import '../../chats/presentation/chats_format.dart';
import '../../settings/presentation/control_widgets.dart';
import '../../shared/error_state_view.dart';
import '../application/models_providers.dart';

/// Adds or edits a local model server (an OpenAI-compatible endpoint: oMLX,
/// Ollama, LM Studio, llama.cpp, vLLM...): name, address, optional key, a
/// test from Hermes's container that lists its models, the model it uses by
/// default. The companion writes it to every bot.
class ModelServerScreen extends ConsumerStatefulWidget {
  const ModelServerScreen({super.key, this.endpointId});

  /// The server to edit; null adds one.
  final String? endpointId;

  @override
  ConsumerState<ModelServerScreen> createState() => _ModelServerScreenState();
}

class _ModelServerScreenState extends ConsumerState<ModelServerScreen> {
  final _name = TextEditingController();
  final _url = TextEditingController();
  final _key = TextEditingController();
  final _model = TextEditingController();
  var _apiMode = api.ModelEndpointApiMode.field;
  var _removeKey = false;
  var _makeDefault = false;
  var _testing = false;
  var _busy = false;
  var _filled = false;
  api.ModelEndpointTestResult? _result;
  String? _urlChangedTo;
  String? _failure;

  bool get _isNew => widget.endpointId == null;

  @override
  void dispose() {
    _name.dispose();
    _url.dispose();
    _key.dispose();
    _model.dispose();
    super.dispose();
  }

  void _fill(api.ModelEndpoint e) {
    if (_filled) return;
    _filled = true;
    _name.text = e.name;
    _url.text = e.baseUrl;
    _model.text = e.model;
    _apiMode = e.apiMode;
  }

  String get _baseUrl => _url.text.trim().replaceFirst(RegExp(r'/+$'), '');

  /// The key to send: '' removes it, null keeps the saved one.
  String? get _apiKey =>
      _removeKey ? '' : (_key.text.trim().isEmpty ? null : _key.text.trim());

  bool get _ready =>
      _name.text.trim().isNotEmpty &&
      isHttpUrl(_url.text) &&
      _model.text.trim().isNotEmpty &&
      !_busy &&
      !_testing;

  Future<void> _test(api.ModelEndpoint? existing) async {
    final l10n = AppLocalizations.of(context);
    FocusScope.of(context).unfocus();
    setState(() {
      _testing = true;
      _failure = null;
      _result = null;
      _urlChangedTo = null;
    });
    try {
      final model = _model.text.trim();
      final r = await manage(
        () => ref
            .read(apiClientProvider)
            .testModelEndpoint(
              body: api.ModelEndpointTest(
                id: existing?.id,
                baseUrl: _baseUrl,
                apiKey: _apiKey,
                apiMode: _apiMode,
                model: model.isEmpty ? null : model,
              ),
            ),
      );
      if (!mounted) return;
      setState(() {
        _testing = false;
        _result = r;
        if (r.models.isNotEmpty) {
          if (r.baseUrl != _baseUrl) {
            _urlChangedTo = r.baseUrl;
            _url.text = r.baseUrl;
          }
          if (!r.models.contains(_model.text.trim())) {
            _model.text = r.models.first;
          }
        }
      });
    } on RemoteError catch (e) {
      if (!mounted) return;
      setState(() {
        _testing = false;
        _failure = failureText(context, e, l10n.controlServerTestFailed);
      });
    }
  }

  Future<void> _save(api.ModelEndpoint? existing) async {
    final l10n = AppLocalizations.of(context);
    final name = _name.text.trim();
    setState(() {
      _busy = true;
      _failure = null;
    });
    try {
      await manage(
        () => ref
            .read(apiClientProvider)
            .saveModelEndpoint(
              body: api.ModelEndpointSave(
                id: existing?.id,
                name: name,
                baseUrl: _baseUrl,
                model: _model.text.trim(),
                models: _result?.models.isNotEmpty ?? false
                    ? _result!.models
                    : null,
                apiKey: _apiKey,
                apiMode: _apiMode,
                makeDefault: _makeDefault ? true : null,
              ),
            ),
      );
      ref
        ..invalidate(modelEndpointsProvider)
        ..invalidate(modelsProvider);
      if (_makeDefault) ref.invalidate(allBotsProvider);
      if (!mounted) return;
      showControlDone(context, l10n.controlServerSaved(name));
      context.pop();
    } on RemoteError catch (e) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _failure = failureText(context, e, l10n.controlServerSaveFailed);
      });
    }
  }

  Future<void> _remove(api.ModelEndpoint existing) async {
    final l10n = AppLocalizations.of(context);
    final ok = await confirmControlAction(
      context,
      title: l10n.controlServerRemoveTitle(existing.name),
      message: l10n.controlServerRemoveMessage,
      confirmLabel: l10n.controlServerRemove,
    );
    if (!ok || !mounted) return;
    setState(() => _busy = true);
    try {
      await manage(
        () => ref
            .read(apiClientProvider)
            .deleteModelEndpoint(endpointId: existing.id),
      );
      ref
        ..invalidate(modelEndpointsProvider)
        ..invalidate(modelsProvider);
      if (!mounted) return;
      showControlDone(context, l10n.controlServerRemoved(existing.name));
      context.pop();
    } on RemoteError catch (e) {
      if (!mounted) return;
      setState(() => _busy = false);
      showControlError(context, e);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    if (_isNew) return _scaffold(context, null);
    final endpoints = ref.watch(modelEndpointsProvider);
    return switch (endpoints) {
      AsyncValue(:final value?) => switch (value
          .where((e) => e.id == widget.endpointId)
          .firstOrNull) {
        final e? => _scaffold(context, e),
        null => Scaffold(
          appBar: AppBar(title: Text(l10n.controlServerEditTitle)),
          body: DsStateView(
            icon: Icons.dns_outlined,
            title: l10n.controlServerGone,
          ),
        ),
      },
      AsyncValue(:final error?) => Scaffold(
        appBar: AppBar(title: Text(l10n.controlServerEditTitle)),
        body: ErrorStateView(
          error: error,
          onRetry: () => ref.invalidate(modelEndpointsProvider),
        ),
      ),
      _ => Scaffold(
        appBar: AppBar(title: Text(l10n.controlServerEditTitle)),
        body: DsStateView.loading(title: l10n.stateLoading),
      ),
    };
  }

  Widget _scaffold(BuildContext context, api.ModelEndpoint? existing) {
    final l10n = AppLocalizations.of(context);
    final p = DsPalette.of(context);
    if (existing != null) _fill(existing);
    final url = _url.text.trim();
    final badUrl = url.isNotEmpty && !isHttpUrl(url);
    final loopback = isHttpUrl(url) && isLoopbackUrl(url);
    final result = _result;
    final discovered = result?.models ?? existing?.models ?? const <String>[];
    final allBots = ref.watch(allBotsProvider).value?.length;
    final missing =
        existing != null && allBots != null && existing.bots.length < allBots;
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.close_rounded),
          tooltip: l10n.chatsClose,
          onPressed: _busy ? null : () => context.pop(),
        ),
        titleSpacing: 0,
        title: Text(
          existing == null ? l10n.controlServerNewTitle : existing.name,
        ),
        actions: [
          if (existing != null)
            IconButton(
              key: const ValueKey('server-remove'),
              tooltip: l10n.controlServerRemove,
              icon: const Icon(Icons.delete_outline_rounded),
              onPressed: _busy ? null : () => _remove(existing),
            ),
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: FilledButton(
              key: const ValueKey('server-save'),
              style: FilledButton.styleFrom(minimumSize: const Size(64, 40)),
              onPressed: _ready ? () => _save(existing) : null,
              child: _busy
                  ? const SizedBox.square(
                      dimension: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : Text(l10n.controlServerSave),
            ),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(
          DsSpacing.screen,
          DsSpacing.m,
          DsSpacing.screen,
          DsSpacing.xl,
        ),
        children: [
          if (_failure != null) ...[
            DsCard(
              key: const ValueKey('server-failure'),
              tone: DsTone.danger,
              child: Text(_failure!, style: TextStyle(color: p.text)),
            ),
            const SizedBox(height: 14),
          ],
          if (missing) ...[
            DsCard(
              tone: DsTone.warn,
              child: Text(
                l10n.controlServerNotOnAllBots,
                style: TextStyle(color: p.text),
              ),
            ),
            const SizedBox(height: 14),
          ],
          LabeledField(
            fieldKey: const ValueKey('server-name'),
            label: l10n.controlServerName,
            hint: l10n.controlServerNameHint,
            controller: _name,
            enabled: !_busy,
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: DsSpacing.m),
          LabeledField(
            fieldKey: const ValueKey('server-url'),
            label: l10n.controlServerUrl,
            hint: 'http://host.docker.internal:8000/v1',
            helperText: badUrl ? null : l10n.controlServerUrlHelp,
            errorText: badUrl ? l10n.controlServerUrlInvalid : null,
            controller: _url,
            enabled: !_busy,
            mono: true,
            keyboardType: TextInputType.url,
            onChanged: (_) => setState(() {
              _result = null;
              _urlChangedTo = null;
            }),
          ),
          if (loopback) ...[
            const SizedBox(height: DsSpacing.s),
            DsCard(
              key: const ValueKey('server-loopback'),
              tone: DsTone.warn,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        Icons.warning_amber_rounded,
                        size: 18,
                        color: p.warn,
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          l10n.controlServerLoopbackTitle,
                          style: TextStyle(
                            color: p.text,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    l10n.controlServerLoopbackBody,
                    style: TextStyle(color: p.text, height: 1.4),
                  ),
                  const SizedBox(height: DsSpacing.s),
                  ControlPillButton(
                    key: const ValueKey('server-use-docker-host'),
                    label: l10n.controlServerUseHostDocker,
                    onPressed: () => setState(() {
                      _url.text = withDockerHost(_url.text);
                      _result = null;
                    }),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: DsSpacing.m),
          LabeledField(
            fieldKey: const ValueKey('server-key'),
            label: l10n.controlServerKey,
            hint: l10n.controlServerKeyHint,
            helperText: existing?.hasApiKey ?? false
                ? l10n.controlServerKeySaved
                : null,
            controller: _key,
            enabled: !_busy && !_removeKey,
            obscureText: true,
            onChanged: (_) => setState(() => _result = null),
          ),
          if (existing?.hasApiKey ?? false)
            CheckboxListTile(
              key: const ValueKey('server-remove-key'),
              contentPadding: EdgeInsets.zero,
              controlAffinity: ListTileControlAffinity.leading,
              value: _removeKey,
              onChanged: _busy
                  ? null
                  : (v) => setState(() {
                      _removeKey = v ?? false;
                      _result = null;
                    }),
              title: Text(l10n.controlServerKeyRemove),
            ),
          const SizedBox(height: DsSpacing.m),
          _apiModeField(context),
          const SizedBox(height: DsSpacing.m),
          Align(
            alignment: Alignment.centerLeft,
            child: OutlinedButton.icon(
              key: const ValueKey('server-test'),
              onPressed: isHttpUrl(_url.text) && !_testing && !_busy
                  ? () => _test(existing)
                  : null,
              icon: _testing
                  ? const SizedBox.square(
                      dimension: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.network_check_rounded),
              label: Text(
                _testing ? l10n.controlServerTesting : l10n.controlServerTest,
              ),
            ),
          ),
          if (result != null) ...[
            const SizedBox(height: DsSpacing.s),
            _resultCard(context, result),
          ],
          const SizedBox(height: DsSpacing.m),
          LabeledField(
            fieldKey: const ValueKey('server-model'),
            label: l10n.controlServerModel,
            hint: l10n.controlServerModelHint,
            controller: _model,
            enabled: !_busy,
            mono: true,
            onChanged: (_) => setState(() {}),
          ),
          if (discovered.isNotEmpty) ...[
            DsSectionLabel(l10n.controlServerModels),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final m in discovered)
                  ChoiceChip(
                    key: ValueKey('server-model-$m'),
                    label: Text(m, style: DsTheme.mono(context, size: 13)),
                    selected: _model.text.trim() == m,
                    onSelected: _busy
                        ? null
                        : (_) => setState(() => _model.text = m),
                  ),
              ],
            ),
          ],
          if (!(existing?.isDefault ?? false)) ...[
            const SizedBox(height: DsSpacing.s),
            SwitchListTile(
              key: const ValueKey('server-make-default'),
              contentPadding: EdgeInsets.zero,
              value: _makeDefault,
              onChanged: _busy ? null : (v) => setState(() => _makeDefault = v),
              title: Text(l10n.controlServerMakeDefault),
            ),
          ],
        ],
      ),
    );
  }

  Widget _apiModeField(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final p = DsPalette.of(context);
    String label(api.ModelEndpointApiMode m) => switch (m) {
      api.ModelEndpointApiMode.field => l10n.controlServerApiAuto,
      api.ModelEndpointApiMode.chatCompletions => l10n.controlServerApiChat,
      api.ModelEndpointApiMode.codexResponses => l10n.controlServerApiResponses,
      api.ModelEndpointApiMode.anthropicMessages =>
        l10n.controlServerApiAnthropic,
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          l10n.controlServerApiMode,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w500,
            color: p.textMuted,
          ),
        ),
        const SizedBox(height: 6),
        DropdownButtonFormField<api.ModelEndpointApiMode>(
          key: const ValueKey('server-api-mode'),
          initialValue: _apiMode,
          isExpanded: true,
          items: [
            for (final m in api.ModelEndpointApiMode.values)
              DropdownMenuItem(value: m, child: Text(label(m))),
          ],
          onChanged: _busy
              ? null
              : (v) => setState(() {
                  _apiMode = v ?? api.ModelEndpointApiMode.field;
                  _result = null;
                }),
        ),
      ],
    );
  }

  Widget _resultCard(BuildContext context, api.ModelEndpointTestResult r) {
    final l10n = AppLocalizations.of(context);
    final p = DsPalette.of(context);
    final problem = r.problem;
    if (problem == null) {
      return DsCard(
        key: const ValueKey('server-test-ok'),
        tone: DsTone.ok,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              l10n.controlServerTestOk(r.models.length),
              style: TextStyle(color: p.text, fontWeight: FontWeight.w500),
            ),
            if (_urlChangedTo != null) ...[
              const SizedBox(height: 4),
              Text(
                l10n.controlServerTestUrlChanged(_urlChangedTo!),
                style: TextStyle(color: p.textMuted, fontSize: 13),
              ),
            ],
          ],
        ),
      );
    }
    final message = r.message;
    return DsCard(
      key: const ValueKey('server-test-problem'),
      tone: problem == api.ModelEndpointTestResultProblem.noModels
          ? DsTone.warn
          : DsTone.danger,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            serverProblemText(l10n, problem),
            style: TextStyle(color: p.text, height: 1.4),
          ),
          if (message != null) ...[
            const SizedBox(height: 6),
            Text(
              l10n.controlServerHermesSaid(message),
              style: TextStyle(color: p.textMuted, fontSize: 13),
            ),
          ],
        ],
      ),
    );
  }
}

/// What a failed test means, in plain words, with what to try.
String serverProblemText(
  AppLocalizations l10n,
  api.ModelEndpointTestResultProblem problem,
) => switch (problem) {
  api.ModelEndpointTestResultProblem.loopback =>
    l10n.controlServerProblemLoopback,
  api.ModelEndpointTestResultProblem.unreachable =>
    l10n.controlServerProblemUnreachable,
  api.ModelEndpointTestResultProblem.timeout =>
    l10n.controlServerProblemTimeout,
  api.ModelEndpointTestResultProblem.auth => l10n.controlServerProblemAuth,
  api.ModelEndpointTestResultProblem.notFound =>
    l10n.controlServerProblemNotFound,
  api.ModelEndpointTestResultProblem.httpError => l10n.controlServerProblemHttp,
  api.ModelEndpointTestResultProblem.notOpenai =>
    l10n.controlServerProblemNotOpenai,
  api.ModelEndpointTestResultProblem.noModels =>
    l10n.controlServerProblemNoModels,
  api.ModelEndpointTestResultProblem.wrongApi =>
    l10n.controlServerProblemWrongApi,
};
