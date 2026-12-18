import 'package:botbotbot/features/usage/application/usage_providers.dart';
import 'package:botbotbot/features/usage/presentation/usage_screen.dart';
import 'package:companion_api/companion_api.dart' as api;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../control/control_support.dart';

String day(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-'
    '${d.month.toString().padLeft(2, '0')}-'
    '${d.day.toString().padLeft(2, '0')}';

Map<String, Object?> totals({
  int input = 0,
  int output = 0,
  num cost = 0,
  num actual = 0,
  int chats = 0,
  int calls = 0,
}) => {
  'inputTokens': input,
  'outputTokens': output,
  'cacheReadTokens': 0,
  'reasoningTokens': 0,
  'costUsd': cost,
  'actualCostUsd': actual,
  'chats': chats,
  'modelCalls': calls,
};

Map<String, Object?> usageJson({
  int days = 30,
  Map<String, Object?>? total,
  List<Map<String, Object?>> daily = const [],
  List<Map<String, Object?>>? perBot,
  List<Map<String, Object?>> models = const [],
  int unpriced = 0,
}) => {
  'days': days,
  'totals': total ?? totals(),
  'daily': daily,
  'bots':
      perBot ??
      [
        {'botId': 'default', 'available': true, 'totals': totals()},
      ],
  'models': models,
  'unpricedTokens': unpriced,
};

void main() {
  final today = DateTime.now();
  late FakeCompanion companion;
  late Map<String, Object?> answer;

  setUp(() {
    answer = usageJson(
      total: totals(
        input: 1200000,
        output: 34000,
        cost: 3.4,
        chats: 12,
        calls: 85,
      ),
      daily: [
        {
          'day': day(today),
          'inputTokens': 900000,
          'outputTokens': 20000,
          'costUsd': 2.5,
          'chats': 8,
          'modelCalls': 60,
        },
        {
          'day': day(today.subtract(const Duration(days: 2))),
          'inputTokens': 300000,
          'outputTokens': 14000,
          'costUsd': 0.9,
          'chats': 4,
          'modelCalls': 25,
        },
      ],
      perBot: [
        {
          'botId': 'default',
          'available': true,
          'totals': totals(input: 1000000, output: 30000, cost: 3.0),
        },
        {
          'botId': 'scout',
          'available': true,
          'totals': totals(input: 200000, output: 4000, cost: 0.4),
        },
      ],
      models: [
        {
          'model': 'qwen3-coder',
          'provider': 'openrouter',
          'botIds': ['default', 'scout'],
          'inputTokens': 1100000,
          'outputTokens': 30000,
          'costUsd': 3.4,
          'actualCostUsd': 0,
          'chats': 10,
          'modelCalls': 80,
          'priced': true,
        },
        {
          'model': 'local-llama',
          'provider': 'custom',
          'botIds': ['scout'],
          'inputTokens': 100000,
          'outputTokens': 4000,
          'costUsd': 0,
          'actualCostUsd': 0,
          'chats': 2,
          'modelCalls': 5,
          'priced': false,
        },
      ],
      unpriced: 104000,
    );
    companion = FakeCompanion({
      'GET /bots': (_) => bots,
      'GET /usage': (o) => {...answer, 'days': o.queryParameters['days']},
    });
  });

  Future<void> pump(WidgetTester tester, {String? botId}) =>
      pumpControl(tester, UsageScreen(botId: botId), companion: companion);

  testWidgets('totals, the estimate note, per bot and per model', (
    tester,
  ) async {
    await pump(tester);

    expect(companion.callsTo('GET /usage').single.query, {'days': 30});
    expect(find.text('1.2M'), findsOneWidget);
    expect(find.text('34K'), findsOneWidget);
    expect(find.text(r'$3.40'), findsOneWidget);
    expect(find.text('12'), findsOneWidget);
    expect(find.text('85'), findsOneWidget);
    final note = tester
        .widget<Text>(find.byKey(const ValueKey('usage-estimate')))
        .data!;
    expect(note, contains('estimate'));
    expect(
      note,
      contains(r'104K tokens were on models Hermes has no price for'),
    );

    await tester.scrollUntilVisible(
      find.byKey(const ValueKey('usage-model-local-llama')),
      200,
      scrollable: find.byWidgetPredicate(
        (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
      ),
    );
    expect(find.text(r'1.03M tokens · $3.00'), findsOneWidget);
    expect(find.text(r'204K tokens · $0.40'), findsOneWidget);
    expect(find.text(r'1.13M tokens · $3.40'), findsOneWidget);
    expect(find.text('104K tokens · no price'), findsOneWidget);
  });

  testWidgets('the daily chart has a bar per day; a tap shows its numbers', (
    tester,
  ) async {
    await pump(tester);

    expect(find.byKey(const ValueKey('usage-chart')), findsOneWidget);
    expect(find.byKey(const ValueKey('usage-bar-30')), findsOneWidget);
    expect(find.byKey(const ValueKey('usage-bar-31')), findsNothing);
    expect(
      find.text('Tokens per day. Tap a bar for its numbers.'),
      findsOneWidget,
    );

    await tester.tap(find.byKey(const ValueKey('usage-bar-30')));
    await tester.pump();
    expect(
      tester
          .widget<Text>(find.byKey(const ValueKey('usage-chart-selected')))
          .data,
      endsWith(r': 920K tokens, $2.50'),
    );
    expect(
      find.bySemanticsLabel(RegExp(r': 314K tokens, \$0\.90$')),
      findsOneWidget,
    );
  });

  testWidgets('a period and a bot ask again; one bot has no per-bot list', (
    tester,
  ) async {
    await pump(tester);

    await tester.tap(find.text('24 hours'));
    await tester.pumpAndSettle();
    expect(companion.callsTo('GET /usage').last.query, {'days': 1});
    expect(find.byKey(const ValueKey('usage-chart')), findsNothing);

    await tester.tap(find.byKey(const ValueKey('bot-scout')));
    await tester.pumpAndSettle();
    expect(companion.callsTo('GET /usage').last.query, {
      'days': 1,
      'bot': 'scout',
    });
    expect(find.byKey(const ValueKey('usage-bot-default')), findsNothing);
  });

  testWidgets('a bot that could not be read is named', (tester) async {
    answer = usageJson(
      total: totals(input: 10, output: 5, calls: 1),
      perBot: [
        {'botId': 'default', 'available': true, 'totals': totals()},
        {'botId': 'scout', 'available': false, 'totals': totals()},
      ],
    );
    await pump(tester);

    expect(find.byKey(const ValueKey('usage-missing')), findsOneWidget);
    expect(find.textContaining('read usage for Scout'), findsOneWidget);
  });

  testWidgets('no usage says so', (tester) async {
    answer = usageJson();
    await pump(tester, botId: 'scout');

    expect(find.text('No usage in this period'), findsOneWidget);
    expect(companion.callsTo('GET /usage').single.query['bot'], 'scout');
  });

  test('bars fill days with no use, oldest first', () {
    final bars = usageBars(
      [
        api.UsageDay.fromJson({
          'day': '2026-12-17',
          'inputTokens': 10,
          'outputTokens': 5,
          'costUsd': 0.01,
          'chats': 1,
          'modelCalls': 1,
        }),
        api.UsageDay.fromJson({
          'day': '2026-11-01',
          'inputTokens': 99,
          'outputTokens': 0,
          'costUsd': 0,
          'chats': 1,
          'modelCalls': 1,
        }),
      ],
      3,
      DateTime(2026, 12, 18, 15),
    );
    expect(
      [for (final b in bars) b.day],
      [DateTime(2026, 12, 16), DateTime(2026, 12, 17), DateTime(2026, 12, 18)],
    );
    expect([for (final b in bars) b.tokens], [0, 15, 0]);
    expect(bars[1].cost, 0.01);
  });
}
