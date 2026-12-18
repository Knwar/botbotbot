import 'package:companion_api/companion_api.dart' as api;
import 'package:design_system/design_system.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../data/remote/companion_gateway.dart' show RejectedError;
import '../../../l10n/gen/app_localizations.dart';
import '../../settings/presentation/control_widgets.dart';
import '../application/messaging_providers.dart';
import '../domain/platform_copy.dart';

/// Someone messaged a bot on a platform and waits to be let in (DM
/// pairing): who, where, and Approve or Deny.
class PairingRequestCard extends ConsumerStatefulWidget {
  const PairingRequestCard({super.key, required this.request, this.botName});

  final api.PairingRequest request;

  /// Said when the card is not on the bot's own screen (Needs you).
  final String? botName;

  @override
  ConsumerState<PairingRequestCard> createState() => _PairingRequestCardState();
}

class _PairingRequestCardState extends ConsumerState<PairingRequestCard> {
  var _busy = false;

  Future<void> _answer(bool approve) async {
    final l10n = AppLocalizations.of(context);
    final r = widget.request;
    final actions = ref.read(pairingActionsProvider);
    setState(() => _busy = true);
    try {
      if (approve) {
        await actions.approve(r.botId, r.platform, r.requestId);
      } else {
        await actions.deny(r.botId, r.platform, r.requestId);
      }
      if (mounted) {
        showControlDone(
          context,
          approve
              ? l10n.messagingPairingApproved(_who(r))
              : l10n.messagingPairingDenied(_who(r)),
        );
      }
    } on RejectedError catch (e) {
      if (!mounted) return;
      if (e.code == 'expired') {
        showControlDone(context, l10n.messagingPairingExpired);
      } else {
        showControlError(context, e);
      }
    } on Object catch (e) {
      if (mounted) showControlError(context, e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  static String _who(api.PairingRequest r) => r.userName ?? r.userId;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final p = DsPalette.of(context);
    final r = widget.request;
    final platform = platformName(r.platform);
    return DsCard(
      key: ValueKey('pairing-${r.requestId}'),
      tone: DsTone.warn,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              DsIconTile(
                icon: platformIcon(r.platform),
                tone: DsTone.warn,
                size: 32,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  widget.botName == null
                      ? l10n.messagingPairingAsks(_who(r), platform)
                      : l10n.messagingPairingAsksBot(
                          _who(r),
                          widget.botName!,
                          platform,
                        ),
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            l10n.messagingPairingDetail(r.userId),
            style: TextStyle(fontSize: 13, color: p.textMuted),
          ),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            spacing: 8,
            children: [
              OutlinedButton(
                key: ValueKey('pairing-deny-${r.requestId}'),
                onPressed: _busy ? null : () => _answer(false),
                child: Text(l10n.messagingPairingDeny),
              ),
              FilledButton(
                key: ValueKey('pairing-approve-${r.requestId}'),
                onPressed: _busy ? null : () => _answer(true),
                child: Text(l10n.messagingPairingApprove),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
