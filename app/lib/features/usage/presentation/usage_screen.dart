import 'package:companion_api/companion_api.dart' as api;
import 'package:design_system/design_system.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../l10n/gen/app_localizations.dart';
import '../../bots/application/bots_providers.dart';
import '../../integrations/presentation/integrations_widgets.dart';
import '../../shared/error_state_view.dart';
import '../application/usage_providers.dart';

/// A token count, short: 950, 12K, 3.4M.
String usageTokens(BuildContext context, int n) =>
    NumberFormat.compact(locale: Localizations.localeOf(context).toString())
        .format(n);

/// A cost in US dollars: cents above a cent, four decimals below.
String usageCost(BuildContext context, num usd) => NumberFormat.simpleCurrency(
  locale: Localizations.localeOf(context).toString(),
  name: 'USD',
  decimalDigits: usd == 0 || usd >= 0.01 ? 2 : 4,
).format(usd);

/// Usage and cost: what the bots spent over the last 24 hours, 7 or 30
/// days, per day, per bot and per model, from Hermes's own estimate.
class UsageScreen extends ConsumerStatefulWidget {
  const UsageScreen({super.key, this.botId});

  final String? botId;

  @override
  ConsumerState<UsageScreen> createState() => _UsageScreenState();
}

class _UsageScreenState extends ConsumerState<UsageScreen> {
  late String? _bot = widget.botId;
  var _days = 30;

  UsageQuery get _query => (botId: _bot, days: _days);

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final bots = ref.watch(allBotsProvider).value ?? const <api.Bot>[];
    final usage = ref.watch(usageProvider(_query));
    return Scaffold(
      appBar: AppBar(title: Text(l10n.usageTitle)),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          BotSelector(
            bots: bots,
            selected: _bot,
            onChanged: (b) => setState(() => _bot = b),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: DsSegmented<int>(
              key: const ValueKey('usage-days'),
              segments: [
                DsSegment(1, l10n.usageDay),
                DsSegment(7, l10n.usageDays(7)),
                DsSegment(30, l10n.usageDays(30)),
              ],
              selected: _days,
              onChanged: (d) => setState(() => _days = d),
            ),
          ),
          Expanded(
            child: usage.when(
              loading: () => DsStateView.loading(title: l10n.usageLoading),
              error: (e, _) => ErrorStateView(
                error: e,
                onRetry: () => ref.invalidate(usageProvider(_query)),
              ),
              data: (u) => RefreshIndicator(
                onRefresh: () => ref.refresh(usageProvider(_query).future),
                child: _UsageBody(
                  usage: u,
                  bots: {for (final b in bots) b.id: b},
                  allBots: _bot == null,
                  onBot: (b) => setState(() => _bot = b),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _UsageBody extends StatelessWidget {
  const _UsageBody({
    required this.usage,
    required this.bots,
    required this.allBots,
    required this.onBot,
  });

  final api.Usage usage;
  final Map<String, api.Bot> bots;
  final bool allBots;
  final ValueChanged<String> onBot;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final p = DsPalette.of(context);
    final t = usage.totals;
    final missing = [
      for (final b in usage.bots)
        if (!b.available) bots[b.botId]?.displayName ?? b.botId,
    ];
    final empty = t.inputTokens + t.outputTokens == 0 && t.modelCalls == 0;
    String name(String id) => bots[id]?.displayName ?? id;
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 4, 16, DsSpacing.l),
      children: [
        Row(
          spacing: 8,
          children: [
            Expanded(
              child: DsStatTile(
                key: const ValueKey('usage-in'),
                value: usageTokens(context, t.inputTokens),
                label: l10n.usageTokensIn,
              ),
            ),
            Expanded(
              child: DsStatTile(
                key: const ValueKey('usage-out'),
                value: usageTokens(context, t.outputTokens),
                label: l10n.usageTokensOut,
              ),
            ),
            Expanded(
              child: DsStatTile(
                key: const ValueKey('usage-cost'),
                value: usageCost(context, t.costUsd),
                label: l10n.usageEstCost,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Row(
          spacing: 8,
          children: [
            Expanded(
              child: DsStatTile(
                key: const ValueKey('usage-chats'),
                value: '${t.chats}',
                label: l10n.usageChats,
              ),
            ),
            Expanded(
              child: DsStatTile(
                key: const ValueKey('usage-calls'),
                value: '${t.modelCalls}',
                label: l10n.usageModelCalls,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Text(
          key: const ValueKey('usage-estimate'),
          [
            l10n.usageEstimateNote,
            if (usage.unpricedTokens > 0)
              l10n.usageUnpricedNote(
                usageTokens(context, usage.unpricedTokens),
              ),
            if (t.actualCostUsd > 0)
              l10n.usageActualNote(usageCost(context, t.actualCostUsd)),
          ].join(' '),
          style: TextStyle(fontSize: 12, color: p.textMuted),
        ),
        if (missing.isNotEmpty) ...[
          const SizedBox(height: 12),
          DsCard(
            key: const ValueKey('usage-missing'),
            tone: DsTone.warn,
            child: Text(l10n.usageBotsMissing(missing.join(', '))),
          ),
        ],
        if (empty)
          Padding(
            padding: const EdgeInsets.only(top: 32),
            child: DsStateView(
              icon: Icons.insights_outlined,
              title: l10n.usageEmptyTitle,
              message: l10n.usageEmptyMessage,
            ),
          )
        else ...[
          if (usage.days > 1) ...[
            DsSectionLabel(l10n.usagePerDay),
            // A rolling window of N days touches N + 1 calendar days.
            UsageChart(
              bars: usageBars(usage.daily, usage.days + 1, DateTime.now()),
            ),
          ],
          if (allBots && usage.bots.length > 1) ...[
            DsSectionLabel(l10n.usagePerBot),
            for (final (i, b) in usage.bots.indexed)
              DsNavRow(
                key: ValueKey('usage-bot-${b.botId}'),
                label: name(b.botId),
                value: b.available
                    ? l10n.usageTokensCost(
                        usageTokens(
                          context,
                          b.totals.inputTokens + b.totals.outputTokens,
                        ),
                        usageCost(context, b.totals.costUsd),
                      )
                    : l10n.usageUnavailable,
                divider: i < usage.bots.length - 1,
                onTap: () => onBot(b.botId),
              ),
          ],
          if (usage.models.isNotEmpty) ...[
            DsSectionLabel(l10n.usagePerModel),
            for (final (i, m) in usage.models.indexed)
              DsNavRow(
                key: ValueKey('usage-model-${m.model}'),
                label: m.model,
                monoLabel: true,
                value: l10n.usageTokensCost(
                  usageTokens(context, m.inputTokens + m.outputTokens),
                  m.priced ? usageCost(context, m.costUsd) : l10n.usageNoPrice,
                ),
                valueColor: m.priced ? null : p.warn,
                divider: i < usage.models.length - 1,
              ),
          ],
        ],
      ],
    );
  }
}

/// A bar per day of tokens used, in the accent colour; tapping a bar shows
/// its day, tokens and cost above the chart.
class UsageChart extends StatefulWidget {
  const UsageChart({super.key, required this.bars});

  final List<UsageBar> bars;

  @override
  State<UsageChart> createState() => _UsageChartState();
}

class _UsageChartState extends State<UsageChart> {
  int? _selected;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final p = DsPalette.of(context);
    final bars = widget.bars;
    final top = bars.fold<int>(0, (m, b) => b.tokens > m ? b.tokens : m);
    final locale = Localizations.localeOf(context).toString();
    String dayLabel(DateTime d) => DateFormat.MMMd(locale).format(d);
    String describe(UsageBar b) => l10n.usageBarLabel(
      dayLabel(b.day),
      usageTokens(context, b.tokens),
      usageCost(context, b.cost),
    );
    final shown = _selected == null || _selected! >= bars.length
        ? null
        : bars[_selected!];
    return DsCard(
      key: const ValueKey('usage-chart'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            key: const ValueKey('usage-chart-selected'),
            shown == null ? l10n.usageChartHint : describe(shown),
            style: TextStyle(
              fontSize: 13,
              color: shown == null ? p.textMuted : p.text,
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 120,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                for (final (i, b) in bars.indexed)
                  Expanded(
                    child: Semantics(
                      button: true,
                      selected: _selected == i,
                      label: describe(b),
                      excludeSemantics: true,
                      child: GestureDetector(
                        key: ValueKey('usage-bar-$i'),
                        behavior: HitTestBehavior.opaque,
                        onTap: () => setState(
                          () => _selected = _selected == i ? null : i,
                        ),
                        child: Align(
                          alignment: Alignment.bottomCenter,
                          child: FractionallySizedBox(
                            heightFactor: top == 0
                                ? 0.02
                                : (b.tokens / top).clamp(0.02, 1.0),
                            widthFactor: 0.7,
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                color: _selected == null || _selected == i
                                    ? (b.tokens == 0 ? p.border : p.accent)
                                    : p.accent.withValues(alpha: 0.35),
                                borderRadius: const BorderRadius.vertical(
                                  top: Radius.circular(3),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              Text(
                dayLabel(bars.first.day),
                style: TextStyle(fontSize: 11, color: p.textMuted),
              ),
              const Spacer(),
              Text(
                dayLabel(bars.last.day),
                style: TextStyle(fontSize: 11, color: p.textMuted),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
