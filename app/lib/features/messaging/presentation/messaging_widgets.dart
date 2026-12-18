import 'package:companion_api/companion_api.dart' as api;
import 'package:design_system/design_system.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../data/remote/providers.dart';
import '../../../l10n/gen/app_localizations.dart';
import '../../machine/presentation/restart_gateway.dart';
import '../application/messaging_providers.dart';
import '../domain/platform_copy.dart';
import 'add_platform_sheet.dart';
import 'bot_access_screen.dart';
import 'platform_screen.dart';

/// "Restart to apply": a saved change the running gateway could not take
/// on its own. Asks, then restarts the gateway (every bot's).
class RestartToApply extends ConsumerWidget {
  const RestartToApply({super.key, required this.botId});

  final String botId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    return DsCard(
      key: const ValueKey('messaging-restart'),
      tone: DsTone.warn,
      child: Row(
        children: [
          Expanded(child: Text(l10n.messagingRestartNeeded)),
          const SizedBox(width: DsSpacing.s),
          FilledButton(
            key: const ValueKey('messaging-restart-now'),
            onPressed: () async {
              if (await confirmAndRestartGateway(context, ref)) {
                ref.read(pendingRestartProvider.notifier).clear();
                ref.invalidate(botMessagingProvider);
              }
            },
            child: Text(l10n.messagingRestartButton),
          ),
        ],
      ),
    );
  }
}

/// A platform's status as a small tag.
class PlatformStatusTag extends StatelessWidget {
  const PlatformStatusTag(this.platform, {super.key});

  final api.MessagingPlatform platform;

  @override
  Widget build(BuildContext context) {
    final s = statusOf(platform);
    return DsTag(
      statusLabel(AppLocalizations.of(context), s),
      tone: statusTone(s),
    );
  }
}

/// The platform's icon in a tinted tile.
class PlatformIcon extends StatelessWidget {
  const PlatformIcon(this.id, {super.key, this.size = 32});

  final String id;
  final double size;

  @override
  Widget build(BuildContext context) =>
      DsIconTile(icon: platformIcon(id), tone: DsTone.accent, size: size);
}

/// The Messaging section of a bot's profile: the platforms it is on, with
/// how each is doing, "Add a platform", and who may message it.
class MessagingSection extends ConsumerWidget {
  const MessagingSection({super.key, required this.botId});

  final String botId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final p = DsPalette.of(context);
    // A Hermes without messaging (or not signed in to): say so, ask nothing.
    final off = ref.watch(hermesFeatureOffProvider('messaging'));
    if (off != null) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          DsSectionLabel(l10n.messagingSection),
          Padding(
            key: const ValueKey('messaging-unavailable'),
            padding: const EdgeInsets.fromLTRB(4, 0, 4, 4),
            child: Text(
              off.isEmpty
                  ? l10n.hermesFeatureOffShort
                  : l10n.hermesUnavailableHere(off),
              style: TextStyle(fontSize: 13, height: 1.45, color: p.warn),
            ),
          ),
        ],
      );
    }
    final messaging = ref.watch(botMessagingProvider(botId));
    final pending = ref.watch(pendingRestartProvider);
    final asking =
        ref
            .watch(pairingRequestsProvider)
            .value
            ?.where((r) => r.botId == botId)
            .length ??
        0;
    final m = messaging.value;
    final connected = [...?m?.platforms.where(isConnected)];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        DsSectionLabel(l10n.messagingSection),
        if (messaging.hasError && m == null)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    l10n.messagingLoadFailed,
                    style: TextStyle(fontSize: 14, color: p.textMuted),
                  ),
                ),
                TextButton(
                  onPressed: () => ref.invalidate(botMessagingProvider(botId)),
                  child: Text(l10n.messagingRetry),
                ),
              ],
            ),
          )
        else if (m == null)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 12),
            child: DsProgressBar(),
          )
        else ...[
          if (restartPending(pending, botId, m))
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: RestartToApply(botId: botId),
            ),
          if (connected.isEmpty)
            Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Text(
                l10n.messagingNoneYet,
                style: TextStyle(fontSize: 14, color: p.textMuted, height: 1.4),
              ),
            ),
          for (final pl in connected)
            DsNavRow(
              key: ValueKey('messaging-platform-${pl.id}'),
              label: pl.name,
              leading: PlatformIcon(pl.id, size: 28),
              trailing: PlatformStatusTag(pl),
              onTap: () => openPlatform(context, botId, pl.id),
            ),
          DsNavRow(
            key: const ValueKey('messaging-add'),
            label: l10n.messagingAdd,
            leading: const DsIconTile(
              icon: Icons.add_rounded,
              tone: DsTone.neutral,
              size: 28,
            ),
            onTap: () => showAddPlatformSheet(context, botId),
          ),
          DsNavRow(
            key: const ValueKey('messaging-access'),
            label: l10n.messagingWhoCanMessage,
            value: asking > 0 ? l10n.messagingAskingCount(asking) : null,
            valueColor: asking > 0 ? p.warn : null,
            divider: false,
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => BotAccessScreen(botId: botId),
              ),
            ),
          ),
        ],
      ],
    );
  }
}

/// Opens a platform's screen.
Future<void> openPlatform(BuildContext context, String botId, String id) =>
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => PlatformScreen(botId: botId, platformId: id),
      ),
    );
