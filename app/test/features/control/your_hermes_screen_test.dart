import 'dart:async';

import 'package:botbotbot/data/remote/companion_gateway.dart';
import 'package:botbotbot/data/remote/providers.dart';
import 'package:botbotbot/features/chat/presentation/chat_markdown.dart'
    show linkLauncherProvider;
import 'package:botbotbot/features/hermes/application/hermes_providers.dart';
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
  'api_server',
  'version',
  'approvals',
  'other_bots',
];

Map<String, Object?> connectionJson({
  String mode = 'remote',
  Map<String, Object?>? signIn,
  Map<String, String> statuses = const {},
  Map<String, String> unavailable = const {},
  bool shareEndpoints = false,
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
  'consents': [
    {'name': 'share_endpoints', 'granted': shareEndpoints},
    {'name': 'mcp_sign_in_redirect', 'granted': false},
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

/// A loopback listener that answers what the test says.
class FakeRedirect implements LoopbackRedirect {
  final done = Completer<Map<String, String>>();
  bool closed = false;

  @override
  String get redirectUri => 'http://127.0.0.1:53682/callback';

  @override
  Future<Map<String, String>> get result => done.future;

  @override
  Future<void> close() async => closed = true;
}

void main() {
  testWidgets('a bundled Hermes: addresses and checks, no sign-in', (
    tester,
  ) async {
    final c = FakeCompanion({
      'GET /hermes/connection': (_) => connectionJson(mode: 'bundled'),
    });
    await pumpControl(tester, const YourHermesScreen(), companion: c);

    expect(find.textContaining('runs its own Hermes'), findsOneWidget);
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
    final c = FakeCompanion({
      'GET /hermes/connection': (_) =>
          connectionJson(statuses: {'approvals': 'warn', 'other_bots': 'warn'}),
      'POST /hermes/connection/fixes/approvals': (_) => {'restarting': false},
    });
    await pumpControl(tester, const YourHermesScreen(), companion: c);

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
    final c = FakeCompanion({
      'GET /hermes/connection': (_) => connectionJson(
        signIn: signedOut('password'),
        statuses: {'signed_in': 'missing', 'approvals': 'warn'},
      ),
    });
    await pumpControl(tester, const YourHermesScreen(), companion: c);

    expect(find.textContaining('Not signed in.'), findsOneWidget);
    expect(find.byKey(const ValueKey('fix-approvals')), findsNothing);
  });

  testWidgets('signs in with a username and password', (tester) async {
    var signedIn = false;
    final c = FakeCompanion({
      'GET /hermes/connection': (_) =>
          connectionJson(signIn: signedIn ? null : signedOut('password')),
      'POST /hermes/connection/sign-in': (_) {
        signedIn = true;
        return connectionJson();
      },
    });
    await pumpControl(tester, const YourHermesScreen(), companion: c);

    await tester.enterText(find.byKey(const ValueKey('hermes-user')), 'ada');
    await tester.enterText(
      find.byKey(const ValueKey('hermes-password')),
      'correct horse',
    );
    await tester.tap(find.byKey(const ValueKey('hermes-password-sign-in')));
    await tester.pumpAndSettle();

    expect(c.callsTo('POST /hermes/connection/sign-in').single.body, {
      'username': 'ada',
      'password': 'correct horse',
    });
    expect(find.text('Signed in as ada'), findsOneWidget);
    expect(find.text('Signed in to Hermes'), findsOneWidget);
  });

  testWidgets('signs in with a session token, and signs out after a confirm', (
    tester,
  ) async {
    var signedIn = false;
    final c = FakeCompanion({
      'GET /hermes/connection': (_) => connectionJson(
        signIn: signedIn
            ? {...signedOut('token'), 'signedIn': true, 'user': null}
            : signedOut('token'),
      ),
      'PUT /hermes/connection/token': (_) {
        signedIn = true;
        return connectionJson();
      },
      'DELETE /hermes/connection/sign-in': (_) {
        signedIn = false;
        return noContent();
      },
    });
    await pumpControl(tester, const YourHermesScreen(), companion: c);

    expect(find.text('Session token'), findsOneWidget);
    await tester.enterText(
      find.byKey(const ValueKey('hermes-token')),
      'session-token-0123456789abcdef',
    );
    await tester.tap(find.byKey(const ValueKey('hermes-token-sign-in')));
    await tester.pumpAndSettle();
    expect(c.callsTo('PUT /hermes/connection/token').single.body, {
      'token': 'session-token-0123456789abcdef',
    });
    expect(find.text('Session token'), findsNothing);

    await tester.tap(find.text('Sign out'));
    await tester.pumpAndSettle();
    expect(find.text('Sign out of Hermes?'), findsOneWidget);
    await tester.tap(find.text('Sign out').last);
    await tester.pumpAndSettle();
    expect(c.callsTo('DELETE /hermes/connection/sign-in'), hasLength(1));
    expect(find.text('Session token'), findsOneWidget);
  });

  testWidgets('a token from the machine cannot be signed out here', (
    tester,
  ) async {
    final c = FakeCompanion({
      'GET /hermes/connection': (_) => connectionJson(
        signIn: {...signedOut('token'), 'signedIn': true, 'fromEnv': true},
      ),
    });
    await pumpControl(tester, const YourHermesScreen(), companion: c);

    expect(find.textContaining('HERMES_WEB_TOKEN'), findsOneWidget);
    expect(find.text('Sign out'), findsNothing);
  });

  testWidgets('signs in through the browser with a loopback redirect', (
    tester,
  ) async {
    final redirect = FakeRedirect();
    final opened = <Uri>[];
    var signedIn = false;
    final c = FakeCompanion({
      'GET /hermes/connection': (_) => connectionJson(
        signIn: signedIn
            ? {
                ...signedOut('browser', providers: []),
                'signedIn': true,
                'user': 'oidc-user',
              }
            : signedOut(
                'browser',
                providers: [
                  {
                    'name': 'self-hosted',
                    'displayName': 'Company SSO',
                    'password': false,
                  },
                ],
              ),
      ),
      'POST /hermes/connection/sign-in/browser': (_) => {
        'authorizeUrl': 'https://hermes.ts.net/auth/native/authorize?state=s1',
        'state': 's1',
      },
      'POST /hermes/connection/sign-in/browser/complete': (_) {
        signedIn = true;
        return connectionJson();
      },
    });
    await pumpControl(
      tester,
      const YourHermesScreen(),
      companion: c,
      overrides: [
        loopbackRedirectProvider.overrideWithValue((_) async => redirect),
        linkLauncherProvider.overrideWithValue((uri) async {
          opened.add(uri);
          redirect.done.complete({'code': 'c1', 'state': 's1'});
        }),
      ],
    );

    await tester.tap(find.text('Sign in with Company SSO'));
    await tester.pumpAndSettle();

    expect(c.callsTo('POST /hermes/connection/sign-in/browser').single.body, {
      'redirectUri': 'http://127.0.0.1:53682/callback',
      'provider': 'self-hosted',
    });
    expect(opened.single.host, 'hermes.ts.net');
    expect(
      c.callsTo('POST /hermes/connection/sign-in/browser/complete').single.body,
      {'code': 'c1', 'state': 's1'},
    );
    expect(redirect.closed, isTrue);
    expect(find.text('Signed in as oidc-user'), findsOneWidget);
  });

  testWidgets('a browser answer for another sign-in is not redeemed', (
    tester,
  ) async {
    final redirect = FakeRedirect();
    final c = FakeCompanion({
      'GET /hermes/connection': (_) => connectionJson(
        signIn: signedOut(
          'browser',
          providers: [
            {'name': 'nous', 'displayName': 'Nous', 'password': false},
          ],
        ),
      ),
      'POST /hermes/connection/sign-in/browser': (_) => {
        'authorizeUrl': 'https://hermes.ts.net/auth/native/authorize',
        'state': 's1',
      },
    });
    await pumpControl(
      tester,
      const YourHermesScreen(),
      companion: c,
      overrides: [
        loopbackRedirectProvider.overrideWithValue((_) async => redirect),
        linkLauncherProvider.overrideWithValue((uri) async {
          redirect.done.complete({'code': 'c1', 'state': 'other'});
        }),
      ],
    );

    await tester.tap(find.text('Sign in with Nous'));
    await tester.pumpAndSettle();
    expect(
      c.callsTo('POST /hermes/connection/sign-in/browser/complete'),
      isEmpty,
    );
    expect(find.text("The sign-in didn't finish. Try again."), findsOneWidget);
  });

  testWidgets('features this Hermes lacks say why; sharing needs a switch', (
    tester,
  ) async {
    final c = FakeCompanion({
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
      'PUT /hermes/connection/consents/share_endpoints': (_) => {
        'consents': [
          {'name': 'share_endpoints', 'granted': true},
        ],
      },
    });
    await pumpControl(tester, const YourHermesScreen(), companion: c);

    await tester.scrollUntilVisible(
      find.text('Not available: this Hermes version does not have it'),
      200,
    );
    await tester.scrollUntilVisible(
      find.text('research: waiting to read its API key'),
      200,
    );
    await tester.scrollUntilVisible(
      dsSwitch('Share local model servers with every bot'),
      200,
    );
    expect(
      switchOn(tester, 'Share local model servers with every bot'),
      isFalse,
    );
    await tapVisible(
      tester,
      dsSwitch('Share local model servers with every bot'),
    );
    await tester.pumpAndSettle();
    expect(
      c.callsTo('PUT /hermes/connection/consents/share_endpoints').single.body,
      {'granted': true},
    );
  });

  testWidgets('signing in to MCP servers from the phone needs its own switch', (
    tester,
  ) async {
    final c = FakeCompanion({
      'GET /hermes/connection': (_) => connectionJson(
        unavailable: {'webhooks': 'this Hermes version does not have it'},
      ),
      'PUT /hermes/connection/consents/mcp_sign_in_redirect': (_) => {
        'consents': [
          {'name': 'share_endpoints', 'granted': false},
          {'name': 'mcp_sign_in_redirect', 'granted': true},
        ],
      },
    });
    await pumpControl(tester, const YourHermesScreen(), companion: c);
    // The newer screens' features are listed with the rest.
    await tester.scrollUntilVisible(find.text('Webhooks'), 200);
    expect(
      find.text('Not available: this Hermes version does not have it'),
      findsOneWidget,
    );
    const label = 'Sign in to MCP servers from this app';
    await tester.scrollUntilVisible(dsSwitch(label), 200);
    expect(switchOn(tester, label), isFalse);
    await tapVisible(tester, dsSwitch(label));
    await tester.pumpAndSettle();
    expect(
      c
          .callsTo('PUT /hermes/connection/consents/mcp_sign_in_redirect')
          .single
          .body,
      {'granted': true},
    );
    expect(
      c.callsTo('PUT /hermes/connection/consents/share_endpoints'),
      isEmpty,
    );
  });

  testWidgets('Models hides local model servers when Hermes lacks them', (
    tester,
  ) async {
    final c = FakeCompanion({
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
      companion: c,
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
