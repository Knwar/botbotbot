import 'package:companion_api/companion_api.dart' as api;
import 'package:design_system/design_system.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router.dart';
import '../../../data/remote/companion_gateway.dart'
    show RejectedError, RemoteError;
import '../../../data/remote/management.dart';
import '../../../l10n/gen/app_localizations.dart';
import '../../bots/application/bots_providers.dart';
import '../../shared/bot_avatar.dart';
import '../../shared/error_state_view.dart';
import '../application/tasks_providers.dart';
import '../domain/schedule_draft.dart';
import 'task_format.dart';

/// Make a task, or edit [taskId] (design: NewTask). Saving creates or
/// updates the Hermes job, then opens the task's thread.
class NewTaskScreen extends ConsumerWidget {
  const NewTaskScreen({
    super.key,
    required this.botId,
    this.taskId,
    this.prompt,
  });

  final String botId;
  final String? taskId;

  /// The words to start from (a chat message turned into a task).
  final String? prompt;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final id = taskId;
    if (id == null) {
      return _TaskForm(botId: botId, prompt: prompt);
    }
    final key = (botId: botId, taskId: id);
    final task = ref.watch(taskProvider(key));
    return task.when(
      data: (t) => _TaskForm(botId: botId, task: t),
      loading: () => _Frame(
        botId: botId,
        editing: true,
        child: DsStateView.loading(
          title: AppLocalizations.of(context).tasksLoading,
        ),
      ),
      error: (e, _) => _Frame(
        botId: botId,
        editing: true,
        child: ErrorStateView(
          error: e,
          onRetry: () => ref.invalidate(taskProvider(key)),
        ),
      ),
    );
  }
}

/// The screen's header (close, title, "for" the bot) around [child].
class _Frame extends ConsumerWidget {
  const _Frame({
    required this.botId,
    required this.editing,
    required this.child,
    this.bottom,
  });

  final String botId;
  final bool editing;
  final Widget child;
  final Widget? bottom;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final p = DsPalette.of(context);
    final bot = ref.watch(botProvider(botId)).value;
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 8, 16, 0),
              child: Row(
                children: [
                  IconButton(
                    tooltip: l10n.tasksClose,
                    icon: const Icon(Icons.close_rounded),
                    onPressed: () => context.canPop()
                        ? context.pop()
                        : context.go(Routes.activity),
                  ),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Semantics(
                      header: true,
                      child: Text(
                        editing ? l10n.tasksEditTitle : l10n.tasksNewTitle,
                        style: DsTheme.display(
                          context,
                          size: 20,
                          weight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                  if (bot != null) ...[
                    Text(
                      l10n.tasksFor,
                      style: TextStyle(fontSize: 14, color: p.textMuted),
                    ),
                    const SizedBox(width: 8),
                    BotAvatar(bot: bot, size: 24),
                    const SizedBox(width: 8),
                    Text(
                      bot.displayName,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: p.text,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            Expanded(child: child),
            ?bottom,
          ],
        ),
      ),
    );
  }
}

class _TaskForm extends ConsumerStatefulWidget {
  const _TaskForm({required this.botId, this.task, this.prompt});

  final String botId;

  /// The task being edited; null makes a new one.
  final api.Task? task;
  final String? prompt;

  @override
  ConsumerState<_TaskForm> createState() => _TaskFormState();
}

class _TaskFormState extends ConsumerState<_TaskForm> {
  late final api.Task? _task = widget.task;
  late final _prompt = TextEditingController(
    text: _task?.prompt ?? widget.prompt ?? '',
  );
  late final _name = TextEditingController(text: _task?.name ?? '');
  late final _custom = TextEditingController(text: _draft.custom);

  late ScheduleDraft _draft = _task == null
      ? const ScheduleDraft()
      : ScheduleDraft.fromSchedule(_task.schedule);
  late api.TaskReportTo _reportTo = _task?.reportTo ?? api.TaskReportTo.thread;
  late api.TaskNotify _notify = _task?.notify ?? api.TaskNotify.changes;
  late String? _model = _task?.model;
  late String? _modelProvider = _task?.modelProvider;
  late String? _timezone = _task == null
      ? ref.read(deviceTimeZoneProvider)
      : _task.timezone;
  bool _runNow = false;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    // The platform answers asynchronously: a new task takes the phone's
    // zone once known, unless one is set already.
    if (_task == null) {
      ref.listenManual(deviceTimeZoneProvider, (_, zone) {
        if (_timezone == null && zone != null) setState(() => _timezone = zone);
      });
    }
    _prompt.addListener(_changed);
    _custom.addListener(() {
      _set(_draft.copyWith(custom: _custom.text));
    });
  }

  @override
  void dispose() {
    _prompt.dispose();
    _name.dispose();
    _custom.dispose();
    super.dispose();
  }

  void _changed() => setState(() {});

  void _set(ScheduleDraft d) => setState(() => _draft = d);

  bool get _canSave =>
      !_saving && _prompt.text.trim().isNotEmpty && _draft.compile() != null;

  /// A name from the task's first words when none was typed.
  static String _nameFrom(String prompt) {
    final line = prompt.split('\n').first.trim();
    return line.length <= 40 ? line : '${line.substring(0, 39).trim()}…';
  }

  Future<void> _save() async {
    final schedule = _draft.compile();
    final prompt = _prompt.text.trim();
    if (schedule == null || prompt.isEmpty) return;
    final name = _name.text.trim().isEmpty
        ? _nameFrom(prompt)
        : _name.text.trim();
    final l10n = AppLocalizations.of(context);
    final client = ref.read(apiClientProvider);
    final old = _task;
    setState(() => _saving = true);
    try {
      final api.Task saved;
      if (old == null) {
        saved = await manage(
          () => client.createTask(
            id: widget.botId,
            body: api.TaskCreate(
              name: name,
              prompt: prompt,
              schedule: schedule,
              timezone: _timezone,
              reportTo: api.TaskCreateReportTo.fromJson(_reportTo.value),
              notify: api.TaskCreateNotify.fromJson(_notify.value),
              model: _model,
              modelProvider: _model == null ? null : _modelProvider,
              runNow: _runNow ? true : null,
            ),
          ),
        );
      } else {
        saved = await manage(
          () => client.updateTask(
            id: widget.botId,
            jid: old.id,
            body: api.TaskUpdate(
              name: name,
              prompt: prompt,
              schedule: schedule,
              timezone: _timezone,
              reportTo: api.TaskUpdateReportTo.fromJson(_reportTo.value),
              notify: api.TaskUpdateNotify.fromJson(_notify.value),
              // An empty model sets the task back to following the bot.
              model: _model ?? '',
              modelProvider: _model == null ? null : _modelProvider,
            ),
          ),
        );
        if (_runNow) {
          await manage(() => client.runTask(id: widget.botId, jid: old.id));
        }
      }
      refreshTasks(ref, (botId: widget.botId, taskId: saved.id));
      if (!mounted) return;
      if (old == null) {
        context.pushReplacement(Routes.task(widget.botId, saved.id));
      } else if (context.canPop()) {
        context.pop();
      } else {
        context.go(Routes.task(widget.botId, saved.id));
      }
    } on RemoteError catch (e) {
      if (!mounted) return;
      final detail = e is RejectedError ? e.detail : null;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(detail ?? l10n.tasksSaveFailed)));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _pickTime() async {
    final t = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: _draft.hour, minute: _draft.minute),
    );
    if (t != null) _set(_draft.copyWith(hour: t.hour, minute: t.minute));
  }

  Future<void> _pickMoment() async {
    final now = DateTime.now();
    final start = _draft.at ?? now.add(const Duration(hours: 1));
    final day = await showDatePicker(
      context: context,
      initialDate: start.isBefore(now) ? now : start,
      firstDate: DateUtils.dateOnly(now),
      lastDate: now.add(const Duration(days: 365)),
    );
    if (day == null || !mounted) return;
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(start),
    );
    if (time == null) return;
    _set(
      _draft.copyWith(
        onceMode: OnceMode.at,
        at: DateTime(day.year, day.month, day.day, time.hour, time.minute),
      ),
    );
  }

  Future<void> _pickTimeZone() async {
    final l10n = AppLocalizations.of(context);
    final ml = MaterialLocalizations.of(context);
    final field = TextEditingController(text: _timezone ?? '');
    final zone = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.tasksTimeZone),
        content: TextField(
          controller: field,
          autofocus: true,
          decoration: InputDecoration(helperText: l10n.tasksTimeZoneHelp),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(ml.cancelButtonLabel),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, field.text.trim()),
            child: Text(ml.okButtonLabel),
          ),
        ],
      ),
    );
    field.dispose();
    if (zone != null) setState(() => _timezone = zone.isEmpty ? null : zone);
  }

  Future<void> _pickModel(String botName) async {
    final picked =
        await showModalBottomSheet<({String? model, String? provider})>(
          context: context,
          isScrollControlled: true,
          builder: (context) => _ModelSheet(botName: botName, current: _model),
        );
    if (picked == null) return;
    setState(() {
      _model = picked.model;
      _modelProvider = picked.provider;
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final p = DsPalette.of(context);
    final botName =
        ref.watch(botProvider(widget.botId)).value?.displayName ?? widget.botId;
    final label = TextStyle(
      fontSize: 13,
      fontWeight: FontWeight.w500,
      color: p.textMuted,
    );
    final help = TextStyle(fontSize: 13, color: p.textMuted);

    return _Frame(
      botId: widget.botId,
      editing: _task != null,
      bottom: _BottomBar(
        runNow: _runNow,
        onRunNow: (v) => setState(() => _runNow = v),
        onSave: _canSave ? _save : null,
        saving: _saving,
      ),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
        children: [
          Text(l10n.tasksPromptLabel(botName), style: label),
          const SizedBox(height: 6),
          TextField(
            key: const ValueKey('task-prompt'),
            controller: _prompt,
            minLines: 3,
            maxLines: 8,
            maxLength: 4800,
            buildCounter: _noCounter,
            textCapitalization: TextCapitalization.sentences,
          ),
          const SizedBox(height: 6),
          Text(l10n.tasksPromptHelp, style: help),
          const SizedBox(height: 14),
          Text(l10n.tasksNameLabel, style: label),
          const SizedBox(height: 6),
          TextField(
            key: const ValueKey('task-name'),
            controller: _name,
            maxLength: 120,
            buildCounter: _noCounter,
            textCapitalization: TextCapitalization.sentences,
            decoration: InputDecoration(hintText: l10n.tasksNameHint),
          ),
          const SizedBox(height: 14),
          Text(l10n.tasksWhen, style: label),
          const SizedBox(height: 8),
          DsSegmented<TaskWhen>(
            segments: [
              DsSegment(TaskWhen.once, l10n.tasksOnce),
              DsSegment(TaskWhen.repeating, l10n.tasksRepeating),
            ],
            selected: _draft.when,
            onChanged: (w) => _set(_draft.copyWith(when: w)),
          ),
          const SizedBox(height: 8),
          if (_draft.when == TaskWhen.repeating)
            ..._repeating(context)
          else
            ..._once(context),
          if (_draft.when == TaskWhen.repeating)
            DsNavRow(
              label: l10n.tasksTimeZone,
              value: _timezone ?? l10n.tasksTimeZoneMachine,
              onTap: _pickTimeZone,
            ),
          const SizedBox(height: 14),
          Text(l10n.tasksReportTo, style: label),
          _RadioRow(
            label: l10n.tasksReportThread,
            note: l10n.tasksRecommended,
            selected: _reportTo == api.TaskReportTo.thread,
            onTap: () => setState(() => _reportTo = api.TaskReportTo.thread),
            divider: true,
          ),
          _RadioRow(
            label: l10n.tasksReportChat(botName),
            selected: _reportTo == api.TaskReportTo.chat,
            onTap: () => setState(() => _reportTo = api.TaskReportTo.chat),
          ),
          const SizedBox(height: 14),
          Text(l10n.tasksNotify, style: label),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final (n, text) in [
                (api.TaskNotify.changes, l10n.tasksNotifyChanges),
                (api.TaskNotify.always, l10n.tasksNotifyAlways),
                (api.TaskNotify.never, l10n.tasksNotifyNever),
              ])
                DsToggleChip(
                  label: text,
                  selected: _notify == n,
                  onChanged: (_) => setState(() => _notify = n),
                ),
            ],
          ),
          const SizedBox(height: 14),
          DsNavRow(
            label: l10n.tasksModel,
            value: _model ?? l10n.tasksModelFollows(botName),
            onTap: () => _pickModel(botName),
            divider: false,
          ),
        ],
      ),
    );
  }

  List<Widget> _repeating(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final d = _draft;
    return [
      Wrap(
        spacing: 6,
        runSpacing: 6,
        children: [
          for (final (preset, text) in [
            (RepeatPreset.hours, l10n.tasksPresetHours),
            (RepeatPreset.daily, l10n.tasksPresetDaily),
            (RepeatPreset.weekdays, l10n.tasksPresetWeekdays),
            (RepeatPreset.weekly, l10n.tasksPresetWeekly),
            (RepeatPreset.custom, l10n.tasksPresetCustom),
          ])
            DsToggleChip(
              label: text,
              selected: d.preset == preset,
              onChanged: (_) => _set(d.copyWith(preset: preset)),
            ),
        ],
      ),
      const SizedBox(height: 8),
      if (d.preset == RepeatPreset.weekly) ...[
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            for (var day = DateTime.monday; day <= DateTime.sunday; day++)
              DsFilterPill(
                label: taskWeekday(context, day),
                selected: d.weekday == day,
                onTap: () => _set(d.copyWith(weekday: day)),
              ),
          ],
        ),
        const SizedBox(height: 8),
      ],
      switch (d.preset) {
        RepeatPreset.hours => _ScheduleCard(
          code: d.compile(),
          child: Row(
            children: [
              IconButton(
                tooltip: l10n.tasksLessOften,
                onPressed: d.everyHours > 1
                    ? () => _set(d.copyWith(everyHours: d.everyHours - 1))
                    : null,
                icon: const Icon(Icons.remove_rounded),
              ),
              Flexible(
                child: Text(
                  l10n.tasksEveryHours(d.everyHours),
                  style: DsTheme.display(
                    context,
                    size: 20,
                    weight: FontWeight.w600,
                  ),
                ),
              ),
              IconButton(
                tooltip: l10n.tasksMoreOften,
                onPressed: d.everyHours < 23
                    ? () => _set(d.copyWith(everyHours: d.everyHours + 1))
                    : null,
                icon: const Icon(Icons.add_rounded),
              ),
            ],
          ),
        ),
        RepeatPreset.custom => TextField(
          key: const ValueKey('task-custom'),
          controller: _custom,
          style: DsTheme.mono(context, size: 15),
          decoration: InputDecoration(
            hintText: l10n.tasksCustomHint,
            helperText: l10n.tasksCustomHelp,
          ),
        ),
        _ => _ScheduleCard(
          code: d.compile(),
          onTap: _pickTime,
          semanticsLabel: l10n.tasksPickTime,
          child: _TimeAndHint(
            time: taskTime(context, d.hour, d.minute),
            hint: switch (d.nextRun(DateTime.now())) {
              final next? => taskNextRun(context, next),
              null => null,
            },
          ),
        ),
      },
      const SizedBox(height: 4),
    ];
  }

  List<Widget> _once(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final d = _draft;
    final inChoices = [15, 30, 60, 180];
    return [
      Wrap(
        spacing: 6,
        runSpacing: 6,
        children: [
          for (final m in inChoices)
            DsToggleChip(
              label: m < 60
                  ? l10n.tasksInMinutes(m)
                  : l10n.tasksInHours(m ~/ 60),
              selected: d.onceMode == OnceMode.inMinutes && d.inMinutes == m,
              onChanged: (_) =>
                  _set(d.copyWith(onceMode: OnceMode.inMinutes, inMinutes: m)),
            ),
          DsToggleChip(
            label: l10n.tasksOnceAt,
            selected: d.onceMode == OnceMode.at,
            onChanged: (_) => _pickMoment(),
          ),
        ],
      ),
      const SizedBox(height: 8),
      if (d.onceMode == OnceMode.at)
        _ScheduleCard(
          code: null,
          onTap: _pickMoment,
          semanticsLabel: l10n.tasksOnceAt,
          child: _TimeAndHint(
            time: d.at == null ? l10n.tasksOncePick : taskWhen(context, d.at!),
          ),
        ),
    ];
  }

  static Widget? _noCounter(
    BuildContext context, {
    required int currentLength,
    required bool isFocused,
    required int? maxLength,
  }) => null;
}

/// The surface holding the chosen schedule, with its Hermes string in mono
/// at the end (so the user sees what will be saved).
class _ScheduleCard extends StatelessWidget {
  const _ScheduleCard({
    required this.child,
    required this.code,
    this.onTap,
    this.semanticsLabel,
  });

  final Widget child;
  final String? code;
  final VoidCallback? onTap;
  final String? semanticsLabel;

  @override
  Widget build(BuildContext context) {
    final p = DsPalette.of(context);
    return Semantics(
      button: onTap != null,
      label: semanticsLabel,
      child: Material(
        color: p.surface,
        borderRadius: BorderRadius.circular(DsRadius.field),
        child: InkWell(
          borderRadius: BorderRadius.circular(DsRadius.field),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            child: Row(
              children: [
                Expanded(child: child),
                if (code != null)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: p.background,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      code!,
                      style: DsTheme.mono(context)
                          .copyWith(color: p.textMuted, height: 1.2),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _TimeAndHint extends StatelessWidget {
  const _TimeAndHint({required this.time, this.hint});

  final String time;
  final String? hint;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    mainAxisSize: MainAxisSize.min,
    children: [
      Text(
        time,
        style: DsTheme.display(context, size: 22, weight: FontWeight.w600),
      ),
      if (hint != null) ...[
        const SizedBox(height: 2),
        Text(
          hint!,
          style: TextStyle(
            fontSize: 13,
            color: DsPalette.of(context).textMuted,
          ),
        ),
      ],
    ],
  );
}

/// One choice of "Report to": a radio, its label and an optional note.
class _RadioRow extends StatelessWidget {
  const _RadioRow({
    required this.label,
    required this.selected,
    required this.onTap,
    this.note,
    this.divider = false,
  });

  final String label;
  final String? note;
  final bool selected;
  final VoidCallback onTap;
  final bool divider;

  @override
  Widget build(BuildContext context) {
    final p = DsPalette.of(context);
    return Semantics(
      checked: selected,
      inMutuallyExclusiveGroup: true,
      button: true,
      child: InkWell(
        onTap: onTap,
        child: Container(
          height: 50,
          decoration: BoxDecoration(
            border: divider
                ? Border(bottom: BorderSide(color: p.divider))
                : null,
          ),
          child: Row(
            children: [
              Container(
                width: 22,
                height: 22,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: selected ? p.accent : p.textFaint,
                    width: 2,
                  ),
                ),
                child: selected
                    ? Container(
                        width: 10,
                        height: 10,
                        decoration: BoxDecoration(
                          color: p.accent,
                          shape: BoxShape.circle,
                        ),
                      )
                    : null,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  label,
                  style: TextStyle(fontSize: 15, color: p.text),
                ),
              ),
              if (note != null)
                Text(note!, style: TextStyle(fontSize: 13, color: p.textMuted)),
            ],
          ),
        ),
      ),
    );
  }
}

/// "Run once now" (a toggle: the first run starts as soon as the task is
/// saved) and "Save task".
class _BottomBar extends StatelessWidget {
  const _BottomBar({
    required this.runNow,
    required this.onRunNow,
    required this.onSave,
    required this.saving,
  });

  final bool runNow;
  final ValueChanged<bool> onRunNow;
  final VoidCallback? onSave;
  final bool saving;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final p = DsPalette.of(context);
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
      decoration: BoxDecoration(
        color: p.chrome,
        border: Border(top: BorderSide(color: p.border)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Semantics(
              toggled: runNow,
              child: OutlinedButton.icon(
                key: const ValueKey('task-run-now'),
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size.fromHeight(48),
                  foregroundColor: runNow ? p.accent : p.text,
                  backgroundColor: runNow ? p.accentSurface : null,
                  side: BorderSide(color: runNow ? p.accent : p.border),
                ),
                onPressed: () => onRunNow(!runNow),
                icon: runNow
                    ? const Icon(Icons.check_rounded, size: 18)
                    : const SizedBox.shrink(),
                label: Text(l10n.tasksRunOnceNow),
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: FilledButton(
              key: const ValueKey('task-save'),
              style: FilledButton.styleFrom(
                minimumSize: const Size.fromHeight(48),
              ),
              onPressed: onSave,
              child: saving
                  ? SizedBox.square(
                      dimension: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: p.onAccent,
                      ),
                    )
                  : Text(l10n.tasksSave),
            ),
          ),
        ],
      ),
    );
  }
}

/// Picks the task's model: follow the bot, or one model of a provider.
class _ModelSheet extends ConsumerWidget {
  const _ModelSheet({required this.botName, required this.current});

  final String botName;
  final String? current;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final p = DsPalette.of(context);
    final models = ref.watch(taskModelsProvider);
    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.75,
        ),
        child: models.when(
          loading: () => SizedBox(
            height: 200,
            child: DsStateView.loading(title: l10n.tasksLoading),
          ),
          error: (e, _) => SizedBox(
            height: 320,
            child: ErrorStateView(
              error: e,
              onRetry: () => ref.invalidate(taskModelsProvider),
            ),
          ),
          data: (m) => ListView(
            shrinkWrap: true,
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
            children: [
              DsSectionLabel(l10n.tasksModelSheetTitle),
              _ModelTile(
                label: l10n.tasksModelFollow(botName),
                selected: current == null,
                onTap: () =>
                    Navigator.pop(context, (model: null, provider: null)),
              ),
              for (final provider in m.providers)
                if (provider.models.isNotEmpty) ...[
                  DsSectionLabel(provider.name),
                  for (final model in provider.models)
                    _ModelTile(
                      label: model,
                      mono: true,
                      selected: current == model,
                      onTap: () => Navigator.pop(context, (
                        model: model,
                        provider: provider.id,
                      )),
                    ),
                ],
              if (m.providers.every((x) => x.models.isEmpty))
                Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: Text(
                    l10n.tasksModelsNone,
                    style: TextStyle(color: p.textMuted),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ModelTile extends StatelessWidget {
  const _ModelTile({
    required this.label,
    required this.selected,
    required this.onTap,
    this.mono = false,
  });

  final String label;
  final bool selected;
  final bool mono;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = DsPalette.of(context);
    return Semantics(
      selected: selected,
      button: true,
      child: InkWell(
        onTap: onTap,
        child: SizedBox(
          height: 46,
          child: Row(
            children: [
              Expanded(
                child: Text(
                  label,
                  overflow: TextOverflow.ellipsis,
                  style: mono
                      ? DsTheme.mono(context, size: 14)
                      : TextStyle(fontSize: 15, color: p.text),
                ),
              ),
              if (selected) Icon(Icons.check_rounded, color: p.accent),
            ],
          ),
        ),
      ),
    );
  }
}
