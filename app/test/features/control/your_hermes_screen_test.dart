import 'package:botbotbot/data/remote/app_gateway.dart';
import 'package:botbotbot/data/remote/providers.dart';
import 'package:botbotbot/features/hermes/presentation/your_hermes_screen.dart';
import 'package:botbotbot/features/models/presentation/models_screen.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'control_support.dart';

Map<String, Object?> check(String id, [String status = 'ok', String? detail]) =>
    {'id': id, 'status': status, 'detail': detail};

const _checkIds = [
  'reachable',
  'web_access',
  'signed_in',
  'version',
  'approvals',
  'other_bots',
];

Map<String, Object?> connectionJson({
  String mode = 'remote',
  Map<String, Object?>? signIn,
  Map<String, String> statuses = const {},
  Map<String, String> unavailable = const {},
  List<Map<String, Object?>>? bots,
}) => {
  'mode': mode,
  'webUrl': 'http://studio.ts.net:9120',
  'apiUrl': 'http://studio.ts.net:8642',
  'version': '1.0.3',
  'versionStanding': 'tested',
  'signIn': mode == 'bundled'
      ? null
      : (signIn ??
            {
              'kind': 'password',
              'signedIn': true,
              'fromEnv': false,
              'user': 'ada',
              'provider': 'basic',
              'expiresAt': null,
              'providers': [
                {'name': 'basic', 'displayName': 'Username', 'password': true},
              ],
              'webPublicUrl': null,
            }),
  'checks': [
    for (final id in _checkIds)
      check(id, statuses[id] ?? 'ok', statuses[id] == null ? null : 'smth'),
  ],
  'features': [
    for (final id in [
      'chat',
      'approvals',
      'management',
      'tasks',
      'local_models',
      'files',
      'library',
      'messaging',
      'integrations',
      'webhooks',
      'usage',
      'voice',
    ])
      {
        'id': id,
        'available': !unavailable.containsKey(id),
        'reason': unavailable[id],
      },
  ],
  'bots':
      bots ??
      [
        {'id': 'default', 'ready': true, 'problem': null},
      ],
};

Map<String, Object?> signedOut(String kind, {List<Object?>? providers}) => {
  'kind': kind,
  'signedIn': false,
  'fromEnv': false,
  'user': null,
  'provider': null,
  'expiresAt': null,
  'providers':
      providers ??
      [
        {'name': 'basic', 'displayName': 'Username', 'password': true},
      ],
  'webPublicUrl': null,
};

/// Scrolls [finder] into view (the list builds lazily), then taps it.
Future<void> tapVisible(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
}

void main() {
  testWidgets('a bundled Hermes: addresses and checks, no sign-in', (
    tester,
  ) async {
    final c = FakeBackend({
      'GET /hermes/connection': (_) => connectionJson(mode: 'bundled'),
    });
    await pumpControl(tester, const YourHermesScreen(), backend: c);

    expect(
      find.textContaining("set up with botbotbot's deploy files"),
      findsOneWidget,
    );
    expect(find.text('http://studio.ts.net:8642'), findsOneWidget);
    expect(find.text('1.0.3 (tested)'), findsOneWidget);
    expect(find.text('SIGN-IN'), findsNothing);
    expect(find.text('Hermes answers'), findsOneWidget);
    expect(find.text('OK'), findsNWidgets(_checkIds.length));
    await tester.scrollUntilVisible(find.text('BOTS'), 200);
    expect(find.text('PERMISSIONS'), findsNothing);
  });

  testWidgets('a missing requirement says what to do; a fix asks first', (
    tester,
  ) async {
    final c = FakeBackend({
      'GET /hermes/connection': (_) =>
          connectionJson(statuses: {'approvals': 'warn', 'other_bots': 'warn'}),
      'POST /hermes/connection/fixes/approvals': (_) => {'restarting': false},
    });
    await pumpControl(tester, const YourHermesScreen(), backend: c);

    expect(
      find.textContaining('Bots run risky commands without asking'),
      findsOneWidget,
    );
    expect(find.text('Found: smth'), findsWidgets);

    await tapVisible(tester, find.byKey(const ValueKey('fix-approvals')));
    await tester.pumpAndSettle();
    expect(find.text('Ask before risky commands?'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(c.callsTo('POST /hermes/connection/fixes/approvals'), isEmpty);

    await tapVisible(tester, find.byKey(const ValueKey('fix-approvals')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Change it'));
    await tester.pumpAndSettle();
    expect(c.callsTo('POST /hermes/connection/fixes/approvals').single.body, {
      'confirm': true,
    });
    expect(find.text('Changed'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.byKey(const ValueKey('fix-multiplex')),
      200,
    );
  });

  testWidgets('no fixes are offered while signed out', (tester) async {
    final c = FakeBackend({
      'GET /hermes/connection': (_) => connectionJson(
        signIn: signedOut('password'),
        statuses: {'signed_in': 'missing', 'approvals': 'warn'},
      ),
    });
    await pumpControl(tester, const YourHermesScreen(), backend: c);

    expect(find.textContaining('Not signed in.'), findsOneWidget);
    expect(find.byKey(const ValueKey('fix-approvals')), findsNothing);
  });

  testWidgets('shows who is signed in, and signs out after a confirm', (
    tester,
  ) async {
    final c = FakeBackend({
      'GET /hermes/connection': (_) => connectionJson(),
      'DELETE /hermes/connection/sign-in': (_) => noContent(),
    });
    await pumpControl(tester, const YourHermesScreen(), backend: c);

    expect(find.text('Signed in as ada'), findsOneWidget);
    await tester.tap(find.text('Sign out'));
    await tester.pumpAndSettle();
    expect(find.text('Sign out of Hermes?'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(c.callsTo('DELETE /hermes/connection/sign-in'), isEmpty);

    await tester.tap(find.text('Sign out'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sign out').last);
    await tester.pumpAndSettle();
    expect(c.callsTo('DELETE /hermes/connection/sign-in'), hasLength(1));
  });

  testWidgets('features this Hermes lacks say why; bots not ready too', (
    tester,
  ) async {
    final c = FakeBackend({
      'GET /hermes/connection': (_) => connectionJson(
        unavailable: {'tasks': 'this Hermes version does not have it'},
        bots: [
          {'id': 'default', 'ready': true, 'problem': null},
          {
            'id': 'research',
            'ready': false,
            'problem': 'research: waiting to read its API key',
          },
        ],
      ),
    });
    await pumpControl(tester, const YourHermesScreen(), backend: c);

    await tester.scrollUntilVisible(
      find.text('Not available: this Hermes version does not have it'),
      200,
    );
    await tester.scrollUntilVisible(
      find.text('research: waiting to read its API key'),
      200,
    );
    expect(find.text('PERMISSIONS'), findsNothing);
  });

  testWidgets('Models hides local model servers when Hermes lacks them', (
    tester,
  ) async {
    final c = FakeBackend({
      'GET /models': (_) => {
        'default': {
          'provider': 'anthropic',
          'model': 'claude-sonnet',
          'providerName': 'Anthropic',
          'bots': ['default'],
        },
        'scheduled': {'mode': 'default'},
        'providers': <Object>[],
        'botsOnOtherModel': <Object>[],
      },
      'GET /bots': (_) => bots,
      'GET /keys': (_) => <Object>[],
      'GET /models/endpoints': (_) => <Object>[],
    });
    await pumpControl(
      tester,
      const ModelsScreen(),
      backend: c,
      overrides: [
        capabilitiesProvider.overrideWith(
          (ref) async => const CapabilitiesDto(
            apiVersion: 1,
            companionVersion: '1.0.0',
            chatTransport: ChatTransport.chatStream,
            hermesUnavailable: {'local_models': 'not signed in to Hermes'},
          ),
        ),
      ],
    );

    await tester.scrollUntilVisible(
      find.byKey(const ValueKey('servers-unavailable')),
      200,
    );
    expect(
      find.text('Not available on this Hermes: not signed in to Hermes'),
      findsOneWidget,
    );
    expect(find.byKey(const ValueKey('server-add')), findsNothing);
  });
}
