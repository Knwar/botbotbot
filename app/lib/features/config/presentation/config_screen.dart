import 'dart:math' as math;

import 'package:companion_api/companion_api.dart' as api;
import 'package:design_system/design_system.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../data/remote/companion_gateway.dart';
import '../../../data/remote/management.dart';
import '../../../l10n/gen/app_localizations.dart';
import '../../bots/application/bots_providers.dart';
import '../../settings/presentation/control_widgets.dart';
import '../../shared/error_state_view.dart';
import '../application/config_providers.dart';
import 'config_history_sheet.dart';

/// config.yaml (design: Config): a bot's Hermes config as text, with the
/// warnings Hermes has about it, save (optionally restarting the gateway),
/// and earlier versions to restore. Secrets show as `<kept on the
/// machine>`; Hermes rewrites the file on save, so comments are not kept.
/// Leaving with unsaved changes asks first.
class ConfigScreen extends ConsumerStatefulWidget {
  const ConfigScreen({super.key});

  @override
  ConsumerState<ConfigScreen> createState() => _ConfigScreenState();
}

class _ConfigScreenState extends ConsumerState<ConfigScreen> {
  final _text = TextEditingController();
  String _bot = 'default';
  String _original = '';
  List<api.ConfigIssue> _issues = const [];
  int _masked = 0;
  bool _restart = false;
  bool _saving = false;
  String? _saveError;
  AsyncValue<void> _load = const AsyncLoading();

  bool get _dirty => _load.hasValue && _text.text != _original;

  @override
  void initState() {
    super.initState();
    _text.addListener(() => setState(() {}));
    _fetch();
  }

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  Future<void> _fetch() async {
    final bot = _bot;
    setState(() => _load = const AsyncLoading());
    try {
      ref.invalidate(configFileProvider(bot));
      final f = await ref.read(configFileProvider(bot).future);
      if (!mounted || bot != _bot) return;
      setState(() {
        _original = f.yaml;
        _text.text = f.yaml;
        _issues = f.issues;
        _masked = f.maskedSecrets;
        _saveError = null;
        _load = const AsyncData(null);
      });
    } on Object catch (e, st) {
      if (mounted && bot == _bot) setState(() => _load = AsyncError(e, st));
    }
  }

  Future<bool> _confirmDiscard() async {
    if (!_dirty) return true;
    final l10n = AppLocalizations.of(context);
    return confirmControlAction(
      context,
      title: l10n.controlConfigDiscardTitle,
      message: l10n.controlConfigDiscardMessage,
      confirmLabel: l10n.controlConfigDiscard,
    );
  }

  Future<void> _selectBot(String bot) async {
    if (bot == _bot || !await _confirmDiscard()) return;
    setState(() => _bot = bot);
    await _fetch();
  }

  Future<void> _save() async {
    final l10n = AppLocalizations.of(context);
    setState(() {
      _saving = true;
      _saveError = null;
    });
    try {
      final saved = await manage(
        () => ref
            .read(apiClientProvider)
            .putConfigFile(
              body: api.ConfigFileSave(
                bot: _bot,
                yaml: _text.text,
                restartGateway: _restart,
              ),
            ),
      );
      if (!mounted) return;
      setState(() {
        _original = saved.yaml;
        _text.text = saved.yaml;
        _issues = saved.issues;
        _masked = saved.maskedSecrets;
      });
      ref.invalidate(configRevisionsProvider(_bot));
      if (saved.restarted) ref.invalidate(machineProvider);
      showControlDone(
        context,
        saved.restarted
            ? l10n.controlConfigSavedRestart
            : l10n.controlConfigSaved,
      );
    } on RejectedError catch (e) {
      if (mounted) {
        setState(
          () => _saveError = switch (e.code) {
            'invalid_yaml' => l10n.controlConfigInvalidYaml(e.detail ?? ''),
            'secret_placeholder_moved' => l10n.controlConfigSecretMoved,
            _ => e.detail ?? l10n.controlChangeFailed,
          },
        );
      }
    } on Object catch (e) {
      if (mounted) showControlError(context, e);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _history() async {
    final yaml = await showConfigHistory(context, botId: _bot);
    if (yaml != null && mounted) _text.text = yaml;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final machine = ref.watch(machineProvider).value;
    final load = _load;
    return PopScope(
      canPop: !_dirty,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        if (await _confirmDiscard() && context.mounted) context.pop();
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(
            l10n.controlSettingsConfig,
            style: DsTheme.mono(context, size: 18, weight: FontWeight.w500),
          ),
          actions: [
            if (machine != null)
              Padding(
                padding: const EdgeInsets.only(right: 16),
                child: Center(
                  child: Text(
                    l10n.controlConfigOn(machine.name),
                    style: TextStyle(
                      fontSize: 13,
                      color: DsPalette.of(context).textMuted,
                    ),
                  ),
                ),
              ),
          ],
        ),
        body: switch (load) {
          AsyncError(:final error) => Column(
            children: [
              _profiles(context),
              Expanded(
                child: ErrorStateView(error: error, onRetry: _fetch),
              ),
            ],
          ),
          AsyncData() => _editor(context),
          _ => Column(
            children: [
              _profiles(context),
              Expanded(child: DsStateView.loading(title: l10n.stateLoading)),
            ],
          ),
        },
        bottomNavigationBar: load.hasValue ? _actions(context) : null,
      ),
    );
  }

  /// The bots, by Hermes profile name.
  Widget _profiles(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final bots = ref.watch(botsProvider).value ?? const <api.Bot>[];
    final ids = [
      if (!bots.any((b) => b.id == 'default')) 'default',
      for (final b in bots) b.id,
    ];
    String label(String id) =>
        bots.where((b) => b.id == id).firstOrNull?.profile ?? id;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
      child: Row(
        children: [
          Text(
            l10n.controlConfigProfile,
            style: TextStyle(
              fontSize: 13,
              color: DsPalette.of(context).textMuted,
            ),
          ),
          const SizedBox(width: DsSpacing.s),
          Expanded(
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: DsSegmented<String>(
                expand: false,
                mono: true,
                height: 36,
                segments: [for (final id in ids) DsSegment(id, label(id))],
                selected: _bot,
                onChanged: _saving ? null : _selectBot,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _editor(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final p = DsPalette.of(context);
    final saveError = _saveError;
    return ListView(
      padding: const EdgeInsets.only(bottom: DsSpacing.m),
      children: [
        _profiles(context),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _status(context),
              if (saveError != null) ...[
                const SizedBox(height: DsSpacing.s),
                DsCard(
                  tone: DsTone.danger,
                  header: l10n.controlConfigNotSaved,
                  headerIcon: Icons.error_outline,
                  child: Text(saveError),
                ),
              ],
              const SizedBox(height: 12),
              _YamlEditor(controller: _text, readOnly: _saving),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: _history,
                icon: const Icon(Icons.history_rounded, size: 18),
                label: Text(l10n.controlConfigHistory),
              ),
              const SizedBox(height: 12),
              Text(
                l10n.controlConfigSecretsNote(_masked),
                style: TextStyle(
                  fontSize: 13,
                  height: 1.45,
                  color: p.textMuted,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                l10n.controlConfigCommentsNote,
                style: TextStyle(
                  fontSize: 13,
                  height: 1.45,
                  color: p.textMuted,
                ),
              ),
              ControlRow(
                title: l10n.controlConfigRestartAfter,
                divider: false,
                trailing: DsSwitch(
                  value: _restart,
                  label: l10n.controlConfigRestartAfter,
                  onChanged: (v) => setState(() => _restart = v),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  /// Hermes's warnings about the file, or that it has none; and whether
  /// there are changes to save.
  Widget _status(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final p = DsPalette.of(context);
    final dirty = _dirty;
    if (_issues.isEmpty) {
      return Container(
        height: 40,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        decoration: BoxDecoration(
          color: p.okSurface,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Row(
          children: [
            Icon(Icons.check_circle_outline_rounded, size: 18, color: p.ok),
            const SizedBox(width: DsSpacing.s),
            Expanded(
              child: Text(
                l10n.controlConfigNoIssues,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: p.ok,
                ),
              ),
            ),
            if (dirty)
              Text(
                l10n.controlConfigUnsaved,
                style: TextStyle(fontSize: 13, color: p.text),
              ),
          ],
        ),
      );
    }
    return DsCard(
      tone: DsTone.warn,
      header: l10n.controlConfigIssues(_issues.length),
      headerIcon: Icons.warning_amber_rounded,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final issue in _issues)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l10n.controlConfigIssueLine(issue.severity, issue.message),
                    style: const TextStyle(fontSize: 14),
                  ),
                  if (issue.hint != null)
                    Text(
                      issue.hint!,
                      style: TextStyle(fontSize: 13, color: p.textMuted),
                    ),
                ],
              ),
            ),
          if (dirty)
            Text(
              l10n.controlConfigUnsaved,
              style: TextStyle(fontSize: 13, color: p.text),
            ),
        ],
      ),
    );
  }

  Widget _actions(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final p = DsPalette.of(context);
    final dirty = _dirty;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: p.chrome,
        border: Border(top: BorderSide(color: p.border)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
          child: Row(
            children: [
              OutlinedButton(
                onPressed: dirty && !_saving
                    ? () => setState(() {
                        _text.text = _original;
                        _saveError = null;
                      })
                    : null,
                child: Text(l10n.controlConfigRevert),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: FilledButton(
                  onPressed: dirty && !_saving ? _save : null,
                  child: Text(
                    _restart ? l10n.controlConfigSaveRestart : l10n.controlSave,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The YAML as monospace text with line numbers. Lines do not wrap: the text
/// scrolls sideways, so each number stays next to its line.
class _YamlEditor extends StatelessWidget {
  const _YamlEditor({required this.controller, required this.readOnly});

  final TextEditingController controller;
  final bool readOnly;

  static const _lineHeight = 2.0;
  static const _fontSize = 13.0;

  @override
  Widget build(BuildContext context) {
    final p = DsPalette.of(context);
    final style = DsTheme.mono(
      context,
      size: _fontSize,
    ).copyWith(height: _lineHeight);
    const strut = StrutStyle(
      fontSize: _fontSize,
      height: _lineHeight,
      forceStrutHeight: true,
    );
    final lines = controller.text.split('\n');
    final longest = lines.fold<int>(0, (m, l) => math.max(m, l.length));
    final charWidth = (TextPainter(
      text: TextSpan(text: '0', style: style),
      textDirection: TextDirection.ltr,
    )..layout()).width;
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12),
      decoration: BoxDecoration(
        color: p.surface,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ExcludeSemantics(
            child: Container(
              width: 40,
              padding: const EdgeInsets.only(right: 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  for (var i = 1; i <= lines.length; i++)
                    Text(
                      i.toString(),
                      style: style.copyWith(color: p.textFaint),
                      strutStyle: strut,
                    ),
                ],
              ),
            ),
          ),
          Expanded(
            child: LayoutBuilder(
              builder: (context, box) => SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: SizedBox(
                  width: math.max(box.maxWidth, (longest + 2) * charWidth + 12),
                  child: TextField(
                    key: const ValueKey('config-editor'),
                    controller: controller,
                    readOnly: readOnly,
                    maxLines: null,
                    autocorrect: false,
                    enableSuggestions: false,
                    keyboardType: TextInputType.multiline,
                    style: style,
                    strutStyle: strut,
                    decoration: const InputDecoration.collapsed(hintText: null)
                        .copyWith(filled: false),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
