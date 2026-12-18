import 'dart:convert';

import 'package:botbotbot/data/remote/management.dart';
import 'package:botbotbot/data/remote/providers.dart';
import 'package:botbotbot/l10n/gen/app_localizations.dart';
import 'package:companion_api/companion_api.dart' as api;
import 'package:design_system/design_system.dart';
import 'package:dio/dio.dart';
import 'package:flutter_localizations/flutter_localizations.dart'
    show GlobalWidgetsLocalizations;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/support/fake_adapter.dart';

/// What a route answers: a JSON body (200), a [ResponseBody], or it throws
/// (a [DioException] for offline).
typedef Answer = Object? Function(RequestOptions o);

/// A companion faked at the HTTP level: answers by `METHOD /path`, and
/// records each call with its query and JSON body.
class FakeCompanion {
  FakeCompanion(this.routes);

  final Map<String, Answer> routes;
  final calls = <({String key, Map<String, dynamic> query, Object? body})>[];

  late final adapter = FakeAdapter((o, _) {
    final key = '${o.method} ${o.path}';
    final data = o.data;
    calls.add((
      key: key,
      query: Map.of(o.queryParameters),
      body: data is String ? jsonDecode(data) : data,
    ));
    final answer = routes[key];
    if (answer == null) {
      return jsonBody(404, {'code': 'not_found', 'title': 'Not found'});
    }
    final r = answer(o);
    return r is ResponseBody ? r : jsonBody(200, r);
  });

  late final client = api.CompanionApi(
    Dio(BaseOptions(baseUrl: 'https://m1.test'))..httpClientAdapter = adapter,
  ).api;

  /// The calls to [key], oldest first.
  List<({String key, Map<String, dynamic> query, Object? body})> callsTo(
    String key,
  ) => [
    for (final c in calls)
      if (c.key == key) c,
  ];
}

/// No content (204).
ResponseBody noContent() => ResponseBody.fromString('', 204);

/// A refusal with a problem code.
ResponseBody problem(int status, String code, {String? detail}) => jsonBody(
  status,
  {'code': code, 'title': code, 'status': status, 'detail': ?detail},
);

/// The active machine's URL, fixed.
class FixedUrl extends ServerUrl {
  FixedUrl(this.url);
  final String? url;

  @override
  Future<String?> build() async => url;
}

/// Pumps [screen] as the app's first page, with [companion] behind
/// `apiClientProvider`. Pushed routes that the test router does not know
/// show `route:<location>`; [routes] adds more.
Future<void> pumpControl(
  WidgetTester tester,
  Widget screen, {
  required FakeCompanion companion,
  List<Object> overrides = const [],
  String url = 'https://m1.test',
  List<RouteBase> routes = const [],
}) async {
  tester.view.physicalSize = const Size(1080, 2400);
  tester.view.devicePixelRatio = 2.75;
  addTearDown(tester.view.reset);
  final router = GoRouter(
    routes: [
      GoRoute(path: '/', builder: (context, state) => screen),
      ...routes,
    ],
    errorBuilder: (context, state) =>
        Scaffold(body: Text('route:${state.uri}')),
  );
  addTearDown(router.dispose);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        apiClientProvider.overrideWithValue(companion.client),
        serverUrlProvider.overrideWith(() => FixedUrl(url)),
        ...overrides.cast(),
      ],
      child: MaterialApp.router(
        theme: DsTheme.dark(),
        routerConfig: router,
        localizationsDelegates: const [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
        ],
        supportedLocales: AppLocalizations.supportedLocales,
      ),
    ),
  );
  await tester.pumpAndSettle();
}

Map<String, Object?> botJson(
  String id,
  String name, {
  String color = '#E6D04A',
  String? profile,
}) => {
  'id': id,
  'displayName': name,
  'color': color,
  'avatar': null,
  'profile': profile ?? id,
  'role': null,
  'hidden': false,
};

final bots = [
  botJson('default', 'Hermes'),
  botJson('scout', 'Scout', color: '#7FB2F0'),
];

Map<String, Object?> machineJson({
  String name = 'mac-mini',
  bool running = true,
  bool schedulerOn = true,
  bool healthRunning = false,
  bool? passed,
  List<String> issues = const [],
  String? checkedAt,
  List<Map<String, String>> platforms = const [],
}) => {
  'name': name,
  'hermesVersion': '0.9.0',
  'overall': 'ok',
  'gateway': {
    'state': running ? 'running' : 'stopped',
    'running': running,
    'activeSessions': 0,
    'platforms': platforms,
  },
  'scheduler': {
    'enabled': schedulerOn,
    'jobs': 6,
    'activeJobs': 5,
    'heartbeatAgeSec': 3,
    'tickSeconds': 60,
  },
  'health': {
    'running': healthRunning,
    'checkedAt': checkedAt,
    'passed': passed,
    'issues': issues,
  },
  'memoryPressure': null,
  'diskPressure': null,
  'bots': 2,
};

/// The [DsSwitch] labelled [label].
Finder dsSwitch(String label) =>
    find.byWidgetPredicate((w) => w is DsSwitch && w.label == label);

/// Whether the [DsSwitch] labelled [label] is on.
bool switchOn(WidgetTester tester, String label) =>
    tester.widget<DsSwitch>(dsSwitch(label)).value;
