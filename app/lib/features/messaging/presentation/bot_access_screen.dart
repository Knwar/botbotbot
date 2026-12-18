import 'package:companion_api/companion_api.dart' as api;
import 'package:design_system/design_system.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../l10n/gen/app_localizations.dart';
import '../../settings/presentation/control_widgets.dart';
import '../../shared/error_state_view.dart';
import '../application/messaging_providers.dart';
import '../domain/platform_copy.dart';
import 'pairing_card.dart';

/// Who may message a bot on its platforms: the people waiting to be let in
/// (Approve or Deny) and the people paired with it (Revoke). Allowlists are
/// in each platform's settings.
class BotAccessScreen extends ConsumerStatefulWidget {
  const BotAccessScreen({super.key, required this.botId});

  final String botId;

  @override
  ConsumerState<BotAccessScreen> createState() => _BotAccessScreenState();
}

class _BotAccessScreenState extends ConsumerState<BotAccessScreen> {
  final _revoking = <String>{};

  Future<void> _revoke(api.PairedUser u) async {
    final l10n = AppLocalizations.of(context);
    final who = u.userName ?? u.userId;
    final sure = await confirmControlAction(
      context,
      title: l10n.messagingRevokeTitle(who),
      message: l10n.messagingRevokeMessage,
      confirmLabel: l10n.messagingRevoke,
    );
    if (!sure || !mounted) return;
    final key = '${u.platform}:${u.userId}';
    setState(() => _revoking.add(key));
    try {
      await ref
          .read(pairingActionsProvider)
          .revoke(widget.botId, u.platform, u.userId);
      if (mounted) showControlDone(context, l10n.messagingRevoked(who));
    } on Object catch (e) {
      if (mounted) showControlError(context, e);
    } finally {
      if (mounted) setState(() => _revoking.remove(key));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final p = DsPalette.of(context);
    final access = ref.watch(botAccessProvider(widget.botId));
    final known = ref
        .watch(botMessagingProvider(widget.botId))
        .value
        ?.platforms;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.messagingWhoCanMessage)),
      body: switch (access) {
        AsyncValue(:final value?) => RefreshIndicator(
          onRefresh: () => ref
              .refresh(botAccessProvider(widget.botId).future)
              .then((_) {}, onError: (_) {}),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
            children: [
              Text(
                l10n.messagingAccessIntro,
                style: TextStyle(fontSize: 14, color: p.textMuted, height: 1.4),
              ),
              DsSectionLabel(l10n.messagingAccessWaiting(value.pending.length)),
              if (value.pending.isEmpty)
                Text(
                  l10n.messagingAccessNoneWaiting,
                  style: TextStyle(fontSize: 14, color: p.textMuted),
                ),
              for (final r in value.pending)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: PairingRequestCard(request: r),
                ),
              DsSectionLabel(l10n.messagingAccessPaired(value.approved.length)),
              if (value.approved.isEmpty)
                Text(
                  l10n.messagingAccessNonePaired,
                  style: TextStyle(fontSize: 14, color: p.textMuted),
                ),
              for (final (i, u) in value.approved.indexed)
                DsNavRow(
                  key: ValueKey('paired-${u.platform}-${u.userId}'),
                  label: u.userName ?? u.userId,
                  value: platformName(u.platform, known),
                  leading: DsIconTile(
                    icon: platformIcon(u.platform),
                    tone: DsTone.neutral,
                    size: 28,
                  ),
                  divider: i < value.approved.length - 1,
                  trailing: TextButton(
                    key: ValueKey('revoke-${u.platform}-${u.userId}'),
                    style: TextButton.styleFrom(foregroundColor: p.danger),
                    onPressed: _revoking.contains('${u.platform}:${u.userId}')
                        ? null
                        : () => _revoke(u),
                    child: Text(l10n.messagingRevoke),
                  ),
                ),
            ],
          ),
        ),
        AsyncValue(:final error?) => ErrorStateView(
          error: error,
          onRetry: () => ref.invalidate(botAccessProvider(widget.botId)),
        ),
        _ => DsStateView.loading(title: l10n.messagingLoading),
      },
    );
  }
}
