import 'dart:async';

import 'package:botbotbot/features/bots/presentation/bot_memories_screen.dart';
import 'package:botbotbot/features/bots/presentation/bot_persona_screen.dart';
import 'package:botbotbot/features/bots/presentation/bot_profile_screen.dart';
import 'package:dio/dio.dart' show RequestOptions;
import 'package:companion_api/companion_api.dart' as api;
import 'package:design_system/design_system.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'chats_test_support.dart';

Map<String, Object?> setupJson(
  String id,
  String name, {
  bool web = true,
  bool terminal = false,
  bool messageOtherBots = false,
  String? pinned,
}) => {
  'bot': botJson(id: id, name: name),
  'description': 'Tracks competitors.',
  'model': {
    'provider': pinned == null ? 'anthropic' : 'openrouter',
    'model': pinned ?? 'claude-sonnet',
    'followsDefault': pinned == null,
  },
  'toolsets': [
    {'name': 'web', 'label': 'Web', 'enabled': web},
    {'name': 'memory', 'label': 'Memory', 'enabled': true},
    {'name': 'terminal', 'label': 'Terminal', 'enabled': terminal},
  ],
  'messageOtherBots': messageOtherBots,
  'counts': {'tasks': 2, 'threads': 5, 'memories': 7},
  'skillsOn': 4,
  'mcpServers': 1,
};

void main() {
  late GoRouter router;

  Future<FakeCompanion> pump(
    WidgetTester tester,
    String botId, {
    Map<String, Object? Function(RequestOptions o)> extra = const {},
    Object? Function()? setup,
  }) async {
    final companion = FakeCompanion({
      'GET /bots': (_) => [
        botJson(id: 'default', name: 'Hermes'),
        botJson(id: 'scout', name: 'Scout'),
      ],
      'GET /bots/$botId/setup': (_) =>
          setup?.call() ??
          setupJson(botId, botId == 'default' ? 'Hermes' : 'Scout'),
      'GET /tasks': (_) => [taskJson(botId: botId, name: 'Release watch')],
      'GET /activity': (_) => {
        'running': <Object?>[],
        'upNext': <Object?>[],
        'recent': <Object?>[],
        'webhookRuns': <Object?>[],
      },
      for (final e in extra.entries) e.key: (o) => e.value(o),
    });
    router = testRouter('/', {
      '/': (_) => const Scaffold(body: Text('chats')),
      '/bots/:id/profile': (s) =>
          BotProfileScreen(botId: s.pathParameters['id']!),
    });
    await pumpChatsApp(tester, overrides: [companion.override], router: router);
    unawaited(router.push('/bots/$botId/profile'));
    await settleScreen(tester);
    return companion;
  }

  testWidgets('shows the bot, its counts, tasks, setup and tools', (
    tester,
  ) async {
    await pump(tester, 'scout');

    expect(find.text('Scout'), findsWidgets);
    expect(find.text('7'), findsOneWidget); // memories
    expect(find.text('Release watch'), findsOneWidget);
    expect(find.text('Same as Hermes (claude-sonnet)'), findsOneWidget);
    expect(find.text('4 on · 1 MCP'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Terminal'), 200);
    expect(find.text('Web search'), findsOneWidget);
  });

  testWidgets('a tool switch sends the new tool list', (tester) async {
    final companion = await pump(
      tester,
      'scout',
      extra: {'PATCH /bots/scout/setup': (_) => setupJson('scout', 'Scout')},
    );

    await tester.scrollUntilVisible(find.text('Terminal'), 200);
    await tester.ensureVisible(find.text('Terminal'));
    await tester.pump();
    await tester.tap(
      find.byWidgetPredicate((w) => w is DsSwitch && w.label == 'Terminal'),
    );
    await settleScreen(tester);

    final sent = FakeCompanion.body(
      companion.sent('PATCH /bots/scout/setup').single,
    );
    expect(sent['toolsets'], containsAll(['web', 'memory', 'terminal']));
  });

  testWidgets('Model pins this bot to a model of its own', (tester) async {
    final companion = await pump(
      tester,
      'scout',
      extra: {
        'GET /models': (_) => modelsJson(),
        'PATCH /bots/scout/setup': (_) =>
            setupJson('scout', 'Scout', pinned: 'small/model'),
      },
    );
    await tester.scrollUntilVisible(
      find.text('Same as Hermes (claude-sonnet)'),
      200,
    );
    await tester.tap(find.text('Same as Hermes (claude-sonnet)'));
    await settleScreen(tester);
    expect(find.text('Model for Scout'), findsOneWidget);

    await tester.tap(find.text('small/model'));
    await settleScreen(tester);

    final sent = FakeCompanion.body(
      companion.sent('PATCH /bots/scout/setup').single,
    );
    expect(sent, {'model': 'small/model', 'modelProvider': 'openrouter'});
  });

  testWidgets('Same as Hermes puts a pinned bot back on the default', (
    tester,
  ) async {
    final companion = await pump(
      tester,
      'scout',
      setup: () => setupJson('scout', 'Scout', pinned: 'small/model'),
      extra: {
        'GET /models': (_) => modelsJson(),
        'PATCH /bots/scout/setup': (_) => setupJson('scout', 'Scout'),
      },
    );
    await tester.scrollUntilVisible(find.text('small/model'), 200);
    await tester.tap(find.text('small/model'));
    await settleScreen(tester);

    await tester.tap(find.byKey(const ValueKey('model-follow-default')));
    await settleScreen(tester);

    final sent = FakeCompanion.body(
      companion.sent('PATCH /bots/scout/setup').single,
    );
    expect(sent, {'model': ''});
  });

  testWidgets('Library, Usage and Webhooks open for this bot', (tester) async {
    final companion = await pump(
      tester,
      'scout',
      extra: {
        'GET /usage': (_) => {
          'days': 30,
          'totals': {
            'inputTokens': 40000,
            'outputTokens': 2000,
            'cacheReadTokens': 0,
            'reasoningTokens': 0,
            'costUsd': 0.12,
            'actualCostUsd': 0,
            'chats': 3,
            'modelCalls': 9,
          },
          'daily': <Object?>[],
          'bots': <Object?>[],
          'models': <Object?>[],
          'unpricedTokens': 0,
        },
      },
    );

    await tester.scrollUntilVisible(
      find.byKey(const ValueKey('bot-webhooks')),
      200,
    );
    expect(companion.sent('GET /usage').single.queryParameters, {
      'days': 30,
      'bot': 'scout',
    });
    expect(find.text(r'30 days: 42K tokens · $0.12'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('bot-library')));
    await settleScreen(tester);
    expect(landedAt('/library?bot=scout'), findsOneWidget);
    router.pop();
    await settleScreen(tester);
    await tester.tap(find.byKey(const ValueKey('bot-usage')));
    await settleScreen(tester);
    expect(landedAt('/usage?bot=scout'), findsOneWidget);
    router.pop();
    await settleScreen(tester);
    await tester.tap(find.byKey(const ValueKey('bot-webhooks')));
    await settleScreen(tester);
    expect(landedAt('/settings/webhooks?bot=scout'), findsOneWidget);
  });

  testWidgets('delete asks first, then deletes and goes home', (tester) async {
    final companion = await pump(
      tester,
      'scout',
      extra: {'DELETE /bots/scout': (_) => null},
    );

    await tester.scrollUntilVisible(
      find.byKey(const ValueKey('bot-delete')),
      200,
    );
    await tester.ensureVisible(find.byKey(const ValueKey('bot-delete')));
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('bot-delete')));
    await settleScreen(tester);
    expect(find.text('Delete Scout?'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await settleScreen(tester);
    expect(companion.sent('DELETE /bots/scout'), isEmpty);

    await tester.tap(find.byKey(const ValueKey('bot-delete')));
    await settleScreen(tester);
    await tester.tap(find.byKey(const ValueKey('bot-delete-confirm')));
    await settleScreen(tester);
    expect(companion.sent('DELETE /bots/scout'), hasLength(1));
    expect(find.text('chats'), findsOneWidget);
  });

  testWidgets('a hidden bot is still reachable and can be shown again', (
    tester,
  ) async {
    final companion = await pump(
      tester,
      'scout',
      extra: {
        'GET /bots': (_) => [
          botJson(id: 'default', name: 'Hermes'),
          {...botJson(id: 'scout', name: 'Scout'), 'hidden': true},
        ],
        'PATCH /bots/scout': (_) => botJson(id: 'scout', name: 'Scout'),
      },
    );
    expect(find.text('Scout'), findsWidgets);
    await tester.scrollUntilVisible(find.text('Show in Chats'), 200);
    await tester.ensureVisible(find.text('Show in Chats'));
    await tester.pump();
    await tester.tap(find.text('Show in Chats'));
    await settleScreen(tester);

    final sent = FakeCompanion.body(companion.sent('PATCH /bots/scout').single);
    expect(sent, {'hidden': false});
    expect(find.text('Back in Chats'), findsOneWidget);
  });

  testWidgets('the main bot cannot be hidden or deleted', (tester) async {
    await pump(tester, 'default');

    await tester.scrollUntilVisible(
      find.text("The main bot can't be hidden or deleted."),
      200,
    );
    expect(find.byKey(const ValueKey('bot-delete')), findsNothing);
    expect(find.byKey(const ValueKey('bot-hide')), findsNothing);
    expect(find.byKey(const ValueKey('bot-duplicate')), findsOneWidget);
  });

  testWidgets('Edit renames the bot', (tester) async {
    final companion = await pump(
      tester,
      'scout',
      extra: {'PATCH /bots/scout': (_) => botJson(id: 'scout', name: 'Sc')},
    );

    await tester.tap(find.byKey(const ValueKey('bot-edit')));
    await settleScreen(tester);
    await tester.enterText(find.byKey(const ValueKey('edit-bot-name')), 'Sc');
    await tester.tap(find.byKey(const ValueKey('edit-bot-save')));
    await settleScreen(tester);

    final sent = FakeCompanion.body(companion.sent('PATCH /bots/scout').single);
    expect(sent['displayName'], 'Sc');
    // What it does was left as it was: not sent.
    expect(companion.sent('PATCH /bots/scout/setup'), isEmpty);
  });

  testWidgets('the profile shows what the bot does, and Edit changes it', (
    tester,
  ) async {
    final companion = await pump(
      tester,
      'scout',
      extra: {
        'PATCH /bots/scout': (_) => botJson(id: 'scout', name: 'Scout'),
        'PATCH /bots/scout/setup': (_) => setupJson('scout', 'Scout'),
      },
    );
    expect(find.text('Tracks competitors.'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('bot-edit')));
    await settleScreen(tester);
    await tester.enterText(
      find.byKey(const ValueKey('edit-bot-what')),
      'Tracks competitors and their releases.',
    );
    await tester.tap(find.byKey(const ValueKey('edit-bot-save')));
    await settleScreen(tester);

    final sent = FakeCompanion.body(
      companion.sent('PATCH /bots/scout/setup').single,
    );
    expect(sent, {'description': 'Tracks competitors and their releases.'});
  });

  testWidgets('a load error shows Try again', (tester) async {
    await pump(
      tester,
      'scout',
      setup: () => refusal('profile is broken', status: 500),
    );

    expect(find.text('Try again'), findsOneWidget);
  });

  testWidgets('memories: edit sends the new text, Forget asks first', (
    tester,
  ) async {
    final companion = FakeCompanion({
      'GET /bots/scout/memories': (_) => [
        {
          'id': 'm1',
          'about': 'user',
          'title': 'Prefers short answers',
          'body': 'Prefers short answers',
          'updatedAt': null,
        },
      ],
      'PUT /bots/scout/memories': (_) => null,
      'DELETE /bots/scout/memories': (_) => null,
    });
    await pumpChatsApp(
      tester,
      overrides: [companion.override],
      home: BotMemoriesScreen(
        bot: api.Bot.fromJson(botJson(id: 'scout', name: 'Scout')),
      ),
    );
    expect(find.text('Prefers short answers'), findsOneWidget);
    expect(find.text('ABOUT YOU'), findsOneWidget);

    await tester.tap(find.byTooltip('More'));
    await settleScreen(tester);
    await tester.tap(find.text('Edit'));
    await settleScreen(tester);
    await tester.enterText(
      find.byKey(const ValueKey('memory-text')),
      'Prefers bullet points',
    );
    await tester.tap(find.byKey(const ValueKey('memory-save')));
    await settleScreen(tester);
    final edit = FakeCompanion.body(
      companion.sent('PUT /bots/scout/memories').single,
    );
    expect(edit, {'id': 'm1', 'content': 'Prefers bullet points'});

    await tester.tap(find.byTooltip('More'));
    await settleScreen(tester);
    await tester.tap(find.text('Forget'));
    await settleScreen(tester);
    expect(find.text('Forget this?'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('memory-forget-confirm')));
    await settleScreen(tester);
    final forget = companion.sent('DELETE /bots/scout/memories').single;
    expect(forget.queryParameters.values, contains('m1'));
  });

  testWidgets('persona: the text is loaded and saved', (tester) async {
    final companion = FakeCompanion({
      'GET /bots/scout/persona': (_) => {'content': 'You are Scout.'},
      'PUT /bots/scout/persona': (o) => FakeCompanion.body(o),
    });
    final router = testRouter('/', {
      '/': (_) => const Scaffold(body: Text('profile')),
      '/persona': (_) => const BotPersonaScreen(botId: 'scout'),
    });
    await pumpChatsApp(tester, overrides: [companion.override], router: router);
    unawaited(router.push('/persona'));
    await settleScreen(tester);
    expect(find.text('You are Scout.'), findsOneWidget);

    await tester.enterText(
      find.byKey(const ValueKey('persona-text')),
      'You are Scout. Be brief.',
    );
    await settleScreen(tester);
    await tester.tap(find.byKey(const ValueKey('persona-save')));
    await settleScreen(tester);

    expect(
      FakeCompanion.body(companion.sent('PUT /bots/scout/persona').single),
      {'content': 'You are Scout. Be brief.'},
    );
    // Saved: back on the profile, with a note.
    expect(find.text('Persona saved'), findsOneWidget);
    expect(find.text('profile'), findsOneWidget);
  });
}
