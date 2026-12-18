import 'package:botbotbot/features/models/presentation/models_screen.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/support/fake_adapter.dart';
import 'control_support.dart';

Map<String, Object?> provider(
  String id,
  String name, {
  String kind = 'key',
  String status = 'not_set_up',
  String? keyName,
  List<String> models = const [],
  bool isDefault = false,
}) => {
  'id': id,
  'name': name,
  'kind': kind,
  'status': status,
  'keyName': keyName,
  'models': models,
  'isDefault': isDefault,
};

Map<String, Object?> modelsJson({
  String scheduledMode = 'default',
  String? scheduledModel,
  List<Map<String, Object?>>? providers,
}) => {
  'default': {
    'provider': 'anthropic',
    'model': 'claude-sonnet',
    'providerName': 'Anthropic',
    'bots': ['default', 'scout'],
  },
  'scheduled': {
    'mode': scheduledMode,
    if (scheduledModel != null) 'provider': 'anthropic',
    'model': ?scheduledModel,
  },
  'providers':
      providers ??
      [
        provider(
          'anthropic',
          'Anthropic',
          status: 'key_saved',
          keyName: 'ANTHROPIC_API_KEY',
          models: ['claude-sonnet', 'claude-haiku'],
          isDefault: true,
        ),
        provider('openrouter', 'OpenRouter', keyName: 'OPENROUTER_API_KEY'),
        provider(
          'nous',
          'Nous Portal',
          kind: 'signin',
          status: 'not_signed_in',
        ),
      ],
  'botsOnOtherModel': [
    {'botId': 'scout', 'provider': 'anthropic', 'model': 'claude-haiku'},
  ],
};

Map<String, Object?> key(
  String name, {
  bool isSet = false,
  bool advanced = false,
  String description = 'A key',
}) => {
  'name': name,
  'isSet': isSet,
  'description': description,
  'provider': null,
  'url': null,
  'advanced': advanced,
};

FakeCompanion companion({Map<String, Answer> more = const {}}) =>
    FakeCompanion({
      'GET /models': (_) => modelsJson(),
      'GET /keys': (_) => [
        key('ANTHROPIC_API_KEY', isSet: true, description: 'Anthropic'),
        key('OPENROUTER_API_KEY', description: 'OpenRouter'),
        key('FIRECRAWL_API_KEY', advanced: true, description: 'Web'),
      ],
      'GET /bots': (_) => bots,
      ...more,
    });

/// A few frames, for screens that spin and never settle.
Future<void> settleFrames(WidgetTester tester) async {
  for (var i = 0; i < 5; i++) {
    await tester.pump(const Duration(milliseconds: 50));
  }
}

void main() {
  testWidgets('shows the default model, providers, other bots and keys', (
    tester,
  ) async {
    await pumpControl(tester, const ModelsScreen(), companion: companion());

    expect(find.text('claude-sonnet'), findsOneWidget);
    expect(find.text('Anthropic · used by 2 bots'), findsOneWidget);
    expect(find.text('Key saved'), findsOneWidget);
    expect(find.text('Not set up'), findsOneWidget);
    expect(find.text('Not signed in'), findsOneWidget);
    expect(find.text('Scout'), findsOneWidget);
    expect(find.text('Pinned to claude-haiku'), findsOneWidget);

    await tester.scrollUntilVisible(find.text('OPENROUTER_API_KEY'), 200);
    expect(find.text('Set · Anthropic'), findsOneWidget);
    expect(find.text('Not set · OpenRouter'), findsOneWidget);
    // The advanced key that is not set waits behind "Show 1 more key".
    expect(find.text('FIRECRAWL_API_KEY'), findsNothing);
    await tester.scrollUntilVisible(find.text('Show 1 more key'), 200);
    await tester.tap(find.text('Show 1 more key'));
    await tester.pumpAndSettle();
    expect(find.text('FIRECRAWL_API_KEY'), findsOneWidget);
  });

  testWidgets('changes the default model with the picker', (tester) async {
    final c = companion(
      more: {
        'PUT /models/default': (o) => {
          'provider': 'anthropic',
          'model': 'claude-haiku',
          'providerName': 'Anthropic',
          'bots': <String>[],
        },
      },
    );
    await pumpControl(tester, const ModelsScreen(), companion: c);

    await tester.tap(find.widgetWithText(FilledButton, 'Change'));
    await tester.pumpAndSettle();
    // Only providers that can serve are offered.
    expect(find.text('OpenRouter'), findsOneWidget); // the row, not a section
    await tester.tap(find.widgetWithText(ListTile, 'claude-haiku'));
    await tester.pumpAndSettle();

    expect(c.callsTo('PUT /models/default').single.body, {
      'provider': 'anthropic',
      'model': 'claude-haiku',
    });
  });

  testWidgets('pins scheduled tasks to a model', (tester) async {
    final c = companion(
      more: {
        'PUT /models/scheduled': (o) => {
          'mode': 'pinned',
          'provider': 'anthropic',
          'model': 'claude-haiku',
        },
      },
    );
    await pumpControl(tester, const ModelsScreen(), companion: c);

    await tester.tap(find.text('A pinned model'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(ListTile, 'claude-haiku'));
    await tester.pumpAndSettle();

    expect(c.callsTo('PUT /models/scheduled').single.body, {
      'mode': 'pinned',
      'provider': 'anthropic',
      'model': 'claude-haiku',
    });
  });

  testWidgets('sets a key obscured, and clears one after confirming', (
    tester,
  ) async {
    final c = companion(
      more: {
        'PUT /keys/OPENROUTER_API_KEY': (_) => {
          'name': 'OPENROUTER_API_KEY',
          'isSet': true,
        },
        'DELETE /keys/ANTHROPIC_API_KEY': (_) => noContent(),
      },
    );
    await pumpControl(tester, const ModelsScreen(), companion: c);

    // The provider row's Add opens the key dialog.
    await tester.tap(find.text('Add'));
    await tester.pumpAndSettle();
    expect(find.text('Set OPENROUTER_API_KEY'), findsOneWidget);
    final field = find.byType(TextField);
    expect(tester.widget<TextField>(field).obscureText, isTrue);
    await tester.enterText(field, ' sk-or-secret ');
    await tester.tap(find.widgetWithText(FilledButton, 'Save'));
    await tester.pumpAndSettle();
    expect(c.callsTo('PUT /keys/OPENROUTER_API_KEY').single.body, {
      'value': 'sk-or-secret',
    });
    expect(find.text('OPENROUTER_API_KEY saved'), findsOneWidget);
    expect(find.textContaining('sk-or-secret'), findsNothing);

    await tester.scrollUntilVisible(find.byTooltip('Clear'), 200);
    await tester.tap(find.byTooltip('Clear'));
    await tester.pumpAndSettle();
    expect(find.text('Clear ANTHROPIC_API_KEY?'), findsOneWidget);
    await tester.tap(find.widgetWithText(FilledButton, 'Clear'));
    await tester.pumpAndSettle();
    expect(c.callsTo('DELETE /keys/ANTHROPIC_API_KEY'), hasLength(1));
  });

  testWidgets('signs in with a device code and polls until approved', (
    tester,
  ) async {
    var polls = 0;
    final c = companion(
      more: {
        'POST /models/providers/nous/sign-in': (_) => jsonBody(201, {
          'sessionId': 's1',
          'userCode': 'ABCD-1234',
          'verificationUrl': 'https://portal.nous.test/device',
          'expiresIn': 600,
          'pollInterval': 2,
        }),
        'GET /models/providers/nous/sign-in/s1': (_) {
          polls++;
          return {'status': polls < 2 ? 'pending' : 'approved', 'error': null};
        },
      },
    );
    await pumpControl(tester, const ModelsScreen(), companion: c);

    await tester.tap(find.text('Sign in'));
    // The dialog spins while it waits, so it never settles: pump by hand.
    await settleFrames(tester);
    expect(find.text('Sign in to Nous Portal'), findsOneWidget);
    expect(find.text('ABCD-1234'), findsOneWidget);
    expect(find.text('https://portal.nous.test/device'), findsOneWidget);
    expect(polls, 0);

    await tester.pump(const Duration(seconds: 2));
    await settleFrames(tester);
    expect(polls, 1);
    expect(find.text('Sign in to Nous Portal'), findsOneWidget);
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();
    expect(polls, 2);
    expect(find.text('Sign in to Nous Portal'), findsNothing);
    expect(find.text('Signed in to Nous Portal'), findsOneWidget);
  });

  testWidgets('a failed sign-in says so and offers a retry', (tester) async {
    final c = companion(
      more: {
        'POST /models/providers/nous/sign-in': (_) => jsonBody(201, {
          'sessionId': 's1',
          'userCode': null,
          'verificationUrl': 'https://portal.nous.test/device',
          'expiresIn': 600,
          'pollInterval': 1,
        }),
        'GET /models/providers/nous/sign-in/s1': (_) => {
          'status': 'expired',
          'error': null,
        },
      },
    );
    await pumpControl(tester, const ModelsScreen(), companion: c);

    await tester.tap(find.text('Sign in'));
    await settleFrames(tester);
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
    expect(find.text('The code expired. Try again.'), findsOneWidget);
    expect(find.text('Try again'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
  });

  testWidgets('offline shows an error with a retry', (tester) async {
    final c = FakeCompanion({
      'GET /models': (o) => throw DioException.connectionError(
        requestOptions: o,
        reason: 'offline',
      ),
      'GET /keys': (_) => <Object>[],
      'GET /bots': (_) => bots,
    });
    await pumpControl(tester, const ModelsScreen(), companion: c);

    expect(find.text('claude-sonnet'), findsNothing);
    expect(find.text('Try again'), findsOneWidget);
  });
}
