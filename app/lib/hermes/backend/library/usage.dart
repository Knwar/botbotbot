import '../../hermes_errors.dart';
import '../hermes_backend.dart';
import '../integrations/hermes_json.dart';

/// Usage and cost, from Hermes's own counts (`/api/analytics/usage` and
/// `/api/analytics/models`, per profile), one call pair per bot, summed
/// here. Hermes calls them a local estimate: the daily and total numbers
/// count main-agent turns only, and cost is Hermes's price estimate, 0 for
/// models it has no price for (local ones among them). The answer says which
/// models have no price, so the app never shows a missing price as free.

typedef _Totals = ({
  int inputTokens,
  int outputTokens,
  int cacheReadTokens,
  int reasoningTokens,
  double costUsd,
  double actualCostUsd,
  int chats,
  int modelCalls,
});

const _Totals _zero = (
  inputTokens: 0,
  outputTokens: 0,
  cacheReadTokens: 0,
  reasoningTokens: 0,
  costUsd: 0,
  actualCostUsd: 0,
  chats: 0,
  modelCalls: 0,
);

int _n(Object? x) => intOf(x) ?? 0;
double _d(Object? x) => (numOf(x) ?? 0).toDouble();

/// Rounds a dollar amount to a hundredth of a cent (sums drift).
double _usd(double x) => (x * 10000).round() / 10000;

_Totals _totalsOf(Obj t) => (
  inputTokens: _n(t['total_input']),
  outputTokens: _n(t['total_output']),
  cacheReadTokens: _n(t['total_cache_read']),
  reasoningTokens: _n(t['total_reasoning']),
  costUsd: _d(t['total_estimated_cost']),
  actualCostUsd: _d(t['total_actual_cost']),
  chats: _n(t['total_sessions']),
  modelCalls: _n(t['total_api_calls']),
);

_Totals _add(_Totals a, _Totals b) => (
  inputTokens: a.inputTokens + b.inputTokens,
  outputTokens: a.outputTokens + b.outputTokens,
  cacheReadTokens: a.cacheReadTokens + b.cacheReadTokens,
  reasoningTokens: a.reasoningTokens + b.reasoningTokens,
  costUsd: a.costUsd + b.costUsd,
  actualCostUsd: a.actualCostUsd + b.actualCostUsd,
  chats: a.chats + b.chats,
  modelCalls: a.modelCalls + b.modelCalls,
);

Map<String, Object?> _json(_Totals t) => {
  'inputTokens': t.inputTokens,
  'outputTokens': t.outputTokens,
  'cacheReadTokens': t.cacheReadTokens,
  'reasoningTokens': t.reasoningTokens,
  'costUsd': _usd(t.costUsd),
  'actualCostUsd': _usd(t.actualCostUsd),
  'chats': t.chats,
  'modelCalls': t.modelCalls,
};

/// `GET /usage?days=&bot=`.
Future<HermesResponse> getUsage(HermesContext ctx, HermesRequest req) async {
  final asked = req.queryParam('bot');
  final days = (int.tryParse(req.queryParam('days') ?? '') ?? 30).clamp(1, 365);
  final bots = asked == null
      ? await botIds(ctx)
      : [(await requireBot(ctx, asked)).id];
  final per = await Future.wait([
    for (final bot in bots)
      () async {
        try {
          final r = await Future.wait([
            ctx.rest.get(
              '/api/analytics/usage',
              bot: bot,
              query: {'days': days},
            ),
            ctx.rest.get(
              '/api/analytics/models',
              bot: bot,
              query: {'days': days},
            ),
          ]);
          return (bot: bot, usage: obj(r[0]), models: obj(r[1]));
        } on HermesException {
          // One bot's analytics failing leaves the others.
          return (bot: bot, usage: null, models: null);
        }
      }(),
  ]);

  var totals = _zero;
  final daily = <String, Map<String, Object?>>{};
  final models = <String, Map<String, Object?>>{};
  final botRows = <Map<String, Object?>>[];
  for (final (:bot, :usage, models: m) in per) {
    if (usage == null) {
      botRows.add({'botId': bot, 'available': false, 'totals': _json(_zero)});
      continue;
    }
    final t = _totalsOf(obj(usage['totals']));
    totals = _add(totals, t);
    botRows.add({'botId': bot, 'available': true, 'totals': _json(t)});
    for (final row in arr(usage['daily']).map(obj)) {
      final day = str(row['day']);
      if (day == null) continue;
      final held = daily.putIfAbsent(
        day,
        () => {
          'day': day,
          'inputTokens': 0,
          'outputTokens': 0,
          'costUsd': 0.0,
          'chats': 0,
          'modelCalls': 0,
        },
      );
      held['inputTokens'] =
          (held['inputTokens']! as int) + _n(row['input_tokens']);
      held['outputTokens'] =
          (held['outputTokens']! as int) + _n(row['output_tokens']);
      held['costUsd'] =
          (held['costUsd']! as double) + _d(row['estimated_cost']);
      held['chats'] = (held['chats']! as int) + _n(row['sessions']);
      held['modelCalls'] = (held['modelCalls']! as int) + _n(row['api_calls']);
    }
    for (final row in arr(obj(m)['models']).map(obj)) {
      final model = str(row['model']) ?? '';
      if (model.isEmpty) continue;
      final provider = str(row['provider']) ?? '';
      final held = models.putIfAbsent(
        '$provider\u0000$model',
        () => {
          'model': model,
          'provider': provider,
          'botIds': <String>[],
          'inputTokens': 0,
          'outputTokens': 0,
          'costUsd': 0.0,
          'actualCostUsd': 0.0,
          'chats': 0,
          'modelCalls': 0,
        },
      );
      final ids = held['botIds']! as List<String>;
      if (!ids.contains(bot)) ids.add(bot);
      held['inputTokens'] =
          (held['inputTokens']! as int) + _n(row['input_tokens']);
      held['outputTokens'] =
          (held['outputTokens']! as int) + _n(row['output_tokens']);
      held['costUsd'] =
          (held['costUsd']! as double) + _d(row['estimated_cost']);
      held['actualCostUsd'] =
          (held['actualCostUsd']! as double) + _d(row['actual_cost']);
      held['chats'] = (held['chats']! as int) + _n(row['sessions']);
      held['modelCalls'] = (held['modelCalls']! as int) + _n(row['api_calls']);
    }
  }
  int tokens(Map<String, Object?> r) =>
      (r['inputTokens']! as int) + (r['outputTokens']! as int);
  final modelRows = [
    for (final r in models.values)
      {
        ...r,
        'costUsd': _usd(r['costUsd']! as double),
        'actualCostUsd': _usd(r['actualCostUsd']! as double),
        'priced':
            (r['costUsd']! as double) > 0 ||
            (r['actualCostUsd']! as double) > 0,
      },
  ]..sort((a, b) => tokens(b) - tokens(a));
  final unpriced = [
    for (final r in modelRows)
      if (r['priced'] != true && tokens(r) > 0) tokens(r),
  ];
  return HermesResponse.json({
    'days': days,
    'totals': _json(totals),
    'daily': [
      for (final d
          in daily.values.toList()..sort(
            (a, b) => (a['day']! as String).compareTo(b['day']! as String),
          ))
        {...d, 'costUsd': _usd(d['costUsd']! as double)},
    ],
    'bots': botRows,
    'models': modelRows,
    'unpricedTokens': unpriced.fold<int>(0, (s, n) => s + n),
  });
}
