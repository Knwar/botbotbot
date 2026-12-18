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
import '../../messaging/presentation/messaging_widgets.dart';
import '../../models/application/models_providers.dart';
import '../../models/presentation/model_picker.dart';
import '../../shared/bot_avatar.dart';
import '../../shared/error_state_view.dart';
import '../../usage/application/usage_providers.dart';
import '../../usage/presentation/usage_screen.dart' show usageCost, usageTokens;
import '../application/bot_profile_providers.dart';
import '../application/bots_providers.dart';
import 'appearance_sheets.dart';
import 'bot_look_picker.dart';
import 'bot_memories_screen.dart';
import 'bot_persona_screen.dart';
import 'labeled_field.dart';

/// A bot's profile (design: BotProfile): its face, name and role (Edit),
/// counts, tasks with their on/off switches, setup (model, persona, skills
/// and tools, memory), the tools it may use, and Duplicate, Hide and Delete.
class BotProfileScreen extends ConsumerStatefulWidget {
  const BotProfileScreen({super.key, required this.botId});

  final String botId;

  @override
  ConsumerState<BotProfileScreen> createState() => _BotProfileScreenState();
}

class _BotProfileScreenState extends ConsumerState<BotProfileScreen> {
  var _busy = false;

  String get _botId => widget.botId;

  void _say(String text) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));

  /// Runs a change, with the screen busy meanwhile; a refusal is said in a
  /// snackbar. Returns whether it worked.
  Future<bool> _change(Future<void> Function() call) async {
    final l10n = AppLocalizations.of(context);
    setState(() => _busy = true);
    try {
      await call();
      return true;
    } on RemoteError catch (e) {
      if (mounted) _say(failureText(context, e, l10n.chatsChangeFailed));
      return false;
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _setTools(api.BotSetup setup, {String? tool, bool? on}) =>
      _change(() async {
        final enabled = {
          for (final t in setup.toolsets)
            if (t.name == tool ? on! : t.enabled) t.name,
        };
        await manage(
          () => ref
              .read(apiClientProvider)
              .updateBotSetup(
                id: _botId,
                body: api.BotSetupUpdate(
                  toolsets: [
                    for (final t in api.BotSetupUpdateToolsetsItem.values)
                      if (enabled.contains(t.value)) t,
                  ],
                ),
              ),
        );
        ref.invalidate(botSetupProvider(_botId));
      });

  Future<void> _setMessageOtherBots(bool on) => _change(() async {
    await manage(
      () => ref
          .read(apiClientProvider)
          .updateBotSetup(
            id: _botId,
            body: api.BotSetupUpdate(messageOtherBots: on),
          ),
    );
    ref.invalidate(botSetupProvider(_botId));
  });

  /// Gives this bot a model of its own, or puts it back on Hermes's.
  Future<void> _pickModel(api.Bot bot, api.BotSetup setup) async {
    final l10n = AppLocalizations.of(context);
    final api.Models models;
    try {
      models = await ref.read(modelsProvider.future);
    } on RemoteError catch (e) {
      if (mounted) _say(failureText(context, e, l10n.chatsChangeFailed));
      return;
    }
    if (!mounted) return;
    final def = models.default2.model;
    final choice = await pickModel(
      context,
      title: l10n.chatsPickBotModel(bot.displayName),
      models: models,
      followLabel: l10n.chatsModelSameAsHermes(def),
      current: setup.model.followsDefault
          ? followDefault
          : (setup.model.provider, setup.model.model),
    );
    if (choice == null) return;
    await _change(() async {
      await manage(
        () => ref
            .read(apiClientProvider)
            .updateBotSetup(
              id: _botId,
              body: api.BotSetupUpdate(
                model: choice.$2,
                modelProvider: choice == followDefault ? null : choice.$1,
              ),
            ),
      );
      ref
        ..invalidate(botSetupProvider(_botId))
        ..invalidate(modelsProvider);
    });
  }

  Future<void> _setTaskEnabled(api.Task t, bool on) => _change(() async {
    await manage(
      () => ref
          .read(apiClientProvider)
          .updateTask(
            id: t.botId,
            jid: t.id,
            body: api.TaskUpdate(enabled: on),
          ),
    );
    ref.invalidate(tasksProvider(_botId));
  });

  Future<void> _edit(api.Bot bot) async {
    final description =
        ref.read(botSetupProvider(_botId)).value?.description ?? '';
    final edited =
        await showModalBottomSheet<
          ({api.BotUpdate update, String description})
        >(
          context: context,
          isScrollControlled: true,
          useSafeArea: true,
          builder: (context) => _EditSheet(bot: bot, description: description),
        );
    if (edited == null || !mounted) return;
    await _change(() async {
      final client = ref.read(apiClientProvider);
      await manage(() => client.updateBot(id: _botId, body: edited.update));
      if (edited.description != description.trim()) {
        await manage(
          () => client.updateBotSetup(
            id: _botId,
            body: api.BotSetupUpdate(description: edited.description),
          ),
        );
      }
      ref
        ..invalidate(allBotsProvider)
        ..invalidate(botSetupProvider(_botId));
    });
  }

  Future<void> _duplicate(api.Bot bot) async {
    final l10n = AppLocalizations.of(context);
    final copy = await showDialog<api.BotDuplicate>(
      context: context,
      builder: (context) => _DuplicateDialog(bot: bot),
    );
    if (copy == null || !mounted) return;
    api.Bot? made;
    final ok = await _change(() async {
      made = await manage(
        () => ref.read(apiClientProvider).duplicateBot(id: _botId, body: copy),
      );
      ref.invalidate(allBotsProvider);
    });
    if (ok && mounted && made != null) {
      _say(l10n.chatsDuplicated(made!.displayName));
      await context.push(Routes.bot(made!.id));
    }
  }

  /// Hides the bot from Chats, or shows a hidden one there again.
  Future<void> _setHidden(bool hidden) async {
    final l10n = AppLocalizations.of(context);
    final ok = await _change(() async {
      await manage(
        () => ref
            .read(apiClientProvider)
            .updateBot(
              id: _botId,
              body: api.BotUpdate(hidden: hidden),
            ),
      );
      ref.invalidate(allBotsProvider);
    });
    if (!ok || !mounted) return;
    _say(hidden ? l10n.chatsHidden : l10n.chatsUnhidden);
    if (hidden) context.go(Routes.home);
  }

  Future<void> _delete(api.Bot bot) async {
    final l10n = AppLocalizations.of(context);
    final p = DsPalette.of(context);
    final sure = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.chatsDeleteBotTitle(bot.displayName)),
        content: Text(l10n.chatsDeleteBotMessage),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(l10n.chatsCancel),
          ),
          TextButton(
            key: const ValueKey('bot-delete-confirm'),
            style: TextButton.styleFrom(foregroundColor: p.danger),
            onPressed: () => Navigator.pop(context, true),
            child: Text(l10n.chatsDeleteBot),
          ),
        ],
      ),
    );
    if (sure != true || !mounted) return;
    final ok = await _change(() async {
      await manage(() => ref.read(apiClientProvider).deleteBot(id: _botId));
      ref.invalidate(allBotsProvider);
    });
    if (ok && mounted) {
      _say(l10n.chatsDeleted(bot.displayName));
      context.go(Routes.home);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final setup = ref.watch(botSetupProvider(_botId));
    final bot = ref.watch(botProvider(_botId)).value ?? setup.value?.bot;
    return Scaffold(
      appBar: AppBar(
        actions: [
          if (bot != null)
            TextButton(
              key: const ValueKey('bot-edit'),
              onPressed: _busy ? null : () => _edit(bot),
              child: Text(l10n.chatsEdit),
            ),
          const SizedBox(width: 8),
        ],
        bottom: _busy
            ? const PreferredSize(
                preferredSize: Size.fromHeight(4),
                child: DsProgressBar(tone: DsTone.accent),
              )
            : null,
      ),
      body: switch (setup) {
        AsyncValue(:final value?) => _content(context, bot ?? value.bot, value),
        AsyncValue(:final error?) => ErrorStateView(
          error: error,
          onRetry: () => ref.invalidate(botSetupProvider(_botId)),
        ),
        _ => DsStateView.loading(title: l10n.chatsProfileLoading),
      },
    );
  }

  Widget _content(BuildContext context, api.Bot bot, api.BotSetup setup) {
    final l10n = AppLocalizations.of(context);
    final p = DsPalette.of(context);
    final running = ref
        .watch(activityProvider)
        .value
        ?.running
        .any((r) => r.botId == _botId);
    final machine = ref.watch(machineProvider).value?.name;
    final tasks = ref.watch(tasksProvider(_botId)).value ?? const <api.Task>[];
    final usage = ref.watch(usageProvider((botId: _botId, days: 30))).value;
    final isMain = _botId == 'default';
    final toolLabels = {
      'web': l10n.chatsToolWeb,
      'browser': l10n.chatsToolBrowser,
      'memory': l10n.chatsToolMemory,
      'file': l10n.chatsToolFiles,
      'terminal': l10n.chatsToolTerminal,
    };
    final settable = {
      for (final t in api.BotSetupUpdateToolsetsItem.values) t.value,
    };

    return RefreshIndicator(
      onRefresh: () async {
        ref
          ..invalidate(tasksProvider(_botId))
          ..invalidate(activityProvider);
        await ref
            .refresh(botSetupProvider(_botId).future)
            .then((_) {}, onError: (_) {});
      },
      child: ListView(
        padding: const EdgeInsets.only(bottom: DsSpacing.l),
        children: [
          Center(child: BotAvatar(bot: bot, size: 88)),
          const SizedBox(height: 8),
          Text(
            bot.displayName,
            textAlign: TextAlign.center,
            style: DsTheme.display(context, size: 26),
          ),
          if (bot.role case final role? when role.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(
                role,
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 14, color: p.textMuted),
              ),
            ),
          if (setup.description.trim().isNotEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(32, 8, 32, 0),
              child: Text(
                setup.description.trim(),
                key: const ValueKey('bot-description'),
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 14, color: p.text, height: 1.45),
              ),
            ),
          if (running ?? false)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Center(
                child: DsTag(
                  machine == null ? l10n.chatsRunningTask : l10n.chatsRunningOn,
                  tone: DsTone.ok,
                  filled: true,
                  trailing: machine == null
                      ? null
                      : TextSpan(
                          text: ' $machine',
                          style: DsTheme.mono(
                            context,
                            size: 12,
                          ).copyWith(color: p.ok, height: 1),
                        ),
                ),
              ),
            ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
            child: Row(
              spacing: DsSpacing.s,
              children: [
                Expanded(
                  child: DsStatTile(
                    value: '${setup.counts.tasks}',
                    label: l10n.chatsStatTasks,
                    onTap: () => context.push(Routes.threads(_botId)),
                  ),
                ),
                Expanded(
                  child: DsStatTile(
                    value: '${setup.counts.threads}',
                    label: l10n.chatsStatThreads,
                    onTap: () => context.push(Routes.threads(_botId)),
                  ),
                ),
                Expanded(
                  child: DsStatTile(
                    value: '${setup.counts.memories}',
                    label: l10n.chatsStatMemories,
                    onTap: () => _openMemories(bot),
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (tasks.isNotEmpty) ...[
                  DsSectionLabel(l10n.chatsSectionTasks),
                  for (final (i, t) in tasks.indexed)
                    DsNavRow(
                      label: t.name,
                      value: t.enabled
                          ? t.schedule.display
                          : l10n.chatsTaskPausedSchedule(t.schedule.display),
                      divider: i < tasks.length - 1,
                      onTap: () => context.push(Routes.task(t.botId, t.id)),
                      trailing: DsSwitch(
                        value: t.enabled,
                        label: l10n.chatsTaskEnabled(t.name),
                        onChanged: _busy
                            ? null
                            : (on) => _setTaskEnabled(t, on),
                      ),
                    ),
                ],
                DsSectionLabel(l10n.chatsSectionSetup),
                DsNavRow(
                  label: l10n.chatsSetupModel,
                  value: setup.model.followsDefault
                      ? l10n.chatsModelSameAsHermes(setup.model.model)
                      : setup.model.model,
                  monoValue: !setup.model.followsDefault,
                  // The main bot's model is Hermes's default, set in Models.
                  onTap: _busy
                      ? null
                      : isMain
                      ? () => context.push(Routes.models)
                      : () => _pickModel(bot, setup),
                ),
                DsNavRow(
                  key: const ValueKey('bot-persona'),
                  label: l10n.chatsSetupPersona,
                  value: 'SOUL.md',
                  monoValue: true,
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => BotPersonaScreen(botId: _botId),
                    ),
                  ),
                ),
                DsNavRow(
                  label: l10n.chatsSetupSkills,
                  value: l10n.chatsSkillsSummary(
                    setup.skillsOn,
                    setup.mcpServers,
                  ),
                  onTap: () => context.push(Routes.capabilities(botId: _botId)),
                ),
                DsNavRow(
                  key: const ValueKey('bot-integrations'),
                  label: l10n.integTitle,
                  value: l10n.integBotValue,
                  onTap: () => context.push(Routes.integrations(botId: _botId)),
                ),
                DsNavRow(
                  key: const ValueKey('bot-memory'),
                  label: l10n.chatsSetupMemory,
                  value: l10n.chatsMemoryViewEdit,
                  onTap: () => _openMemories(bot),
                ),
                DsNavRow(
                  key: const ValueKey('bot-library'),
                  label: l10n.libraryTitle,
                  onTap: () => context.push(Routes.library(botId: _botId)),
                ),
                DsNavRow(
                  key: const ValueKey('bot-usage'),
                  label: l10n.usageTitle,
                  value: usage == null
                      ? null
                      : l10n.usageBotValue(
                          usageTokens(
                            context,
                            usage.totals.inputTokens +
                                usage.totals.outputTokens,
                          ),
                          usageCost(context, usage.totals.costUsd),
                        ),
                  onTap: () => context.push(Routes.usage(botId: _botId)),
                ),
                DsNavRow(
                  key: const ValueKey('bot-webhooks'),
                  label: l10n.webhooksTitle,
                  divider: false,
                  onTap: () => context.push(Routes.webhooks(botId: _botId)),
                ),
                DsSectionLabel(l10n.appearanceSection),
                DsNavRow(
                  key: const ValueKey('bot-picture'),
                  label: l10n.appearancePicture,
                  value: bot.appearance?.avatar.kind == api.BotAvatarKind.photo
                      ? l10n.appearancePhoto
                      : l10n.appearanceGenerated,
                  leading: BotAvatar(bot: bot, size: 28),
                  onTap: () => showBotPictureSheet(context, _botId),
                ),
                DsNavRow(
                  key: const ValueKey('bot-background'),
                  label: l10n.appearanceBackground,
                  value: backgroundName(l10n, bot.appearance?.background),
                  divider: false,
                  onTap: () => showBackgroundSheet(context, _botId),
                ),
                MessagingSection(botId: _botId),
                DsSectionLabel(l10n.chatsSectionTools),
                for (final t in setup.toolsets)
                  DsNavRow(
                    label: toolLabels[t.name] ?? t.label,
                    trailing: DsSwitch(
                      value: t.enabled,
                      label: toolLabels[t.name] ?? t.label,
                      onChanged: _busy || !settable.contains(t.name)
                          ? null
                          : (on) => _setTools(setup, tool: t.name, on: on),
                    ),
                  ),
                DsNavRow(
                  label: l10n.chatsToolOtherBots,
                  divider: false,
                  trailing: DsSwitch(
                    value: setup.messageOtherBots,
                    label: l10n.chatsToolOtherBots,
                    onChanged: _busy ? null : _setMessageOtherBots,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: DsSpacing.m),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              children: [
                TextButton(
                  key: const ValueKey('bot-duplicate'),
                  style: TextButton.styleFrom(foregroundColor: p.text),
                  onPressed: _busy ? null : () => _duplicate(bot),
                  child: Text(l10n.chatsDuplicate),
                ),
                if (!isMain)
                  TextButton(
                    key: const ValueKey('bot-hide'),
                    style: TextButton.styleFrom(foregroundColor: p.text),
                    onPressed: _busy ? null : () => _setHidden(!bot.hidden),
                    child: Text(bot.hidden ? l10n.chatsUnhide : l10n.chatsHide),
                  ),
                if (!isMain)
                  TextButton(
                    key: const ValueKey('bot-delete'),
                    style: TextButton.styleFrom(foregroundColor: p.danger),
                    onPressed: _busy ? null : () => _delete(bot),
                    child: Text(l10n.chatsDeleteBot),
                  ),
              ],
            ),
          ),
          if (isMain)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Text(
                l10n.chatsMainBotNote,
                style: TextStyle(fontSize: 13, color: p.textMuted),
              ),
            ),
        ],
      ),
    );
  }

  Future<void> _openMemories(api.Bot bot) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => BotMemoriesScreen(bot: bot)),
    );
    // Counts change when memories are edited or forgotten.
    ref.invalidate(botSetupProvider(_botId));
  }
}

/// Edit a bot's look, name and role; pops the change (null: cancelled).
/// Edits the bot's look, name, role and what it does; pops the changes
/// (null: dismissed).
class _EditSheet extends StatefulWidget {
  const _EditSheet({required this.bot, required this.description});
  final api.Bot bot;
  final String description;

  @override
  State<_EditSheet> createState() => _EditSheetState();
}

class _EditSheetState extends State<_EditSheet> {
  late final _name = TextEditingController(text: widget.bot.displayName);
  late final _role = TextEditingController(text: widget.bot.role ?? '');
  late final _what = TextEditingController(text: widget.description);
  late var _color = dsParseHex(widget.bot.color) ?? DsBotColors.yellow;

  @override
  void dispose() {
    _name.dispose();
    _role.dispose();
    _what.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final name = _name.text.trim();
    return Padding(
      padding: EdgeInsets.fromLTRB(
        DsSpacing.screen,
        DsSpacing.m,
        DsSpacing.screen,
        DsSpacing.m + MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              l10n.chatsEditBotTitle,
              style: DsTheme.display(context, size: 20),
            ),
            const SizedBox(height: DsSpacing.m),
            BotLookPicker(
              color: _color,
              preview: GeneratedBotAvatar(
                bot: widget.bot,
                color: _color,
                size: 72,
              ),
              onColor: (c) => setState(() => _color = c),
            ),
            const SizedBox(height: 14),
            LabeledField(
              fieldKey: const ValueKey('edit-bot-name'),
              label: l10n.chatsBotName,
              controller: _name,
              onChanged: (_) => setState(() {}),
            ),
            const SizedBox(height: 14),
            LabeledField(
              fieldKey: const ValueKey('edit-bot-role'),
              label: l10n.chatsBotRole,
              controller: _role,
            ),
            const SizedBox(height: 14),
            LabeledField(
              fieldKey: const ValueKey('edit-bot-what'),
              label: l10n.chatsBotWhat,
              hint: l10n.chatsBotWhatHint,
              controller: _what,
              minLines: 2,
              maxLines: 5,
            ),
            const SizedBox(height: DsSpacing.l),
            FilledButton(
              key: const ValueKey('edit-bot-save'),
              onPressed: name.isEmpty
                  ? null
                  : () => Navigator.pop(context, (
                      update: api.BotUpdate(
                        displayName: _name.text.trim(),
                        role: _role.text.trim(),
                        color: dsHex(_color),
                      ),
                      description: _what.text.trim(),
                    )),
              child: Text(l10n.chatsSave),
            ),
          ],
        ),
      ),
    );
  }
}

/// Asks the copy's name and ID; pops them (null: cancelled).
class _DuplicateDialog extends StatefulWidget {
  const _DuplicateDialog({required this.bot});
  final api.Bot bot;

  @override
  State<_DuplicateDialog> createState() => _DuplicateDialogState();
}

class _DuplicateDialogState extends State<_DuplicateDialog> {
  late final _name = TextEditingController();
  late final _id = TextEditingController();

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_name.text.isEmpty) {
      _name.text = AppLocalizations.of(context)
          .chatsCopyName(widget.bot.displayName);
      _id.text = botIdFromName(_name.text);
    }
  }

  @override
  void dispose() {
    _name.dispose();
    _id.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final id = _id.text.trim();
    final idOk = botIdPattern.hasMatch(id) && id != 'default';
    return AlertDialog(
      title: Text(l10n.chatsDuplicateTitle(widget.bot.displayName)),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          LabeledField(
            label: l10n.chatsBotName,
            controller: _name,
            onChanged: (v) => setState(() => _id.text = botIdFromName(v)),
          ),
          const SizedBox(height: 14),
          LabeledField(
            label: l10n.chatsBotId,
            controller: _id,
            mono: true,
            errorText: idOk || id.isEmpty ? null : l10n.chatsBotIdInvalid,
            onChanged: (_) => setState(() {}),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(l10n.chatsCancel),
        ),
        TextButton(
          key: const ValueKey('duplicate-confirm'),
          onPressed: !idOk || _name.text.trim().isEmpty
              ? null
              : () => Navigator.pop(
                  context,
                  api.BotDuplicate(id: id, displayName: _name.text.trim()),
                ),
          child: Text(l10n.chatsDuplicate),
        ),
      ],
    );
  }
}
