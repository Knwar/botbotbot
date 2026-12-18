import 'package:botbotbot/features/models/application/models_providers.dart';
import 'package:botbotbot/features/models/presentation/model_server_screen.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'control_support.dart';
import 'models_screen_test.dart' show modelsJson, server;

/// A first page with a button that opens [location], so the form can pop.
Future<void> openForm(
  WidgetTester tester,
  FakeCompanion c, {
  String location = '/servers/new',
}) async {
  await pumpControl(
    tester,
    Builder(
      builder: (context) => Scaffold(
        body: TextButton(
          onPressed: () => context.push(location),
          child: const Text('open'),
        ),
      ),
    ),
    companion: c,
    routes: [
      GoRoute(
        path: '/servers/new',
        builder: (context, state) => const ModelServerScreen(),
      ),
      GoRoute(
        path: '/servers/:id',
        builder: (context, state) =>
            ModelServerScreen(endpointId: state.pathParameters['id']),
      ),
    ],
  );
  await tester.tap(find.text('open'));
  await tester.pumpAndSettle();
}

FakeCompanion companion({Map<String, Answer> more = const {}}) =>
    FakeCompanion({
      'GET /bots': (_) => bots,
      'GET /models': (_) => modelsJson(),
      'GET /models/endpoints': (_) => [server('omlx', 'oMLX', hasApiKey: true)],
      ...more,
    });

Map<String, Object?> okResult({
  String baseUrl = 'http://host.docker.internal:8000/v1',
}) => {
  'ok': true,
  'reachable': true,
  'problem': null,
  'message': null,
  'models': ['qwen3-30b', 'gemma-3-12b'],
  'baseUrl': baseUrl,
};

Finder field(String key) => find.byKey(ValueKey(key));

void main() {
  test('loopback addresses are told apart from the computer\'s', () {
    for (final u in [
      'http://localhost:8000/v1',
      'http://127.0.0.1:1234',
      'http://[::1]:8000/v1',
      'http://0.0.0.0:11434',
    ]) {
      expect(isLoopbackUrl(u), isTrue, reason: u);
    }
    for (final u in [
      'http://host.docker.internal:8000/v1',
      'http://192.168.1.20:11434/v1',
      'http://mac.tail.ts.net:8000',
      'localhost:8000',
    ]) {
      expect(isLoopbackUrl(u), isFalse, reason: u);
    }
    expect(
      withDockerHost('http://localhost:8000/v1'),
      'http://host.docker.internal:8000/v1',
    );
    expect(isHttpUrl('ftp://nas/models'), isFalse);
    expect(isHttpUrl('http://nas.lan:8000'), isTrue);
  });

  testWidgets('adds a server: localhost help, test, pick a model, save', (
    tester,
  ) async {
    final c = companion(
      more: {
        'POST /models/endpoints/test': (_) => okResult(),
        'POST /models/endpoints': (_) => server('omlx', 'oMLX'),
      },
    );
    await openForm(tester, c);

    expect(find.text('Add local model server'), findsOneWidget);
    await tester.enterText(field('server-name'), 'oMLX');
    await tester.enterText(field('server-url'), 'http://localhost:8000');
    await tester.pump();
    // localhost is the Hermes container: the form says so and offers the fix.
    expect(find.text('localhost won\'t reach your computer'), findsOneWidget);
    await tester.tap(field('server-use-docker-host'));
    await tester.pump();
    expect(
      tester.widget<TextField>(field('server-url')).controller!.text,
      'http://host.docker.internal:8000',
    );
    expect(field('server-loopback'), findsNothing);

    // Save waits for a model.
    expect(tester.widget<FilledButton>(field('server-save')).onPressed, isNull);
    await tester.tap(field('server-test'));
    await tester.pumpAndSettle();
    expect(c.callsTo('POST /models/endpoints/test').single.body, {
      'baseUrl': 'http://host.docker.internal:8000',
      'apiMode': '',
    });
    expect(find.text('Connected: 2 models found'), findsOneWidget);
    // It answered under /v1: that address is the one saved.
    expect(
      find.text(
        'It answered at http://host.docker.internal:8000/v1; that address will be saved.',
      ),
      findsOneWidget,
    );
    expect(
      tester.widget<TextField>(field('server-model')).controller!.text,
      'qwen3-30b',
    );

    await tester.ensureVisible(field('server-model-gemma-3-12b'));
    await tester.pumpAndSettle();
    await tester.tap(field('server-model-gemma-3-12b'));
    await tester.pump();
    await tester.ensureVisible(field('server-make-default'));
    await tester.pumpAndSettle();
    await tester.tap(field('server-make-default'));
    await tester.pump();
    await tester.tap(field('server-save'));
    await tester.pumpAndSettle();

    expect(c.callsTo('POST /models/endpoints').single.body, {
      'name': 'oMLX',
      'baseUrl': 'http://host.docker.internal:8000/v1',
      'model': 'gemma-3-12b',
      'models': ['qwen3-30b', 'gemma-3-12b'],
      'apiMode': '',
      'makeDefault': true,
    });
    expect(find.text('oMLX saved'), findsOneWidget);
    expect(find.text('open'), findsOneWidget);
  });

  testWidgets('a failed test says what to do, in plain words', (tester) async {
    final c = companion(
      more: {
        'POST /models/endpoints/test': (_) => {
          'ok': false,
          'reachable': false,
          'problem': 'unreachable',
          'message': 'Could not reach http://192.168.1.20:8000/v1/models.',
          'models': <String>[],
          'baseUrl': 'http://192.168.1.20:8000/v1',
        },
      },
    );
    await openForm(tester, c);

    await tester.enterText(field('server-url'), 'http://192.168.1.20:8000/v1');
    await tester.pump();
    expect(field('server-loopback'), findsNothing);
    await tester.tap(field('server-test'));
    await tester.pumpAndSettle();
    expect(find.textContaining('listens on 0.0.0.0'), findsOneWidget);
    expect(
      find.text(
        'Hermes said: Could not reach http://192.168.1.20:8000/v1/models.',
      ),
      findsOneWidget,
    );
  });

  testWidgets('a key goes only to the server; a bad URL is flagged', (
    tester,
  ) async {
    final c = companion(
      more: {
        'POST /models/endpoints/test': (_) => {
          ...okResult(baseUrl: 'https://llm.lan/v1'),
          'ok': false,
          'problem': 'auth',
          'message': 'The endpoint rejected the API key.',
          'models': <String>[],
        },
      },
    );
    await openForm(tester, c);

    await tester.enterText(field('server-url'), 'llm.lan/v1');
    await tester.pump();
    expect(
      find.text('Enter a full address starting with http:// or https://'),
      findsOneWidget,
    );
    expect(
      tester.widget<OutlinedButton>(field('server-test')).onPressed,
      isNull,
    );
    await tester.enterText(field('server-url'), 'https://llm.lan/v1');
    await tester.enterText(field('server-key'), ' sk-wrong ');
    await tester.pump();
    expect(tester.widget<TextField>(field('server-key')).obscureText, isTrue);
    await tester.tap(field('server-test'));
    await tester.pumpAndSettle();
    expect(
      (c.callsTo('POST /models/endpoints/test').single.body! as Map)['apiKey'],
      'sk-wrong',
    );
    expect(find.textContaining('refused the API key'), findsOneWidget);
  });

  testWidgets(
    'edits a server: keeps or removes the saved key, shows refusals',
    (tester) async {
      final c = companion(
        more: {
          'POST /models/endpoints': (_) => problem(
            400,
            'hermes_rejected',
            detail: 'The saved API key is for http://a, not http://b.',
          ),
        },
      );
      await openForm(tester, c, location: '/servers/omlx');

      expect(find.text('oMLX'), findsWidgets);
      expect(
        find.text('A key is saved. Leave this empty to keep it.'),
        findsOne,
      );
      expect(
        tester.widget<TextField>(field('server-url')).controller!.text,
        'http://host.docker.internal:8000/v1',
      );
      await tester.tap(field('server-save'));
      await tester.pumpAndSettle();
      expect(c.callsTo('POST /models/endpoints').last.body, {
        'id': 'omlx',
        'name': 'oMLX',
        'baseUrl': 'http://host.docker.internal:8000/v1',
        'model': 'qwen3-30b',
        'apiMode': '',
      });
      expect(
        find.text('The saved API key is for http://a, not http://b.'),
        findsOneWidget,
      );

      await tester.tap(field('server-remove-key'));
      await tester.pump();
      await tester.tap(field('server-save'));
      await tester.pumpAndSettle();
      expect(
        (c.callsTo('POST /models/endpoints').last.body! as Map)['apiKey'],
        '',
      );
    },
  );

  testWidgets('removes a server after confirming; a refusal is shown', (
    tester,
  ) async {
    var inUse = true;
    final c = companion(
      more: {
        'DELETE /models/endpoints/omlx': (_) => inUse
            ? problem(
                409,
                'endpoint_in_use',
                detail: 'Move them to another model first (bots on its models: default)',
              )
            : noContent(),
      },
    );
    await openForm(tester, c, location: '/servers/omlx');

    Future<void> remove() async {
      await tester.tap(field('server-remove'));
      await tester.pumpAndSettle();
      expect(find.text('Remove oMLX?'), findsOneWidget);
      await tester.tap(find.widgetWithText(FilledButton, 'Remove'));
      await tester.pumpAndSettle();
    }

    await remove();
    expect(find.textContaining('Move them to another model'), findsOneWidget);
    expect(find.text('open'), findsNothing);
    // Let the refusal's snackbar go.
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();

    inUse = false;
    await remove();
    expect(c.callsTo('DELETE /models/endpoints/omlx'), hasLength(2));
    expect(find.text('oMLX removed'), findsOneWidget);
    expect(find.text('open'), findsOneWidget);
  });
}
