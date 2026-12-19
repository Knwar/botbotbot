import '../../hermes_errors.dart';
import '../../rest/hermes_rest.dart';
import '../bots/bot_meta.dart';
import '../bots/hermes_json.dart';
import '../handlers/capabilities_handler.dart' show hermesStanding;
import '../hermes_backend.dart';
import 'config_file_handlers.dart';
import 'connection_handlers.dart';

/// The Machines screen (A8): the gateway, the scheduler, a health check and
/// logs, plus the config file editor and Your Hermes.
///
/// Hermes has no scheduler switch: "off" pauses every running task and
/// records which (in the main bot's `ui_meta.botbotbot.schedulerPaused`, so
/// every phone sees it), and "on" resumes those, leaving tasks the user
/// paused alone. The health check is `hermes doctor` (`/api/ops/doctor`),
/// read back when the machine is next shown.
const machineHandlers = <String, HermesHandler>{
  'GET /machine': getMachine,
  'POST /machine/gateway/restart': restartGateway,
  'PUT /machine/scheduler': setScheduler,
  'POST /machine/health-check': runHealthCheck,
  'GET /machine/logs': getLogs,
  'GET /health': getHealthStatus,
  'GET /healthz': getHealth,
  ...configFileHandlers,
  ...connectionHandlers,
};

/// The bot a scheduled task belongs to.
String botOfJob(Map<String, Object?> job) => job['is_default_profile'] == true
    ? defaultBotId
    : jStr(job['profile']) ?? jStr(job['profile_name']) ?? defaultBotId;

/// Every bot's scheduled tasks; none on a Hermes without them.
Future<List<Map<String, Object?>>> _jobs(HermesContext ctx) async {
  try {
    final r = await ctx.rest.get('/api/cron/jobs', query: {'profile': 'all'});
    return jMaps(r is Map ? r['jobs'] : r);
  } on HermesHttpError {
    return const [];
  }
}

const _pausedKey = 'schedulerPaused';

List<({String bot, String job})> _paused(Map<String, Object?> meta) => [
  for (final p in jMaps(meta[_pausedKey]))
    if (jStr(p['bot']) != null && jStr(p['job']) != null)
      (bot: jStr(p['bot'])!, job: jStr(p['job'])!),
];

Map<String, Object?> _scheduler(
  List<Map<String, Object?>> jobs,
  bool enabled,
) => {
  'enabled': enabled,
  'jobs': jobs.length,
  'activeJobs': jobs
      .where((j) => j['enabled'] != false && j['state'] != 'paused')
      .length,
  'heartbeatAgeSec': jobs.isEmpty
      ? null
      : jNum(jobs.first['scheduler_heartbeat_age_s']),
  'tickSeconds': 60,
};

// --- health check ---

typedef _Health = ({
  bool running,
  DateTime? startedAt,
  DateTime? checkedAt,
  bool? passed,
  List<String> issues,
});

const _healthKey = 'machine.health';
const _healthMaxWait = Duration(minutes: 3);

_Health _healthOf(HermesContext ctx) =>
    ctx.cache.peek<_Health>(_healthKey) ??
    (
      running: false,
      startedAt: null,
      checkedAt: null,
      passed: null,
      issues: const [],
    );

Map<String, Object?> _healthJson(_Health h) => {
  'running': h.running,
  'checkedAt': h.checkedAt?.toUtc().toIso8601String(),
  'passed': h.passed,
  'issues': h.issues,
};

/// `hermes doctor`'s numbered issues.
List<String> doctorIssues(List<String> lines) {
  final text = lines.join('\n');
  final head = RegExp(r'Found \d+ issue\(s\) to address:');
  final at = head.firstMatch(text);
  if (at == null) return const [];
  final tail = text.substring(at.end);
  final out = <String>[];
  for (final m in RegExp(
    r'(?:^|\s)\d+\.\s+([\s\S]+?)(?=\s+\d+\.\s|\s+Tip:|$)',
  ).allMatches(tail)) {
    final issue = m[1]!.replaceAll(RegExp(r'\s+'), ' ').trim();
    if (issue.isNotEmpty) {
      out.add(issue.length > 300 ? issue.substring(0, 300) : issue);
    }
    if (out.length == 20) break;
  }
  return out;
}

/// The health check as it stands: a running one is read from Hermes, and
/// kept once it ended.
Future<_Health> _readHealth(HermesContext ctx) async {
  final h = _healthOf(ctx);
  if (!h.running) return h;
  _Health done(bool passed, List<String> issues) {
    final next = (
      running: false,
      startedAt: h.startedAt,
      checkedAt: ctx.now(),
      passed: passed,
      issues: issues,
    );
    ctx.cache.put(_healthKey, next);
    return next;
  }

  try {
    final st = jMap(
      await ctx.rest.get('/api/actions/doctor/status', query: {'lines': 600}),
    );
    final late =
        h.startedAt != null &&
        ctx.now().difference(h.startedAt!) > _healthMaxWait;
    if (st['running'] == true && !late) return h;
    if (st['running'] == true) {
      return done(false, const ['the health check did not finish in time']);
    }
    final issues = doctorIssues(jStrings(st['lines']));
    return done(jNum(st['exit_code']) == 0 && issues.isEmpty, issues);
  } on HermesSignedOut {
    rethrow;
  } on HermesException catch (e) {
    return done(false, ['the health check could not be read (${e.message})']);
  }
}

/// `POST /machine/health-check`: starts `hermes doctor` (once at a time).
Future<HermesResponse> runHealthCheck(
  HermesContext ctx,
  HermesRequest req,
) async {
  final h = await _readHealth(ctx);
  if (h.running) return HermesResponse.json(_healthJson(h), status: 202);
  await ctx.rest.post('/api/ops/doctor', bot: defaultBotId);
  final next = (
    running: true,
    startedAt: ctx.now(),
    checkedAt: h.checkedAt,
    passed: h.passed,
    issues: h.issues,
  );
  ctx.cache.put(_healthKey, next);
  return HermesResponse.json(_healthJson(next), status: 202);
}

// --- the machine ---

/// `GET /machine`: the gateway and its platforms (`/api/status`), the
/// scheduler (`/api/cron/jobs` and the tasks "off" paused), the health
/// check and the number of bots. The machine's name is its address's host
/// (Hermes has no machine name).
Future<HermesResponse> getMachine(HermesContext ctx, HermesRequest req) async {
  final r = await Future.wait<Object?>([
    ctx.rest.get('/api/status'),
    _jobs(ctx),
    profileRows(ctx),
    _readHealth(ctx),
  ]);
  final s = jMap(r[0]);
  final rows = r[2]! as Map<String, Map<String, Object?>>;
  final paused = _paused(botMetaOf(rows[defaultBotId] ?? const {}));
  final host = Uri.tryParse(ctx.address)?.host ?? '';
  return HermesResponse.json({
    'name': host.isEmpty ? ctx.address : host,
    'hermesVersion': jStr(s['version']) ?? 'unknown',
    'overall': jStr(s['overall']) ?? 'unknown',
    'gateway': {
      'state':
          jStr(s['gateway_state']) ??
          (s['gateway_running'] == true ? 'running' : 'stopped'),
      'running': s['gateway_running'] == true,
      'activeSessions': jNum(s['active_sessions'])?.toInt() ?? 0,
      'platforms': [
        for (final e in jMap(s['gateway_platforms']).entries)
          {'name': e.key, 'state': jStr(jMap(e.value)['state']) ?? 'unknown'},
      ],
    },
    'scheduler': _scheduler(
      r[1]! as List<Map<String, Object?>>,
      paused.isEmpty,
    ),
    'health': _healthJson(r[3]! as _Health),
    'memoryPressure': jStr(jMap(s['memory'])['pressure']),
    'diskPressure': jStr(jMap(s['disk'])['pressure']),
    'bots': rows.length,
  });
}

/// `POST /machine/gateway/restart`: Hermes restarts it in the background.
Future<HermesResponse> restartGateway(
  HermesContext ctx,
  HermesRequest req,
) async {
  await ctx.rest.post('/api/gateway/restart', bot: defaultBotId);
  return const HermesResponse.json({'accepted': true}, status: 202);
}

/// `PUT /machine/scheduler`.
Future<HermesResponse> setScheduler(
  HermesContext ctx,
  HermesRequest req,
) async {
  final enabled = req.jsonBody['enabled'];
  if (enabled is! bool) {
    throw const HermesProblem(400, 'validation_failed', 'enabled is required');
  }
  final bots = (await profileRows(ctx)).keys.toSet();
  if (!enabled) {
    final done = <({String bot, String job})>[];
    for (final j in await _jobs(ctx)) {
      final id = jStr(j['id']);
      final state = jStr(j['state']);
      final bot = botOfJob(j);
      if (id == null ||
          j['enabled'] == false ||
          state == 'paused' ||
          state == 'completed' ||
          !bots.contains(bot)) {
        continue;
      }
      await ctx.rest.post(
        '/api/cron/jobs/${Uri.encodeComponent(id)}/pause',
        bot: bot,
      );
      done.add((bot: bot, job: id));
    }
    if (done.isNotEmpty) {
      await updateUiMeta(ctx, defaultBotId, (m) {
        m[_pausedKey] = [
          for (final p in {..._paused(m), ...done})
            {'bot': p.bot, 'job': p.job},
        ];
      });
    }
  } else {
    final meta = botMetaOf(await profileRow(ctx, defaultBotId));
    for (final p in _paused(meta)) {
      if (!bots.contains(p.bot)) continue;
      try {
        await ctx.rest.post(
          '/api/cron/jobs/${Uri.encodeComponent(p.job)}/resume',
          bot: p.bot,
        );
      } on HermesHttpError catch (e) {
        // A task deleted meanwhile has nothing to resume.
        if (e.status != 404) rethrow;
      }
    }
    await updateUiMeta(ctx, defaultBotId, (m) => m.remove(_pausedKey));
  }
  final meta = botMetaOf(await profileRow(ctx, defaultBotId));
  return HermesResponse.json(
    _scheduler(await _jobs(ctx), jList(meta[_pausedKey]).isEmpty),
  );
}

// --- logs ---

const _logFiles = {'agent', 'errors', 'gateway'};
final _secretish = RegExp(
  r'((?:sk|pk|rk)-[A-Za-z0-9_-]{6}|xox[abp]-|ghp_|github_pat_|AIza|Bearer\s+)'
  r'[A-Za-z0-9._-]+',
);
final _keyAssign = RegExp(
  r'''\b([A-Z0-9_]*(?:KEY|TOKEN|SECRET|PASSWORD)[A-Z0-9_]*)=([^\s'"]+)''',
);

/// [line] with anything that looks like a key shortened.
String redactLine(String line) => line
    .replaceAllMapped(_secretish, (m) => '${m[1]}…')
    .replaceAllMapped(_keyAssign, (m) => '${m[1]}=…');

/// `GET /machine/logs?file=&lines=&bot=&search=`.
Future<HermesResponse> getLogs(HermesContext ctx, HermesRequest req) async {
  final file = req.queryParam('file') ?? 'agent';
  if (!_logFiles.contains(file)) {
    throw const HermesProblem(
      400,
      'validation_failed',
      'file must be agent, errors or gateway',
    );
  }
  final bot = req.queryParam('bot') ?? defaultBotId;
  await requireBot(ctx, bot);
  final lines = (int.tryParse(req.queryParam('lines') ?? '') ?? 200).clamp(
    1,
    500,
  );
  final search = req.queryParam('search') ?? '';
  final r = jMap(
    await ctx.rest.get(
      '/api/logs',
      bot: bot,
      query: {
        'file': file,
        'lines': lines,
        if (search.isNotEmpty) 'search': search,
      },
    ),
  );
  return HermesResponse.json({
    'file': file,
    'lines': [
      for (final l in jList(r['lines']))
        if (l is String) redactLine(l.replaceFirst(RegExp(r'\n$'), '')),
    ],
  });
}

// --- service health ---

/// `GET /healthz`: the app answers, so it is up.
Future<HermesResponse> getHealth(HermesContext ctx, HermesRequest req) async =>
    const HermesResponse.json({'status': 'ok'});

/// `GET /health`: `degraded` while Hermes does not answer or its version is
/// not one the app was tested with (or newer).
Future<HermesResponse> getHealthStatus(
  HermesContext ctx,
  HermesRequest req,
) async {
  var reachable = true;
  String? version;
  try {
    version = jStr(jMap(await ctx.rest.get('/api/health'))['version']);
    version ??= jStr(jMap(await ctx.rest.get('/api/status'))['version']);
  } on HermesSignedOut {
    rethrow;
  } on HermesException {
    reachable = false;
  }
  final standing = hermesStanding(version);
  final checked = standing == 'tested' || standing == 'newer';
  return HermesResponse.json({
    'status': reachable && checked ? 'ok' : 'degraded',
    'companionVersion': 'hermes-direct',
    'hermesReachable': reachable,
    'hermesVersionChecked': checked,
  });
}
