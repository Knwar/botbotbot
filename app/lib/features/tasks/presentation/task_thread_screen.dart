import 'dart:async';

import 'package:companion_api/companion_api.dart' as api;
import 'package:design_system/design_system.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router.dart';
import '../../../data/db/app_database.dart' show Session;
import '../../../data/providers.dart';
import '../../../data/remote/companion_gateway.dart' show RejectedError;
import '../../../data/remote/management.dart';
import '../../../data/remote/providers.dart';
import '../../../l10n/gen/app_localizations.dart';
import '../../bots/application/bots_providers.dart';
import '../../chat/application/chat_providers.dart';
import '../../chat/presentation/chat_view.dart';
import '../../shared/error_state_view.dart';
import '../application/tasks_providers.dart';
import 'task_format.dart';
import 'task_run_tile.dart';

/// A task's thread: its runs, controls and follow-up chat (design:
/// TaskThread). While a run is going, the runs reload every 15 seconds.
class TaskThreadScreen extends ConsumerStatefulWidget {
  const TaskThreadScreen({
    super.key,
    required this.botId,
    required this.taskId,
  });

  final String botId;
  final String taskId;

  @override
  ConsumerState<TaskThreadScreen> createState() => _TaskThreadScreenState();
}

class _TaskThreadScreenState extends ConsumerState<TaskThreadScreen> {
  static const _pollEvery = Duration(seconds: 15);

  /// How long after "Run now" to keep polling for the run to show up (the
  /// scheduler starts it within a minute).
  static const _queuedFor = Duration(minutes: 2);

  late final TaskKey _key = (botId: widget.botId, taskId: widget.taskId);
  Timer? _poll;
  DateTime? _queuedUntil;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _poll = Timer.periodic(_pollEvery, (_) => _tick());
  }

  @override
  void dispose() {
    _poll?.cancel();
    super.dispose();
  }

  /// Reloads while something runs (or was just asked to).
  void _tick() {
    final task = ref.read(taskProvider(_key)).value;
    final runs = ref.read(taskRunsProvider(_key)).value ?? const [];
    final queued =
        _queuedUntil != null && DateTime.now().isBefore(_queuedUntil!);
    final running =
        task?.runningSince != null ||
        runs.any((r) => r.status == api.TaskRunStatus.running);
    if (!queued && !running) return;
    ref.invalidate(taskProvider(_key));
    ref.invalidate(taskRunsProvider(_key));
    ref.invalidate(activityProvider);
  }

  /// Runs a management call, says what went wrong, and reloads.
  Future<bool> _act(Future<void> Function() call, {String? done}) async {
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _busy = true);
    try {
      await manage(call);
      refreshTasks(ref, _key);
      if (done != null) messenger.showSnackBar(SnackBar(content: Text(done)));
      return true;
    } on Object catch (e) {
      final detail = e is RejectedError ? e.detail : null;
      messenger.showSnackBar(
        SnackBar(content: Text(detail ?? l10n.tasksActionFailed)),
      );
      return false;
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _runNow() async {
    final l10n = AppLocalizations.of(context);
    final client = ref.read(apiClientProvider);
    final ok = await _act(
      () => client.runTask(id: widget.botId, jid: widget.taskId),
      done: l10n.tasksRunQueued,
    );
    if (ok) _queuedUntil = DateTime.now().add(_queuedFor);
  }

  /// Stops the run in progress (Hermes cancels it; the schedule stays).
  Future<void> _stop() async {
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final client = ref.read(apiClientProvider);
    var stopped = false;
    final ok = await _act(() async {
      stopped = (await client.stopTask(
        id: widget.botId,
        jid: widget.taskId,
      )).stopped;
    });
    if (!ok) return;
    _queuedUntil = null;
    messenger.showSnackBar(
      SnackBar(
        content: Text(stopped ? l10n.tasksStopped : l10n.tasksNothingToStop),
      ),
    );
  }

  Future<void> _setEnabled(bool enabled) {
    final client = ref.read(apiClientProvider);
    return _act(
      () => client.updateTask(
        id: widget.botId,
        jid: widget.taskId,
        body: api.TaskUpdate(enabled: enabled),
      ),
    );
  }

  Future<void> _delete(api.Task task) async {
    final l10n = AppLocalizations.of(context);
    final ml = MaterialLocalizations.of(context);
    final sure = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.tasksDeleteTitle(task.name)),
        content: Text(l10n.tasksDeleteMessage),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(ml.cancelButtonLabel),
          ),
          TextButton(
            key: const ValueKey('task-delete-confirm'),
            style: TextButton.styleFrom(
              foregroundColor: DsPalette.of(context).danger,
            ),
            onPressed: () => Navigator.pop(context, true),
            child: Text(l10n.tasksDeleteConfirm),
          ),
        ],
      ),
    );
    if (sure != true || !mounted) return;
    final client = ref.read(apiClientProvider);
    final ok = await _act(
      () => client.deleteTask(id: widget.botId, jid: widget.taskId),
    );
    if (!ok || !mounted) return;
    context.canPop() ? context.pop() : context.go(Routes.activity);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final task = ref.watch(taskProvider(_key));
    return Scaffold(
      body: SafeArea(
        child: task.when(
          loading: () => Column(
            children: [
              const _Header(task: null),
              Expanded(child: DsStateView.loading(title: l10n.tasksLoading)),
            ],
          ),
          error: (e, _) => Column(
            children: [
              const _Header(task: null),
              Expanded(
                child: ErrorStateView(
                  error: e,
                  onRetry: () => ref.invalidate(taskProvider(_key)),
                ),
              ),
            ],
          ),
          data: (t) => Column(
            children: [
              _Header(task: t, onDelete: _busy ? null : () => _delete(t)),
              _Controls(
                task: t,
                busy: _busy,
                onRunNow: _runNow,
                onStop: _stop,
                onPause: () => _setEnabled(!t.enabled),
                onEdit: () =>
                    context.push(Routes.editTask(widget.botId, widget.taskId)),
              ),
              Expanded(
                child: _Body(task: t, onRetry: _runNow),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Header extends ConsumerWidget {
  const _Header({required this.task, this.onDelete});

  final api.Task? task;
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final p = DsPalette.of(context);
    final t = task;
    final botName = t == null
        ? null
        : ref.watch(botProvider(t.botId)).value?.displayName ?? t.botId;
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 8, 4, 8),
      child: Row(
        children: [
          BackButton(
            onPressed: () =>
                context.canPop() ? context.pop() : context.go(Routes.activity),
          ),
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: p.surfaceRaised,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(Icons.schedule_rounded, size: 20, color: p.text),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: t == null
                ? const SizedBox.shrink()
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Semantics(
                        header: true,
                        child: Text(
                          t.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: DsTheme.display(
                            context,
                            size: 17,
                            weight: FontWeight.w600,
                          ),
                        ),
                      ),
                      Text(
                        l10n.tasksJoin(
                          botName!,
                          taskScheduleLabel(context, t.schedule),
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 12, color: p.textMuted),
                      ),
                    ],
                  ),
          ),
          if (t != null)
            PopupMenuButton<void>(
              tooltip: l10n.tasksMore,
              icon: const Icon(Icons.more_vert_rounded),
              enabled: onDelete != null,
              itemBuilder: (context) => [
                PopupMenuItem(
                  key: const ValueKey('task-delete'),
                  onTap: onDelete,
                  child: Text(
                    l10n.tasksDelete,
                    style: TextStyle(color: p.danger),
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }
}

/// Run now · Pause/Resume · Edit, and when it runs next.
class _Controls extends StatelessWidget {
  const _Controls({
    required this.task,
    required this.busy,
    required this.onRunNow,
    required this.onStop,
    required this.onPause,
    required this.onEdit,
  });

  final api.Task task;
  final bool busy;
  final VoidCallback onRunNow;

  /// Stops the run in progress; offered in Run now's place while it runs.
  final VoidCallback onStop;
  final VoidCallback onPause;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final p = DsPalette.of(context);
    final next = task.nextRunAt;
    final state = task.runningSince != null
        ? l10n.tasksRunningNow
        : !task.enabled
        ? l10n.tasksPaused
        : next != null
        ? taskNextRun(context, next, withTime: true)
        : null;
    final count = l10n.tasksRunsSoFar(task.runCount);
    final small = OutlinedButton.styleFrom(minimumSize: const Size(0, 40));
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 2, 16, 12),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: p.border)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: task.runningSince != null
                    ? FilledButton.icon(
                        key: const ValueKey('task-stop'),
                        style: FilledButton.styleFrom(
                          minimumSize: const Size(0, 40),
                          backgroundColor: p.danger,
                          foregroundColor: p.background,
                        ),
                        onPressed: busy ? null : onStop,
                        icon: const Icon(Icons.stop_rounded, size: 18),
                        label: Text(l10n.tasksStop),
                      )
                    : FilledButton(
                        key: const ValueKey('task-run'),
                        style: FilledButton.styleFrom(
                          minimumSize: const Size(0, 40),
                          backgroundColor: p.text,
                          foregroundColor: p.background,
                        ),
                        onPressed: busy ? null : onRunNow,
                        child: Text(l10n.tasksRunNow),
                      ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: OutlinedButton(
                  key: const ValueKey('task-pause'),
                  style: small,
                  onPressed: busy ? null : onPause,
                  child: Text(
                    task.enabled ? l10n.tasksPause : l10n.tasksResume,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: OutlinedButton(
                  key: const ValueKey('task-edit'),
                  style: small,
                  onPressed: onEdit,
                  child: Text(l10n.tasksEdit),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            state == null ? count : l10n.tasksJoin(state, count),
            style: TextStyle(fontSize: 13, color: p.textMuted),
          ),
        ],
      ),
    );
  }
}

/// The runs, and below them the follow-up chat (once it exists) or the
/// composer that starts it.
class _Body extends ConsumerWidget {
  const _Body({required this.task, required this.onRetry});

  final api.Task task;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final key = (botId: task.botId, taskId: task.id);
    final runs = ref.watch(taskRunsProvider(key));
    final runsView = runs.when(
      loading: () => DsStateView.loading(title: l10n.tasksLoading),
      error: (e, _) => ErrorStateView(
        error: e,
        onRetry: () => ref.invalidate(taskRunsProvider(key)),
      ),
      data: (list) => list.isEmpty
          ? DsStateView(
              icon: Icons.schedule_rounded,
              title: l10n.tasksNoRunsTitle,
              message: l10n.tasksNoRunsMessage,
            )
          : _RunsList(runs: list, onRetry: onRetry),
    );
    final session = task.chatSessionId;
    if (session == null) {
      return Column(
        children: [
          Expanded(child: runsView),
          _FirstReply(task: task, runs: runs.value ?? const []),
        ],
      );
    }
    final p = DsPalette.of(context);
    return Column(
      children: [
        Expanded(flex: 5, child: runsView),
        Container(
          width: double.infinity,
          decoration: BoxDecoration(
            border: Border(top: BorderSide(color: p.border)),
          ),
          child: DsSectionLabel(
            l10n.tasksFollowUp,
            padding: const EdgeInsets.fromLTRB(20, 10, 20, 0),
          ),
        ),
        Expanded(
          flex: 6,
          child: _FollowUpChat(task: task, sessionId: session),
        ),
      ],
    );
  }
}

/// Runs grouped by day, oldest at the top, the newest just above the chat.
class _RunsList extends ConsumerWidget {
  const _RunsList({required this.runs, required this.onRetry});

  /// Newest first, as the server sends them.
  final List<api.TaskRun> runs;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = DsPalette.of(context);
    final anyRunning = runs.any((r) => r.status == api.TaskRunStatus.running);
    // The todo progress of a running run lives in the activity feed.
    final progress = anyRunning
        ? ref
              .watch(activityProvider)
              .value
              ?.running
              .where((r) => r.taskId == runs.first.taskId)
              .firstOrNull
        : null;
    final items = <Widget>[];
    for (var i = 0; i < runs.length; i++) {
      final run = runs[i];
      final running = run.status == api.TaskRunStatus.running;
      items.add(
        Padding(
          padding: const EdgeInsets.only(top: 10),
          child: TaskRunTile(
            key: ValueKey(run.sessionId),
            run: run,
            step: running ? progress?.step : null,
            steps: running ? progress?.steps : null,
            // Retry only the latest failure: older ones were retried or
            // superseded since.
            onRetry: i == 0 ? onRetry : null,
          ),
        ),
      );
      final older = i + 1 < runs.length ? runs[i + 1] : null;
      if (older == null ||
          !DateUtils.isSameDay(
            older.startedAt.toLocal(),
            run.startedAt.toLocal(),
          )) {
        items.add(
          Padding(
            padding: const EdgeInsets.only(top: 14),
            child: Center(
              child: Text(
                taskDay(context, run.startedAt),
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                  color: p.textFaint,
                ),
              ),
            ),
          ),
        );
      }
    }
    return ListView(
      reverse: true,
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
      children: items,
    );
  }
}

/// The task's follow-up conversation, in the chat everyone else uses.
class _FollowUpChat extends ConsumerWidget {
  const _FollowUpChat({required this.task, required this.sessionId});

  final api.Task task;
  final String sessionId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final serverId = ref.watch(serverUrlProvider).value;
    if (serverId == null) return const SizedBox.shrink();
    final botName =
        ref.watch(botProvider(task.botId)).value?.displayName ?? task.botId;
    return ChatView(
      key: ValueKey(sessionId),
      target: ChatTarget(
        serverId: serverId,
        botId: task.botId,
        botName: botName,
        sessionId: sessionId,
      ),
    );
  }
}

/// "Reply about this task": the first reply makes the follow-up session,
/// stores it on the task and sends the reply with a short preamble (the
/// task and its latest result), so the bot knows what it is about.
class _FirstReply extends ConsumerStatefulWidget {
  const _FirstReply({required this.task, required this.runs});

  final api.Task task;
  final List<api.TaskRun> runs;

  @override
  ConsumerState<_FirstReply> createState() => _FirstReplyState();
}

class _FirstReplyState extends ConsumerState<_FirstReply> {
  final _text = TextEditingController();
  bool _sending = false;

  /// How much of the latest result goes into the preamble.
  static const _resultChars = 600;

  @override
  void initState() {
    super.initState();
    _text.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  String _preamble(AppLocalizations l10n, String text) {
    final t = widget.task;
    final latest = widget.runs
        .map((r) => (r.summary ?? r.error)?.trim())
        .where((s) => s != null && s.isNotEmpty)
        .firstOrNull;
    if (latest == null) return l10n.tasksFollowUpPreamble(t.name, text);
    final result = latest.length <= _resultChars
        ? latest
        : '${latest.substring(0, _resultChars)}…';
    return l10n.tasksFollowUpPreambleResult(t.name, result, text);
  }

  Future<void> _send() async {
    final text = _text.text.trim();
    if (text.isEmpty || _sending) return;
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final t = widget.task;
    setState(() => _sending = true);
    try {
      final serverId = (await ref.read(serverUrlProvider.future))!;
      final engine = ref.read(syncEngineProvider);
      final session = await ref.read(gatewayProvider).createSession(t.botId);
      await manage(
        () => ref
            .read(apiClientProvider)
            .updateTask(
              id: t.botId,
              jid: t.id,
              body: api.TaskUpdate(chatSessionId: session.id),
            ),
      );
      await engine.servers.upsertSession(
        Session(
          id: session.id,
          botId: t.botId,
          title: t.name,
          isMain: false,
          pinned: false,
          archived: false,
        ),
      );
      // Sent before the chat opens, so the chat finds a thread with history
      // and does not greet.
      await engine.messages.send(
        serverId: serverId,
        botId: t.botId,
        sessionId: session.id,
        content: _preamble(l10n, text),
      );
      _text.clear();
      refreshTasks(ref, (botId: t.botId, taskId: t.id));
    } on Object catch (e) {
      final detail = e is RejectedError ? e.detail : null;
      messenger.showSnackBar(
        SnackBar(content: Text(detail ?? l10n.tasksFollowUpFailed)),
      );
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final p = DsPalette.of(context);
    final canSend = _text.text.trim().isNotEmpty && !_sending;
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
      decoration: BoxDecoration(
        color: p.chrome,
        border: Border(top: BorderSide(color: p.border)),
      ),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              key: const ValueKey('task-reply'),
              controller: _text,
              minLines: 1,
              maxLines: 5,
              textCapitalization: TextCapitalization.sentences,
              decoration: InputDecoration(
                hintText: l10n.tasksReplyHint,
                fillColor: p.background,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(22),
                  borderSide: BorderSide(color: p.border),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(22),
                  borderSide: BorderSide(color: p.border),
                ),
              ),
              onSubmitted: (_) => _send(),
            ),
          ),
          const SizedBox(width: 8),
          IconButton.filled(
            key: const ValueKey('task-reply-send'),
            tooltip: l10n.tasksSend,
            style: IconButton.styleFrom(
              backgroundColor: p.accent,
              foregroundColor: p.onAccent,
              fixedSize: const Size(44, 44),
            ),
            onPressed: canSend ? _send : null,
            icon: _sending
                ? SizedBox.square(
                    dimension: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: p.onAccent,
                    ),
                  )
                : const Icon(Icons.arrow_upward_rounded),
          ),
        ],
      ),
    );
  }
}
