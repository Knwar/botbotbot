import 'package:botbotbot/data/remote/providers.dart';
import 'package:botbotbot/l10n/gen/app_localizations.dart';
import 'package:companion_api/companion_api.dart' as api;
import 'package:design_system/design_system.dart';
import 'package:flutter_localizations/flutter_localizations.dart'
    show GlobalWidgetsLocalizations;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

export '../tasks/task_test_support.dart'
    show FakeCompanion, refusal, botJson, taskJson;

/// A paired phone.
class PairedUrl extends ServerUrl {
  @override
  Future<String?> build() async => 'http://x.test';
}

/// A phone that is not paired yet.
class NoUrl extends ServerUrl {
  @override
  Future<String?> build() async => null;
}

api.Bot bot(String id, String name, {String? role, String color = '#7FB2F0'}) =>
    api.Bot.fromJson({
      'id': id,
      'displayName': name,
      'role': role,
      'hidden': false,
      'color': color,
      'avatar': null,
      'profile': id,
    });

api.Room room(
  String id,
  String name,
  List<String> bots, {
  String? lastText,
  String? lastAuthor,
  int latestSeq = 0,
}) => api.Room.fromJson({
  'id': id,
  'name': name,
  'bots': bots,
  'createdAt': null,
  'updatedAt': null,
  'latestSeq': latestSeq,
  'lastText': lastText,
  'lastAuthor': lastAuthor,
  'lastAt': null,
});

api.ActivityRunning running(
  String botId,
  String task, {
  int? step,
  int? steps,
}) => api.ActivityRunning.fromJson({
  'botId': botId,
  'taskId': 'j-$botId',
  'name': task,
  'startedAt': null,
  'sessionId': null,
  'step': step,
  'steps': steps,
});

api.Activity activity({List<api.ActivityRunning> running = const []}) =>
    api.Activity(
      running: running,
      upNext: const [],
      recent: const [],
      webhookRuns: const [],
    );

/// Where the app went: every other route shows its own location.
GoRouter testRouter(
  String initial,
  Map<String, Widget Function(GoRouterState)> screens,
) {
  return GoRouter(
    initialLocation: initial,
    routes: [
      for (final e in screens.entries)
        GoRoute(path: e.key, builder: (context, state) => e.value(state)),
      GoRoute(
        path: '/:a',
        builder: (context, state) => _Landed(state.uri.toString()),
      ),
      GoRoute(
        path: '/:a/:b',
        builder: (context, state) => _Landed(state.uri.toString()),
      ),
      GoRoute(
        path: '/:a/:b/:c',
        builder: (context, state) => _Landed(state.uri.toString()),
      ),
      GoRoute(
        path: '/:a/:b/:c/:d',
        builder: (context, state) => _Landed(state.uri.toString()),
      ),
    ],
  );
}

class _Landed extends StatelessWidget {
  const _Landed(this.location);
  final String location;
  @override
  Widget build(BuildContext context) =>
      Scaffold(body: Center(child: Text('at $location')));
}

/// What [testRouter] shows for a route the test did not build.
Finder landedAt(String location) => find.text('at $location');

/// Pumps [router] or [home] on a phone-sized screen. Settles with timed
/// pumps, since a running task's spinner never stops.
Future<void> pumpChatsApp(
  WidgetTester tester, {
  required List<Override> overrides,
  GoRouter? router,
  Widget? home,
}) async {
  tester.view.physicalSize = const Size(390, 844);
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
      retry: (_, _) => null,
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
  await settleScreen(tester);
}

/// Lets futures, streams and short animations finish.
Future<void> settleScreen(WidgetTester tester) async {
  for (var i = 0; i < 8; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

/// GET /models: Hermes on claude-sonnet; OpenRouter connected with two models.
Map<String, Object?> modelsJson() => {
  'default': {
    'provider': 'anthropic',
    'model': 'claude-sonnet',
    'providerName': 'Anthropic',
    'bots': ['default'],
  },
  'scheduled': {'mode': 'default'},
  'providers': [
    {
      'id': 'openrouter',
      'name': 'OpenRouter',
      'kind': 'key',
      'status': 'connected',
      'keyName': 'OPENROUTER_API_KEY',
      'models': ['big/model', 'small/model'],
      'isDefault': false,
    },
  ],
  'botsOnOtherModel': <Object>[],
};
