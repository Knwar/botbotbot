import 'package:companion_api/companion_api.dart' as api;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/remote/management.dart';

/// Whose usage (one bot, or every bot when null) over how many days.
typedef UsageQuery = ({String? botId, int days});

/// Tokens, cost, chats and model calls from Hermes's own accounting
/// (`GET /usage`): totals, per day, per bot and per model.
final usageProvider = FutureProvider.autoDispose.family<api.Usage, UsageQuery>(
  (ref, q) => manage(
    () => ref.watch(apiClientProvider).getUsage(days: q.days, bot: q.botId),
  ),
);

/// One bar of the daily chart: a day and its tokens and cost (zero on a day
/// with no use).
typedef UsageBar = ({DateTime day, int tokens, num cost});

/// [days] bars ending [today], oldest first, from Hermes's per-day rows
/// (which skip days with no use). Rows for days outside the window are
/// left out.
List<UsageBar> usageBars(List<api.UsageDay> daily, int days, DateTime today) {
  String key(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-'
      '${d.month.toString().padLeft(2, '0')}-'
      '${d.day.toString().padLeft(2, '0')}';
  final byDay = {for (final d in daily) d.day: d};
  final end = DateTime(today.year, today.month, today.day);
  return [
    for (var i = days - 1; i >= 0; i--)
      if (DateTime(end.year, end.month, end.day - i) case final day)
        (
          day: day,
          tokens:
              (byDay[key(day)]?.inputTokens ?? 0) +
              (byDay[key(day)]?.outputTokens ?? 0),
          cost: byDay[key(day)]?.costUsd ?? 0,
        ),
  ];
}
