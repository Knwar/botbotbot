import 'dart:convert';

import 'package:botbotbot/data/remote/management.dart';
import 'package:botbotbot/l10n/gen/app_localizations.dart';
import 'package:companion_api/companion_api.dart' as api;
import 'package:design_system/design_system.dart';
import 'package:dio/dio.dart';
import 'package:flutter_localizations/flutter_localizations.dart'
    show GlobalWidgetsLocalizations;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/support/fake_adapter.dart';

/// A fake companion for the management routes: `'GET /bots'` → a handler
/// returning the JSON body, or a [ResponseBody] for any other status.
/// Unknown routes answer 404. Every request is kept in [requests].
class FakeCompanion {
  FakeCompanion(this.routes);

  final Map<String, Object? Function(RequestOptions o)> routes;
  late final adapter = FakeAdapter((o, _) {
    final handler = routes['${o.method} ${o.path}'];
    if (handler == null) {
      return jsonBody(404, {'code': 'not_found', 'detail': o.path});
    }
    final r = handler(o);
    return r is ResponseBody ? r : jsonBody(200, r);
  });

  late final client = api.CompanionApi(Dio()..httpClientAdapter = adapter).api;

  List<RequestOptions> get requests => adapter.requests;

  /// The requests to `METHOD path`.
  List<RequestOptions> sent(String route) =>
      requests.where((o) => '${o.method} ${o.path}' == route).toList();

  /// A request's JSON body as a map.
  static Map<String, Object?> body(RequestOptions o) {
    final d = o.data;
    if (d is Map<String, Object?>) return d;
    if (d is String) return jsonDecode(d) as Map<String, Object?>;
    return jsonDecode(jsonEncode(d)) as Map<String, Object?>;
  }

  Override get override => apiClientProvider.overrideWithValue(client);
}

/// A refusal with a `detail` written for people.
ResponseBody refusal(String detail, {int status = 400}) =>
    jsonBody(status, {'code': 'validation_failed', 'detail': detail});

Map<String, Object?> botJson({String id = 'default', String name = 'Scout'}) =>
    {
      'role': null,
      'hidden': false,
      'id': id,
      'displayName': name,
      'color': '#7FB2F0',
      'avatar': null,
      'profile': id,
    };

Map<String, Object?> taskJson({
  String id = 'j1',
  String botId = 'default',
  String name = 'Release watch',
  Map<String, Object?>? schedule,
  bool enabled = true,
  DateTime? nextRunAt,
  String? chatSessionId,
  int runCount = 6,
  String? runningSince,
  String? model,
  String? modelProvider,
}) => {
  'id': id,
  'botId': botId,
  'name': name,
  'prompt': 'Check the release notes.',
  'schedule':
      schedule ??
      {
        'kind': 'cron',
        'display': '0 8 * * *',
        'expr': '0 8 * * *',
        'minutes': null,
        'runAt': null,
      },
  'timezone': null,
  'enabled': enabled,
  'state': enabled ? 'scheduled' : 'paused',
  'nextRunAt': nextRunAt?.toUtc().toIso8601String(),
  'lastRunAt': null,
  'lastStatus': null,
  'lastError': null,
  'model': model,
  'modelProvider': modelProvider,
  'reportTo': 'thread',
  'notify': 'changes',
  'chatSessionId': chatSessionId,
  'runCount': runCount,
  'runningSince': runningSince,
};

Map<String, Object?> runJson({
  required String sessionId,
  required DateTime startedAt,
  String status = 'done',
  int? durationSec = 41,
  String? summary,
  String? error,
  String taskId = 'j1',
}) => {
  'sessionId': sessionId,
  'taskId': taskId,
  'botId': 'default',
  'status': status,
  'startedAt': startedAt.toUtc().toIso8601String(),
  'endedAt': null,
  'durationSec': durationSec,
  'summary': summary,
  'error': error,
};

/// Pumps [router] (or [home]) on a phone-sized screen with the app's theme
/// and strings.
Future<void> pumpTaskApp(
  WidgetTester tester, {
  required List<Override> overrides,
  GoRouter? router,
  Widget? home,
  Size size = const Size(390, 844),
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  const delegates = [
    AppLocalizations.delegate,
    GlobalMaterialLocalizations.delegate,
    GlobalWidgetsLocalizations.delegate,
  ];
  await tester.pumpWidget(
    ProviderScope(
      overrides: overrides,
      child: router != null
          ? MaterialApp.router(
              theme: DsTheme.dark(),
              localizationsDelegates: delegates,
              supportedLocales: AppLocalizations.supportedLocales,
              routerConfig: router,
            )
          : MaterialApp(
              theme: DsTheme.dark(),
              localizationsDelegates: delegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: home,
            ),
    ),
  );
  await tester.pumpAndSettle();
}
