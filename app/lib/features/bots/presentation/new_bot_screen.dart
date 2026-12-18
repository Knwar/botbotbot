import 'package:companion_api/companion_api.dart' as api;
import 'package:design_system/design_system.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router.dart';
import '../../../data/remote/companion_gateway.dart' show RemoteError;
import '../../../data/remote/management.dart';
import '../../../l10n/gen/app_localizations.dart';
import '../../chats/presentation/chats_format.dart';
import '../../models/application/models_providers.dart';
import '../../models/presentation/model_picker.dart';
import '../application/bot_profile_providers.dart';
import '../application/bots_providers.dart';
import 'bot_look_picker.dart';
import 'labeled_field.dart';

/// Make a bot: its look, name, role, ID, what it does, the tools it may use,
/// or a copy of another bot (design: NewBot). Creating takes a few seconds
/// (a new Hermes profile); then its chat opens.
class NewBotScreen extends ConsumerStatefulWidget {
  const NewBotScreen({super.key});

  @override
  ConsumerState<NewBotScreen> createState() => _NewBotScreenState();
}

class _NewBotScreenState extends ConsumerState<NewBotScreen> {
  final _name = TextEditingController();
  final _role = TextEditingController();
  final _what = TextEditingController();
  final _id = TextEditingController();
  final _persona = TextEditingController();
  var _advanced = false;
  var _idEdited = false;
  var _color = DsBotColors.blue;
  var _seed = DsAvatarSpec.randomSeed();
  var _clone = false;
  String? _cloneFrom;
  var _model = followDefault;
  final _tools = {
    api.BotCreateToolsetsItem.web,
    api.BotCreateToolsetsItem.browser,
    api.BotCreateToolsetsItem.memory,
  };
  var _messageOtherBots = false;
  var _busy = false;
  var _tried = false;
  String? _failure;

  @override
  void dispose() {
    _name.dispose();
    _role.dispose();
    _what.dispose();
    _id.dispose();
    _persona.dispose();
    super.dispose();
  }

  String? _idError(AppLocalizations l10n) {
    final id = _id.text.trim();
    if (id.isEmpty) return _tried ? l10n.chatsBotIdMissing : null;
    if (id == 'default') return l10n.chatsBotIdTaken;
    return botIdPattern.hasMatch(id) ? null : l10n.chatsBotIdInvalid;
  }

  Future<void> _create(String? cloneFrom) async {
    final l10n = AppLocalizations.of(context);
    setState(() => _tried = true);
    final name = _name.text.trim();
    if (name.isEmpty || _idError(l10n) != null) return;
    setState(() {
      _busy = true;
      _failure = null;
    });
    final role = _role.text.trim();
    final what = _what.text.trim();
    final persona = _persona.text.trim();
    try {
      final bot = await manage(
        () => ref
            .read(apiClientProvider)
            .createBot(
              body: api.BotCreate(
                id: _id.text.trim(),
                displayName: name,
                role: role.isEmpty ? null : role,
                description: what.isEmpty ? null : what,
                color: dsHex(_color),
                avatarSeed: _seed,
                cloneFrom: _clone ? cloneFrom : null,
                // A copy keeps the persona of the bot it copies.
                soul: _clone || persona.isEmpty ? null : persona,
                // A copy keeps the tools of the bot it copies.
                toolsets: _clone
                    ? null
                    : [
                        for (final t in api.BotCreateToolsetsItem.values)
                          if (_tools.contains(t)) t,
                      ],
                messageOtherBots: _clone ? null : _messageOtherBots,
                // Unset: Hermes's model, or for a copy, the copied bot's.
                model: _model == followDefault ? null : _model.$2,
                modelProvider: _model == followDefault ? null : _model.$1,
              ),
            ),
      );
      ref.invalidate(allBotsProvider);
      if (mounted) context.pushReplacement(Routes.bot(bot.id));
    } on RemoteError catch (e) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _failure = failureText(context, e, l10n.chatsNewBotFailed);
      });
    }
  }

  Future<void> _pickModel(String followLabel) async {
    final l10n = AppLocalizations.of(context);
    final api.Models models;
    try {
      models = await ref.read(modelsProvider.future);
    } on RemoteError catch (e) {
      if (mounted) {
        setState(
          () => _failure = failureText(context, e, l10n.chatsChangeFailed),
        );
      }
      return;
    }
    if (!mounted) return;
    final choice = await pickModel(
      context,
      title: l10n.chatsPickNewBotModel,
      models: models,
      followLabel: followLabel,
      current: _model,
    );
    if (choice != null) setState(() => _model = choice);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final p = DsPalette.of(context);
    final bots = ref.watch(botsProvider).value ?? const <api.Bot>[];
    final cloneFrom = _cloneFrom ?? bots.firstOrNull?.id;
    final canCreate = !_busy && (!_clone || cloneFrom != null);
    final defaultModel = ref.watch(modelsProvider).value?.default2.model;
    // A bot is made on the active machine; switch machines in Settings.
    final machineName = ref.watch(machineProvider).value?.name;
    final cloneName = bots
        .where((b) => b.id == cloneFrom)
        .firstOrNull
        ?.displayName;
    final followLabel = _clone
        ? l10n.chatsModelSameAsBot(cloneName ?? cloneFrom ?? '')
        : defaultModel == null || defaultModel.isEmpty
        ? l10n.chatsModelSameAsHermesShort
        : l10n.chatsModelSameAsHermes(defaultModel);
    final toolLabels = {
      api.BotCreateToolsetsItem.web: l10n.chatsToolWeb,
      api.BotCreateToolsetsItem.browser: l10n.chatsToolBrowser,
      api.BotCreateToolsetsItem.memory: l10n.chatsToolMemory,
      api.BotCreateToolsetsItem.file: l10n.chatsToolFiles,
      api.BotCreateToolsetsItem.terminal: l10n.chatsToolTerminal,
    };

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.close_rounded),
          tooltip: l10n.chatsClose,
          onPressed: _busy ? null : () => context.pop(),
        ),
        titleSpacing: 0,
        title: Text(l10n.chatsNewBotTitle),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: FilledButton(
              key: const ValueKey('new-bot-create'),
              style: FilledButton.styleFrom(minimumSize: const Size(64, 40)),
              onPressed: canCreate ? () => _create(cloneFrom) : null,
              child: _busy
                  ? SizedBox.square(
                      dimension: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: p.textMuted,
                      ),
                    )
                  : Text(l10n.chatsCreate),
            ),
          ),
        ],
      ),
      body: ListView(
        key: const ValueKey('new-bot-form'),
        padding: const EdgeInsets.fromLTRB(
          DsSpacing.screen,
          DsSpacing.m,
          DsSpacing.screen,
          DsSpacing.xl,
        ),
        children: [
          if (_busy) ...[
            const DsProgressBar(tone: DsTone.accent),
            const SizedBox(height: DsSpacing.s),
            Text(
              l10n.chatsNewBotCreating(_name.text.trim()),
              style: TextStyle(fontSize: 13, color: p.textMuted),
            ),
            const SizedBox(height: 14),
          ],
          if (_failure != null) ...[
            DsCard(
              tone: DsTone.danger,
              child: Text(
                _failure!,
                key: const ValueKey('new-bot-failure'),
                style: TextStyle(color: p.text),
              ),
            ),
            const SizedBox(height: 14),
          ],
          BotLookPicker(
            color: _color,
            preview: GeneratedAvatar(
              key: ValueKey('new-bot-picture-$_seed'),
              color: _color,
              seed: _seed,
              size: 72,
            ),
            enabled: !_busy,
            onColor: (c) => setState(() => _color = c),
            onShuffle: () => setState(() => _seed = DsAvatarSpec.randomSeed()),
          ),
          const SizedBox(height: 14),
          LabeledField(
            fieldKey: const ValueKey('new-bot-name'),
            label: l10n.chatsBotName,
            controller: _name,
            enabled: !_busy,
            errorText: _tried && _name.text.trim().isEmpty
                ? l10n.chatsBotNameMissing
                : null,
            onChanged: (v) => setState(() {
              if (!_idEdited) _id.text = botIdFromName(v);
            }),
          ),
          const SizedBox(height: 14),
          LabeledField(
            fieldKey: const ValueKey('new-bot-role'),
            label: l10n.chatsBotRole,
            hint: l10n.chatsBotRoleHint,
            controller: _role,
            enabled: !_busy,
          ),
          const SizedBox(height: 14),
          LabeledField(
            fieldKey: const ValueKey('new-bot-id'),
            label: l10n.chatsBotId,
            controller: _id,
            enabled: !_busy,
            mono: true,
            helperText: l10n.chatsBotIdHelp,
            errorText: _idError(l10n),
            onChanged: (_) => setState(() => _idEdited = true),
          ),
          const SizedBox(height: 14),
          LabeledField(
            fieldKey: const ValueKey('new-bot-what'),
            label: l10n.chatsBotWhat,
            hint: l10n.chatsBotWhatHint,
            controller: _what,
            enabled: !_busy,
            minLines: 2,
            maxLines: 4,
          ),
          const SizedBox(height: 14),
          _Label(l10n.chatsStartFrom),
          const SizedBox(height: 6),
          DsSegmented<bool>(
            segments: [
              DsSegment(false, l10n.chatsStartFresh),
              DsSegment(true, l10n.chatsStartClone),
            ],
            selected: _clone,
            onChanged: _busy ? null : (v) => setState(() => _clone = v),
          ),
          if (_clone) ...[
            const SizedBox(height: 10),
            DropdownButtonFormField<String>(
              key: const ValueKey('new-bot-clone-from'),
              initialValue: cloneFrom,
              items: [
                for (final b in bots)
                  DropdownMenuItem(value: b.id, child: Text(b.displayName)),
              ],
              onChanged: _busy ? null : (v) => setState(() => _cloneFrom = v),
            ),
            const SizedBox(height: DsSpacing.s),
            Text(
              l10n.chatsStartCloneNote,
              style: TextStyle(fontSize: 13, color: p.textMuted, height: 1.45),
            ),
          ],
          const SizedBox(height: 14),
          _Label(l10n.chatsSetupModel),
          const SizedBox(height: 6),
          DsCard(
            padding: EdgeInsets.zero,
            child: DsNavRow(
              key: const ValueKey('new-bot-model'),
              label: _model == followDefault ? followLabel : _model.$2,
              monoLabel: _model != followDefault,
              divider: false,
              onTap: _busy ? null : () => _pickModel(followLabel),
            ),
          ),
          if (!_clone) ...[
            const SizedBox(height: 14),
            _Label(l10n.chatsBotTools),
            const SizedBox(height: DsSpacing.s),
            Wrap(
              spacing: DsSpacing.s,
              runSpacing: DsSpacing.s,
              children: [
                for (final t in api.BotCreateToolsetsItem.values)
                  DsToggleChip(
                    label: toolLabels[t] ?? t.value,
                    selected: _tools.contains(t),
                    onChanged: _busy
                        ? null
                        : (on) => setState(
                            () => on ? _tools.add(t) : _tools.remove(t),
                          ),
                  ),
                DsToggleChip(
                  label: l10n.chatsToolOtherBots,
                  selected: _messageOtherBots,
                  onChanged: _busy
                      ? null
                      : (on) => setState(() => _messageOtherBots = on),
                ),
              ],
            ),
          ],
          const SizedBox(height: 10),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: TextButton.icon(
              key: const ValueKey('new-bot-advanced'),
              onPressed: () => setState(() => _advanced = !_advanced),
              icon: Icon(
                _advanced
                    ? Icons.expand_less_rounded
                    : Icons.expand_more_rounded,
              ),
              label: Text(l10n.chatsAdvanced),
            ),
          ),
          if (_advanced) ...[
            if (!_clone) ...[
              LabeledField(
                fieldKey: const ValueKey('new-bot-persona'),
                label: l10n.chatsSetupPersona,
                hint: l10n.chatsPersonaHint,
                controller: _persona,
                enabled: !_busy,
                minLines: 4,
                maxLines: 12,
              ),
              const SizedBox(height: 14),
            ],
            DsCard(
              padding: EdgeInsets.zero,
              child: DsNavRow(
                label: l10n.chatsMachine,
                value: machineName ?? '…',
                divider: false,
              ),
            ),
          ],
          const SizedBox(height: 18),
          Text(
            l10n.chatsNewBotFootnote,
            style: TextStyle(fontSize: 13, color: p.textMuted, height: 1.45),
          ),
        ],
      ),
    );
  }
}

class _Label extends StatelessWidget {
  const _Label(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Text(
    text,
    style: TextStyle(
      fontSize: 13,
      fontWeight: FontWeight.w500,
      color: DsPalette.of(context).textMuted,
    ),
  );
}
