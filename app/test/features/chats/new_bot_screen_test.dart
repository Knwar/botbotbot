import 'package:botbotbot/features/bots/application/bot_profile_providers.dart';
import 'package:botbotbot/features/bots/presentation/new_bot_screen.dart';
import 'package:design_system/design_system.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../control/control_support.dart' show machineJson;
import 'chats_test_support.dart';

void main() {
  test('the ID is made from the name and fits the server pattern', () {
    expect(botIdFromName('Market Scout'), 'market-scout');
    expect(botIdFromName('  Ünïcode & Co!! '), 'n-code-co');
    expect(botIdPattern.hasMatch('market-scout'), isTrue);
    expect(botIdPattern.hasMatch('-bad'), isFalse);
    expect(botIdPattern.hasMatch('a' * 65), isFalse);
  });

  Future<FakeCompanion> pump(
    WidgetTester tester, {
    required Object? Function() create,
  }) async {
    final companion = FakeCompanion({
      'GET /bots': (_) => [botJson(id: 'default', name: 'Hermes')],
      'POST /bots': (_) => create(),
      'GET /models': (_) => modelsJson(),
      'GET /machine': (_) => machineJson(),
    });
    await pumpChatsApp(
      tester,
      overrides: [companion.override],
      router: testRouter('/bots/new', {
        '/bots/new': (_) => const NewBotScreen(),
      }),
    );
    return companion;
  }

  Finder field(String key) => find.byKey(ValueKey(key));

  testWidgets('the ID follows the name and bad IDs are explained', (
    tester,
  ) async {
    await pump(tester, create: () => botJson());

    await tester.enterText(field('new-bot-name'), 'Market Scout');
    await settleScreen(tester);
    expect(
      tester.widget<TextField>(field('new-bot-id')).controller!.text,
      'market-scout',
    );

    await tester.enterText(field('new-bot-id'), '-nope');
    await settleScreen(tester);
    expect(find.textContaining('Start with a letter or digit'), findsOneWidget);

    await tester.enterText(field('new-bot-id'), 'default');
    await settleScreen(tester);
    expect(find.text('That ID belongs to the main bot.'), findsOneWidget);
  });

  testWidgets('Create sends the bot, shows progress, then opens its chat', (
    tester,
  ) async {
    final slow = await pump(
      tester,
      create: () => botJson(id: 'market-scout', name: 'Market Scout'),
    );

    await tester.enterText(field('new-bot-name'), 'Market Scout');
    await tester.enterText(field('new-bot-role'), 'Research analyst');
    await settleScreen(tester);
    await tester.tap(field('new-bot-create'));
    await tester.pump();
    expect(
      find.text('Setting up Market Scout. This takes a few seconds.'),
      findsOneWidget,
    );
    await settleScreen(tester);

    final sent = FakeCompanion.body(slow.sent('POST /bots').single);
    expect(sent['id'], 'market-scout');
    expect(sent['displayName'], 'Market Scout');
    expect(sent['role'], 'Research analyst');
    expect(sent['toolsets'], ['web', 'browser', 'memory']);
    expect(sent.containsKey('model'), isFalse);
    expect(sent['avatarSeed'], matches(RegExp(r'^[0-9a-f]{12}$')));
    expect(sent.containsKey('avatar'), isFalse);
    expect(landedAt('/bots/market-scout'), findsOneWidget);
  });

  testWidgets('Shuffle draws another picture, and that one is sent', (
    tester,
  ) async {
    final companion = await pump(
      tester,
      create: () => botJson(id: 'scout', name: 'Scout'),
    );
    String seed() =>
        tester.widget<GeneratedAvatar>(find.byType(GeneratedAvatar)).seed;
    final first = seed();
    await tester.tap(find.byKey(const ValueKey('look-shuffle')));
    await settleScreen(tester);
    final second = seed();
    expect(second, isNot(first));

    await tester.enterText(field('new-bot-name'), 'Scout');
    await settleScreen(tester);
    await tester.tap(field('new-bot-create'));
    await settleScreen(tester);
    expect(
      FakeCompanion.body(companion.sent('POST /bots').single)['avatarSeed'],
      second,
    );
  });

  testWidgets('a picked model is sent with the new bot', (tester) async {
    final companion = await pump(
      tester,
      create: () => botJson(id: 'scout', name: 'Scout'),
    );
    await tester.enterText(field('new-bot-name'), 'Scout');
    await settleScreen(tester);
    expect(find.text('Same as Hermes (claude-sonnet)'), findsOneWidget);

    await tester.ensureVisible(field('new-bot-model'));
    await tester.tap(field('new-bot-model'));
    await settleScreen(tester);
    await tester.tap(find.text('big/model'));
    await settleScreen(tester);
    expect(find.text('big/model'), findsOneWidget);

    await tester.tap(field('new-bot-create'));
    await settleScreen(tester);
    final sent = FakeCompanion.body(companion.sent('POST /bots').single);
    expect(sent['model'], 'big/model');
    expect(sent['modelProvider'], 'openrouter');
  });

  testWidgets(
    'Advanced: a persona goes with a new bot, and the machine shows',
    (tester) async {
      final companion = await pump(
        tester,
        create: () => botJson(id: 'scout', name: 'Scout'),
      );
      await tester.enterText(field('new-bot-name'), 'Scout');
      final list = find
          .descendant(
            of: field('new-bot-form'),
            matching: find.byType(Scrollable),
          )
          .first;
      await tester.scrollUntilVisible(
        field('new-bot-advanced'),
        200,
        scrollable: list,
      );
      await tester.tap(field('new-bot-advanced'));
      await settleScreen(tester);
      await tester.scrollUntilVisible(
        find.text('mac-mini'),
        200,
        scrollable: list,
      );
      await tester.ensureVisible(field('new-bot-persona'));
      await tester.enterText(field('new-bot-persona'), 'You are terse.');
      await tester.tap(field('new-bot-create'));
      await settleScreen(tester);

      final sent = FakeCompanion.body(companion.sent('POST /bots').single);
      expect(sent['soul'], 'You are terse.');
    },
  );

  testWidgets('a refusal shows the server detail and keeps the form', (
    tester,
  ) async {
    await pump(
      tester,
      create: () => refusal('A bot named market-scout already exists.'),
    );

    await tester.enterText(field('new-bot-name'), 'Market Scout');
    await settleScreen(tester);
    await tester.tap(field('new-bot-create'));
    await settleScreen(tester);

    expect(
      find.text('A bot named market-scout already exists.'),
      findsOneWidget,
    );
    expect(find.byType(NewBotScreen), findsOneWidget);
  });

  testWidgets('without a name nothing is sent', (tester) async {
    final companion = await pump(tester, create: () => botJson());

    await tester.tap(field('new-bot-create'));
    await settleScreen(tester);

    expect(companion.sent('POST /bots'), isEmpty);
  });
}
