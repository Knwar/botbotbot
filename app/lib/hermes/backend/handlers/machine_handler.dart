import '../../hermes_errors.dart';
import '../hermes_backend.dart';

/// `GET /machine`: the gateway and its platforms (`/api/status`), the
/// scheduler's jobs (`/api/cron/jobs`) and the number of bots
/// (`/api/profiles`). The machine's name is its address's host (Hermes has
/// no machine name). The health check is not run from the app yet, so it
/// reads "not run"; switching the scheduler off is not moved yet, so it
/// reads on.
Future<HermesResponse> getMachine(HermesContext ctx, HermesRequest req) async {
  final results = await Future.wait([
    ctx.rest.get('/api/status'),
    ctx.rest
        .get('/api/cron/jobs')
        .catchError(
          (Object _) => const <Object?>[],
          test: (e) => e is HermesHttpError,
        ),
    ctx.rest.get('/api/profiles'),
  ]);
  final s = results[0] is Map ? results[0]! as Map : const <String, Object?>{};
  final jobsRaw = results[1];
  final jobs = [
    for (final j
        in jobsRaw is List
            ? jobsRaw
            : jobsRaw is Map && jobsRaw['jobs'] is List
            ? jobsRaw['jobs']! as List
            : const <Object?>[])
      if (j is Map) j,
  ];
  final profilesRaw = results[2];
  final profiles = profilesRaw is Map && profilesRaw['profiles'] is List
      ? profilesRaw['profiles']! as List
      : profilesRaw is List
      ? profilesRaw
      : const <Object?>[];
  String? str(Object? v) => v is String ? v : null;
  num? number(Object? v) => v is num ? v : null;
  Map<Object?, Object?> map(Object? v) => v is Map ? v : const {};
  final platforms = map(s['gateway_platforms']);
  final host = Uri.tryParse(ctx.address)?.host ?? '';
  return HermesResponse.json({
    'name': host.isEmpty ? ctx.address : host,
    'hermesVersion': str(s['version']) ?? 'unknown',
    'overall': str(s['overall']) ?? 'unknown',
    'gateway': {
      'state':
          str(s['gateway_state']) ??
          (s['gateway_running'] == true ? 'running' : 'stopped'),
      'running': s['gateway_running'] == true,
      'activeSessions': number(s['active_sessions'])?.toInt() ?? 0,
      'platforms': [
        for (final e in platforms.entries)
          {
            'name': '${e.key}',
            'state': str(map(e.value)['state']) ?? 'unknown',
          },
      ],
    },
    'scheduler': {
      'enabled': true,
      'jobs': jobs.length,
      'activeJobs': jobs
          .where((j) => j['enabled'] != false && j['state'] != 'paused')
          .length,
      'heartbeatAgeSec': jobs.isEmpty
          ? null
          : number(jobs.first['scheduler_heartbeat_age_s']),
      'tickSeconds': 60,
    },
    'health': {
      'running': false,
      'checkedAt': null,
      'passed': null,
      'issues': <String>[],
    },
    'memoryPressure': str(map(s['memory'])['pressure']),
    'diskPressure': str(map(s['disk'])['pressure']),
    'bots': profiles.length,
  });
}
