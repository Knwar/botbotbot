import 'dart:convert';
import 'dart:math';

import '../../hermes_errors.dart';
import '../../rest/hermes_rest.dart';
import '../hermes_backend.dart';
import 'hermes_json.dart';

/// Scheduled tasks are Hermes cron jobs, read and changed through the
/// dashboard's `/api/cron/*` (it sets the model, and its trigger runs with
/// delivery). What the companion kept in its own database now lives on
/// Hermes:
///
/// - "notify" is the job's own delivery: `push` (Hermes's mobile connector
///   sends the result, and Hermes's scheduler sends a failure notice) or
///   `local` (nobody is told). "Only on changes" adds [silentSuffix] to the
///   prompt, so a run with nothing new answers `[SILENT]` and Hermes holds it
///   back.
/// - "report to chat" delivers to the bot's Bot Chat too (`bot-chat`).
/// - The follow-up chat of a task's thread is kept in the bot's `ui_meta`
///   (`botbotbot.taskChats`).
const taskHandlers = <String, HermesHandler>{
  'GET /tasks': listTasks,
  'POST /bots/{id}/tasks': createTask,
  'GET /bots/{id}/tasks/{jid}': getTask,
  'PATCH /bots/{id}/tasks/{jid}': updateTask,
  'DELETE /bots/{id}/tasks/{jid}': deleteTask,
  'POST /bots/{id}/tasks/{jid}/run': runTask,
  'POST /bots/{id}/tasks/{jid}/stop': stopTask,
  'GET /bots/{id}/tasks/{jid}/runs': listTaskRuns,
  'GET /activity': getActivity,
};

/// Runs start fresh, so "only on changes" asks the bot to say when nothing
/// changed (the companion's wording, so its tasks read the same).
const silentSuffix =
    '\n\n(If nothing has changed since the previous run, reply with exactly '
    '[SILENT] and nothing else.)';

final _jobId = RegExp(r'^[a-f0-9]{12}$');

/// How long the bot list is reused to check a bot id.
const _botsMaxAge = Duration(seconds: 30);

/// The bot ids on the machine (Hermes profiles; the root one is `default`).
Future<Set<String>> knownBots(HermesContext ctx) =>
    ctx.cache.get('tasks.bots', _botsMaxAge, () async {
      final r = await ctx.socket.callMap('profiles.list', {
        'include_sessions': false,
      });
      return {
        for (final p in objs(r['profiles']))
          if (p['is_default'] == true) defaultBotId else ?str(p['name']),
      };
    });

Future<void> _requireBot(HermesContext ctx, String bot) async {
  if (!(await knownBots(ctx)).contains(bot)) {
    throw const HermesProblem(404, 'bot_not_found', 'no bot with this ID');
  }
}

void _checkJobId(String jid) {
  if (!_jobId.hasMatch(jid)) {
    throw const HermesProblem(404, 'task_not_found', 'no task with this ID');
  }
}

/// The job's owner: the dashboard names the root profile `default`.
String botOfJob(Map<String, Object?> job) => job['is_default_profile'] == true
    ? defaultBotId
    : str(job['profile']) ?? str(job['profile_name']) ?? defaultBotId;

/// Every job on the machine in one call (`profile=all`).
Future<List<Map<String, Object?>>> allJobs(HermesContext ctx) async {
  final r = await ctx.rest.get('/api/cron/jobs', query: {'profile': 'all'});
  return objs(r is Map ? r['jobs'] : r);
}

Future<Map<String, Object?>> _job(
  HermesContext ctx,
  String bot,
  String jid,
) async {
  await _requireBot(ctx, bot);
  _checkJobId(jid);
  final Object? r;
  try {
    r = await ctx.rest.get('/api/cron/jobs/$jid', bot: bot);
  } on HermesHttpError catch (e) {
    if (e.status == 404) {
      throw const HermesProblem(404, 'task_not_found', 'no task with this ID');
    }
    rethrow;
  }
  final job = obj(r is Map && r['job'] is Map ? r['job'] : r);
  if (str(job['id']) != jid || botOfJob(job) != bot) {
    throw const HermesProblem(404, 'task_not_found', 'no task with this ID');
  }
  return job;
}

List<String> _targets(Object? deliver) => [
  for (final t in '${deliver ?? ''}'.split(','))
    if (t.trim().isNotEmpty) t.trim().toLowerCase(),
];

/// The job's `deliver` for the app's choices. Other targets the job already
/// had (a Telegram chat set up elsewhere) are kept.
String deliverFor({
  required String reportTo,
  required String notify,
  Object? current,
}) {
  final keep = [
    for (final t in _targets(current))
      if (t != 'push' && t != 'local' && t != 'bot-chat') t,
  ];
  final out = [
    if (reportTo == 'chat') 'bot-chat',
    ...keep,
    if (notify != 'never') 'push',
  ];
  return out.isEmpty ? 'local' : out.join(',');
}

String _reportTo(Map<String, Object?> job) =>
    _targets(job['deliver']).contains('bot-chat') ? 'chat' : 'thread';

String _notify(Map<String, Object?> job) {
  if (!_targets(job['deliver']).contains('push')) return 'never';
  return (str(job['prompt']) ?? '').endsWith(silentSuffix)
      ? 'changes'
      : 'always';
}

String promptFor(String words, String notify) =>
    notify == 'changes' ? '$words$silentSuffix' : words;

String _words(Object? prompt) {
  final p = str(prompt) ?? '';
  return p.endsWith(silentSuffix)
      ? p.substring(0, p.length - silentSuffix.length)
      : p;
}

final _okStatus = RegExp(r'^(ok|success|succeeded|completed|done)$');
final _failStatus = RegExp('fail|error|blocked|timeout|cancel');

/// The contract's `Task`.
Map<String, Object?> taskJson(
  Map<String, Object?> job, {
  String? chatSessionId,
  int? runCount,
}) {
  final schedule = obj(job['schedule']);
  final kind = str(schedule['kind']);
  final live = obj(job['live_execution']);
  final latest = obj(job['latest_execution']);
  final lastStatus = str(latest['status']) ?? str(job['last_status']);
  final model = str(job['model']);
  final running = str(live['id']) != null || str(live['started_at']) != null;
  final failed = lastStatus != null && _failStatus.hasMatch(lastStatus);
  final repeat = integer(obj(job['repeat'])['completed']) ?? 0;
  return {
    'id': str(job['id']) ?? '',
    'botId': botOfJob(job),
    'name': str(job['name']) ?? 'Task',
    'prompt': _words(job['prompt']),
    'schedule': {
      'kind': kind == 'once' || kind == 'interval' || kind == 'cron'
          ? kind
          : 'cron',
      'display': str(job['schedule_display']) ?? str(schedule['display']) ?? '',
      'expr': str(schedule['expr']),
      'minutes': number(schedule['minutes']),
      'runAt': isoOf(schedule['run_at']),
    },
    'timezone': str(job['timezone']),
    'enabled': job['enabled'] != false && str(job['state']) != 'paused',
    'state': str(job['state']) ?? 'scheduled',
    'nextRunAt': isoOf(job['next_run_at']),
    'lastRunAt': isoOf(job['last_run_at']),
    'lastStatus': lastStatus == null || lastStatus == 'running'
        ? null
        : _okStatus.hasMatch(lastStatus)
        ? 'ok'
        : 'failed',
    'lastError': failed
        ? _cut(str(latest['error']) ?? str(job['last_error']), 500)
        : null,
    'model': model,
    'modelProvider': model == null ? null : str(job['provider']),
    'reportTo': _reportTo(job),
    'notify': _notify(job),
    'chatSessionId': chatSessionId,
    'runCount':
        runCount ??
        (repeat > 0 ? repeat : (job['last_run_at'] == null ? 0 : 1)),
    'runningSince': running
        ? isoOf(live['started_at']) ??
              isoOf(live['claimed_at']) ??
              DateTime.now().toUtc().toIso8601String()
        : null,
  };
}

String? _cut(String? s, int n) =>
    s == null ? null : (s.length <= n ? s : s.substring(0, n));

// --- the follow-up chats, in ui_meta --------------------------------------

const _uiMetaKey = 'botbotbot';

Future<Map<String, Object?>> _botMeta(HermesContext ctx, String bot) async {
  final r = await ctx.socket.callMap('profiles.list', {
    'include_sessions': false,
  });
  for (final p in objs(r['profiles'])) {
    final id = p['is_default'] == true ? defaultBotId : str(p['name']);
    if (id == bot) return {...obj(obj(p['ui_meta'])[_uiMetaKey])};
  }
  return {};
}

Future<Map<String, String>> _taskChats(HermesContext ctx, String bot) async {
  final chats = obj((await _botMeta(ctx, bot))['taskChats']);
  return {
    for (final e in chats.entries)
      if (e.value is String) e.key: e.value! as String,
  };
}

/// Sets (or, with null, clears) [jid]'s follow-up chat, keeping the rest of
/// the bot's `ui_meta.botbotbot`.
Future<void> _setTaskChat(
  HermesContext ctx,
  String bot,
  String jid,
  String? sessionId,
) async {
  final meta = await _botMeta(ctx, bot);
  final chats = {...obj(meta['taskChats'])};
  if (sessionId == null || sessionId.isEmpty) {
    if (chats.remove(jid) == null) return;
  } else {
    chats[jid] = sessionId;
  }
  await ctx.socket.callMap('profiles.configure', {
    'name': bot,
    'ui_meta': {
      _uiMetaKey: {...meta, 'taskChats': chats},
    },
  });
}

// --- handlers -------------------------------------------------------------

/// `GET /tasks`: every bot's tasks (one dashboard call), or one bot's.
Future<HermesResponse> listTasks(HermesContext ctx, HermesRequest req) async {
  final only = req.queryParam('bot');
  final known = await knownBots(ctx);
  if (only != null && !known.contains(only)) {
    throw const HermesProblem(404, 'bot_not_found', 'no bot with this ID');
  }
  final jobs = [
    for (final j in await allJobs(ctx))
      if (known.contains(botOfJob(j)) && (only == null || botOfJob(j) == only))
        j,
  ];
  final bots = {for (final j in jobs) botOfJob(j)};
  final chats = {for (final b in bots) b: await _taskChats(ctx, b)};
  return HermesResponse.json([
    for (final j in jobs)
      taskJson(j, chatSessionId: chats[botOfJob(j)]?[str(j['id'])]),
  ]);
}

void _checkInput(Map<String, Object?> b, {required bool create}) {
  String? text(String k) => b[k] is String ? b[k]! as String : null;
  final name = text('name');
  final prompt = text('prompt');
  final schedule = text('schedule');
  if (create && (name == null || prompt == null || schedule == null)) {
    throw const HermesProblem(
      400,
      'validation_failed',
      'name, prompt and schedule are required',
    );
  }
  if (name != null && (name.trim().isEmpty || name.length > 120)) {
    throw const HermesProblem(
      400,
      'validation_failed',
      'name must be 1 to 120 characters',
    );
  }
  if (prompt != null && (prompt.trim().isEmpty || prompt.length > 4800)) {
    throw const HermesProblem(
      400,
      'validation_failed',
      'prompt must be 1 to 4800 characters',
    );
  }
  if (schedule != null && schedule.trim().isEmpty) {
    throw const HermesProblem(
      400,
      'validation_failed',
      'schedule must not be empty',
    );
  }
}

/// `POST /bots/{id}/tasks`. A task that notifies delivers to `push`.
Future<HermesResponse> createTask(HermesContext ctx, HermesRequest req) async {
  final bot = req.param('id');
  await _requireBot(ctx, bot);
  final b = req.jsonBody;
  _checkInput(b, create: true);
  final notify = str(b['notify']) ?? 'changes';
  final reportTo = str(b['reportTo']) ?? 'thread';
  final model = str(b['model']);
  final body = <String, Object?>{
    'name': (b['name']! as String).trim(),
    'prompt': promptFor((b['prompt']! as String).trim(), notify),
    'schedule': (b['schedule']! as String).trim(),
    'deliver': deliverFor(reportTo: reportTo, notify: notify),
    'timezone': ?str(b['timezone']),
    'model': ?model,
    if (model != null) 'provider': ?str(b['modelProvider']),
  };
  final created = obj(
    await ctx.rest.post('/api/cron/jobs', bot: bot, body: body),
  );
  final jid = str(obj(created['job'] ?? created)['id']);
  if (jid == null) {
    throw const HermesProblem(
      502,
      'hermes_error',
      'Hermes did not return the new task',
    );
  }
  if (b['runNow'] == true) await _trigger(ctx, bot, jid);
  return HermesResponse.json(taskJson(await _job(ctx, bot, jid)), status: 201);
}

/// `GET /bots/{id}/tasks/{jid}`, with how many times it ran.
Future<HermesResponse> getTask(HermesContext ctx, HermesRequest req) async {
  final bot = req.param('id');
  final jid = req.param('jid');
  final job = await _job(ctx, bot, jid);
  final runs = await _runs(ctx, bot, jid, 100);
  final chats = await _taskChats(ctx, bot);
  return HermesResponse.json(
    taskJson(
      job,
      chatSessionId: chats[jid],
      runCount: runs.where((r) => r['endedAt'] != null).length,
    ),
  );
}

/// `PATCH /bots/{id}/tasks/{jid}`.
Future<HermesResponse> updateTask(HermesContext ctx, HermesRequest req) async {
  final bot = req.param('id');
  final jid = req.param('jid');
  final job = await _job(ctx, bot, jid);
  final b = req.jsonBody;
  _checkInput(b, create: false);
  final notify = str(b['notify']) ?? _notify(job);
  final reportTo = str(b['reportTo']) ?? _reportTo(job);
  final updates = <String, Object?>{
    if (b['name'] is String) 'name': (b['name']! as String).trim(),
    if (b['schedule'] is String) 'schedule': (b['schedule']! as String).trim(),
    if (b.containsKey('timezone')) 'timezone': str(b['timezone']),
  };
  if (b.containsKey('prompt') || b.containsKey('notify')) {
    final words = b['prompt'] is String
        ? (b['prompt']! as String).trim()
        : _words(job['prompt']);
    updates['prompt'] = promptFor(words, notify);
  }
  if (b.containsKey('notify') || b.containsKey('reportTo')) {
    final deliver = deliverFor(
      reportTo: reportTo,
      notify: notify,
      current: job['deliver'],
    );
    if (deliver != str(job['deliver'])) updates['deliver'] = deliver;
  }
  if (b.containsKey('model')) {
    final model = str(b['model']);
    updates['model'] = model;
    updates['provider'] = model == null ? null : str(b['modelProvider']);
  }
  if (updates.isNotEmpty) {
    await ctx.rest.put(
      '/api/cron/jobs/$jid',
      bot: bot,
      body: {'updates': updates},
    );
  }
  if (b['enabled'] is bool) {
    final on = b['enabled']! as bool;
    final paused = job['enabled'] == false || str(job['state']) == 'paused';
    if (on == paused) {
      await ctx.rest.post(
        '/api/cron/jobs/$jid/${on ? 'resume' : 'pause'}',
        bot: bot,
      );
    }
  }
  if (b.containsKey('chatSessionId')) {
    await _setTaskChat(ctx, bot, jid, str(b['chatSessionId']));
  }
  final chats = await _taskChats(ctx, bot);
  return HermesResponse.json(
    taskJson(await _job(ctx, bot, jid), chatSessionId: chats[jid]),
  );
}

/// `DELETE /bots/{id}/tasks/{jid}`.
Future<HermesResponse> deleteTask(HermesContext ctx, HermesRequest req) async {
  final bot = req.param('id');
  final jid = req.param('jid');
  await _job(ctx, bot, jid);
  await ctx.rest.delete('/api/cron/jobs/$jid', bot: bot);
  final chats = await _taskChats(ctx, bot);
  if (chats.containsKey(jid)) await _setTaskChat(ctx, bot, jid, null);
  return const HermesResponse.noContent();
}

/// How long "run now" waits for Hermes before answering: the dashboard's
/// trigger answers once the run ends, and a run goes on after the phone
/// stops waiting.
const runNowWait = Duration(seconds: 8);

/// The dashboard's trigger runs the job now, with delivery (on Web Access it
/// runs on the gateway).
Future<void> _trigger(HermesContext ctx, String bot, String jid) async {
  try {
    await ctx.rest.post(
      '/api/cron/jobs/$jid/trigger',
      bot: bot,
      timeout: runNowWait,
    );
  } on HermesTimeout {
    // Still running on Hermes.
  } on HermesHttpError catch (e) {
    // 409: already running (or claimed by the scheduler): it runs.
    if (e.status != 409) rethrow;
  }
}

/// `POST /bots/{id}/tasks/{jid}/run`: 202 with the task as it is now.
Future<HermesResponse> runTask(HermesContext ctx, HermesRequest req) async {
  final bot = req.param('id');
  final jid = req.param('jid');
  await _job(ctx, bot, jid);
  await _trigger(ctx, bot, jid);
  return HermesResponse.json(taskJson(await _job(ctx, bot, jid)), status: 202);
}

/// `POST /bots/{id}/tasks/{jid}/stop`: false when nothing was running.
Future<HermesResponse> stopTask(HermesContext ctx, HermesRequest req) async {
  final bot = req.param('id');
  final jid = req.param('jid');
  await _requireBot(ctx, bot);
  _checkJobId(jid);
  final r = obj(await ctx.rest.post('/api/cron/jobs/$jid/cancel', bot: bot));
  return HermesResponse.json({'stopped': r['cancelled'] == true});
}

/// `GET /bots/{id}/tasks/{jid}/runs`, newest first.
Future<HermesResponse> listTaskRuns(
  HermesContext ctx,
  HermesRequest req,
) async {
  final bot = req.param('id');
  final jid = req.param('jid');
  await _job(ctx, bot, jid);
  final limit = (int.tryParse(req.queryParam('limit') ?? '') ?? 30).clamp(
    1,
    100,
  );
  return HermesResponse.json(await _runs(ctx, bot, jid, limit));
}

/// A finished run's answer is kept this long (it does not change).
const _summaryMaxAge = Duration(hours: 6);

/// The run's answer: the last assistant message of its session.
Future<String?> runSummary(HermesContext ctx, String bot, String sid) =>
    ctx.cache.get('tasks.summary.$bot.$sid', _summaryMaxAge, () async {
      try {
        final r = obj(
          await ctx.rest.get(
            '/api/sessions/${Uri.encodeComponent(sid)}/messages',
            bot: bot,
            query: {'order': 'latest', 'limit': 20},
          ),
        );
        final messages = objs(r['messages'] ?? r['data']);
        // `latest` pages newest last within the page; take the last answer.
        String? last;
        for (final m in messages) {
          final text = str(m['content'])?.trim();
          if (str(m['role']) == 'assistant' &&
              text != null &&
              text.isNotEmpty) {
            last = text;
          }
        }
        return _cut(last, 16000);
      } on HermesSignedOut {
        rethrow;
      } on HermesException {
        return null;
      }
    });

/// A job's latest runs as the contract's `TaskRun`s, newest first.
Future<List<Map<String, Object?>>> _runs(
  HermesContext ctx,
  String bot,
  String jid,
  int limit, {
  Map<String, Object?>? job,
}) async {
  final r = obj(
    await ctx.rest.get(
      '/api/cron/jobs/$jid/runs',
      bot: bot,
      query: {'limit': limit},
    ),
  );
  final latestError = job == null
      ? null
      : str(obj(job['latest_execution'])['error']) ?? str(job['last_error']);
  final rows = objs(r['runs']);
  final out = await Future.wait([
    for (final (i, run) in rows.indexed)
      _run(ctx, bot, jid, run, i == 0 ? latestError : null),
  ]);
  return [for (final run in out) ?run]
    ..sort((a, b) => '${b['startedAt']}'.compareTo('${a['startedAt']}'));
}

Future<Map<String, Object?>?> _run(
  HermesContext ctx,
  String bot,
  String jid,
  Map<String, Object?> run,
  String? latestError,
) async {
  final sid = str(run['id']);
  final started = timeOf(run['started_at']);
  if (sid == null || started == null) return null;
  final ended = timeOf(run['ended_at']);
  final outcome = str(obj(run['execution_outcome'])['status']);
  final endReason = str(run['end_reason']) ?? '';
  var status = ended == null && run['is_active'] != false
      ? 'running'
      : outcome != null && _failStatus.hasMatch(outcome)
      ? 'failed'
      : endReason == 'cron_suppressed'
      ? 'silent'
      : 'done';
  String? summary;
  if (status == 'done') {
    summary = await runSummary(ctx, bot, sid);
    if (summary != null && RegExp(r'^\s*\[SILENT\]\s*$').hasMatch(summary)) {
      status = 'silent';
      summary = null;
    }
  }
  return {
    'sessionId': sid,
    'taskId': jid,
    'botId': bot,
    'status': status,
    'startedAt': started.toIso8601String(),
    'endedAt': ended?.toIso8601String(),
    'durationSec': ended == null
        ? null
        : max(0, (ended.difference(started).inMilliseconds / 1000).round()),
    'summary': summary,
    'error': status == 'failed'
        ? _cut(latestError, 500) ?? 'The run failed.'
        : null,
  };
}

/// Todo progress ("step 4 of 9") of a running session, from its latest
/// `todo` tool result.
Future<({int step, int steps})?> _progress(
  HermesContext ctx,
  String bot,
  String sid,
) async {
  try {
    final r = obj(
      await ctx.rest.get(
        '/api/sessions/${Uri.encodeComponent(sid)}/messages',
        bot: bot,
        query: {'order': 'latest', 'limit': 60, 'tool_preview_chars': 4000},
      ),
    );
    final todo = objs(r['messages'] ?? r['data']).lastWhere(
      (m) =>
          str(m['tool_name']) == 'todo_list' || str(m['tool_name']) == 'todo',
      orElse: () => const {},
    );
    final content = str(todo['content']);
    if (content == null) return null;
    final summary = obj(obj(_json(content))['summary']);
    final total = integer(summary['total']);
    final done = integer(summary['completed']) ?? 0;
    if (total == null || total == 0) return null;
    final working = (integer(summary['in_progress']) ?? 0) > 0 ? 1 : 0;
    return (step: (done + working).clamp(0, total), steps: total);
  } on HermesSignedOut {
    rethrow;
  } on Object {
    return null;
  }
}

Object? _json(String s) {
  try {
    return jsonDecode(s);
  } on FormatException {
    return null;
  }
}

/// `GET /activity`: what runs now, what runs next and what ran, across the
/// bots, plus runs that webhooks started. Hermes keeps no machine-wide run
/// history, so "recent" reads the latest runs of the tasks that ran last.
Future<HermesResponse> getActivity(HermesContext ctx, HermesRequest req) async {
  final known = await knownBots(ctx);
  final jobs = [
    for (final j in await allJobs(ctx))
      if (known.contains(botOfJob(j))) j,
  ];
  String name(Map<String, Object?> j) => str(j['name']) ?? 'Task';
  bool live(Map<String, Object?> j) {
    final l = obj(j['live_execution']);
    return str(l['id']) != null || str(l['started_at']) != null;
  }

  final running = Future.wait([
    for (final j in jobs.where(live))
      () async {
        final bot = botOfJob(j);
        final jid = str(j['id']) ?? '';
        final l = obj(j['live_execution']);
        String? sid;
        try {
          final r = obj(
            await ctx.rest.get(
              '/api/cron/jobs/$jid/runs',
              bot: bot,
              query: {'limit': 3},
            ),
          );
          sid = str(
            objs(r['runs'])
                .where((r) => r['ended_at'] == null)
                .firstOrNull?['id'],
          );
        } on HermesSignedOut {
          rethrow;
        } on HermesException {
          sid = null;
        }
        final p = sid == null ? null : await _progress(ctx, bot, sid);
        return <String, Object?>{
          'botId': bot,
          'taskId': jid,
          'name': name(j),
          'startedAt': isoOf(l['started_at']) ?? isoOf(l['claimed_at']),
          'sessionId': sid,
          'step': p?.step,
          'steps': p?.steps,
        };
      }(),
  ]);

  final upNext =
      [
        for (final j in jobs)
          if (j['enabled'] != false &&
              str(j['state']) != 'paused' &&
              timeOf(j['next_run_at']) != null)
            j,
      ]..sort(
        (a, b) =>
            timeOf(a['next_run_at'])!.compareTo(timeOf(b['next_run_at'])!),
      );

  final ran =
      [
        for (final j in jobs)
          if (timeOf(j['last_run_at']) != null) j,
      ]..sort(
        (a, b) =>
            timeOf(b['last_run_at'])!.compareTo(timeOf(a['last_run_at'])!),
      );
  final recent = Future.wait([
    for (final j in ran.take(20))
      _runs(ctx, botOfJob(j), str(j['id']) ?? '', 5, job: j)
          .then(
            (runs) => [
              for (final r in runs)
                if (r['status'] != 'running') {...r, 'name': name(j)},
            ],
          )
          .catchError(
            (Object _) => const <Map<String, Object?>>[],
            test: (e) => e is HermesException && e is! HermesSignedOut,
          ),
  ]);

  final webhooks = _webhookRuns(ctx, known, 10);

  final recentRows = (await recent).expand((r) => r).toList()
    ..sort((a, b) {
      String at(Map<String, Object?> r) => '${r['endedAt'] ?? r['startedAt']}';
      return at(b).compareTo(at(a));
    });
  return HermesResponse.json({
    'running': await running,
    'upNext': [
      for (final j in upNext.take(10))
        {
          'botId': botOfJob(j),
          'taskId': str(j['id']) ?? '',
          'name': name(j),
          'at': isoOf(j['next_run_at']),
        },
    ],
    'recent': recentRows.take(20).toList(),
    'webhookRuns': await webhooks,
  });
}

/// Runs webhooks started: each is a Hermes session with source `webhook`.
Future<List<Map<String, Object?>>> _webhookRuns(
  HermesContext ctx,
  Set<String> bots,
  int limit,
) async {
  final lists = await Future.wait([
    for (final bot in bots)
      ctx.rest
          .get(
            '/api/sessions',
            bot: bot,
            query: {'source': 'webhook', 'limit': limit, 'order': 'recent'},
          )
          .then((r) => [for (final s in objs(obj(r)['sessions'])) (bot, s)])
          .catchError(
            (Object _) => const <(String, Map<String, Object?>)>[],
            test: (e) => e is HermesException && e is! HermesSignedOut,
          ),
  ]);
  final runs = [
    for (final (bot, s) in lists.expand((l) => l))
      if (str(s['id']) != null &&
          (timeOf(s['started_at']) ?? timeOf(s['last_active'])) != null)
        {
          'botId': bot,
          'route': (str(s['user_id']) ?? '').startsWith('webhook:')
              ? str(s['user_id'])!.substring('webhook:'.length)
              : str(s['title']) ?? '',
          'sessionId': str(s['id']),
          'title': str(s['title']),
          'startedAt': isoOf(s['started_at']) ?? isoOf(s['last_active']),
          'endedAt': isoOf(s['ended_at']),
          'preview': _cut(str(s['preview']), 300),
        },
  ]..sort((a, b) => '${b['startedAt']}'.compareTo('${a['startedAt']}'));
  return runs.take(limit).toList();
}
