import 'package:companion_api/companion_api.dart' as api;
import 'package:design_system/design_system.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../data/remote/management.dart';
import '../../../l10n/gen/app_localizations.dart';
import '../../settings/presentation/control_widgets.dart';
import '../application/messaging_providers.dart';
import '../domain/platform_copy.dart';
import 'messaging_widgets.dart';
import 'whatsapp_setup_screen.dart';

/// Picks a platform to connect the bot to: the ones Hermes has that the bot
/// is not on yet, then the ones Hermes's catalog can install.
Future<void> showAddPlatformSheet(BuildContext context, String botId) async {
  final picked = await showModalBottomSheet<_Pick>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (_) => _AddPlatformSheet(botId: botId),
  );
  if (picked == null || !context.mounted) return;
  if (picked.id == 'whatsapp') {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => WhatsAppSetupScreen(botId: botId),
      ),
    );
  } else {
    await openPlatform(context, botId, picked.id);
  }
}

class _Pick {
  const _Pick(this.id);
  final String id;
}

class _AddPlatformSheet extends ConsumerStatefulWidget {
  const _AddPlatformSheet({required this.botId});

  final String botId;

  @override
  ConsumerState<_AddPlatformSheet> createState() => _AddPlatformSheetState();
}

class _AddPlatformSheetState extends ConsumerState<_AddPlatformSheet> {
  String? _installing;

  Future<void> _install(api.MessagingCatalogEntry c) async {
    final l10n = AppLocalizations.of(context);
    setState(() => _installing = c.name);
    try {
      final r = await manage(
        () => ref
            .read(apiClientProvider)
            .installMessagingPlatform(id: widget.botId, name: c.name),
      );
      ref.invalidate(botMessagingProvider(widget.botId));
      if (!mounted) return;
      if (!r.ok) {
        showControlDone(context, r.error ?? l10n.messagingInstallFailed);
        return;
      }
      if (r.platforms.isEmpty) {
        showControlDone(context, l10n.messagingInstalledRestart(c.title));
        ref.read(pendingRestartProvider.notifier).mark(widget.botId);
        Navigator.pop(context);
        return;
      }
      Navigator.pop(context, _Pick(r.platforms.first));
    } on Object catch (e) {
      if (mounted) showControlError(context, e);
    } finally {
      if (mounted) setState(() => _installing = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final p = DsPalette.of(context);
    final m = ref.watch(botMessagingProvider(widget.botId)).value;
    final ready = [...?m?.platforms.where((x) => !isConnected(x))];
    final catalog = m?.available ?? const <api.MessagingCatalogEntry>[];
    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.75,
      maxChildSize: 0.95,
      builder: (context, scroll) => ListView(
        controller: scroll,
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
        children: [
          Text(
            l10n.messagingAddTitle,
            style: DsTheme.display(context, size: 20),
          ),
          const SizedBox(height: 6),
          Text(
            l10n.messagingAddIntro,
            style: TextStyle(fontSize: 14, color: p.textMuted, height: 1.4),
          ),
          if (m == null)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 20),
              child: DsProgressBar(),
            ),
          for (final x in ready)
            ListTile(
              key: ValueKey('add-${x.id}'),
              contentPadding: EdgeInsets.zero,
              leading: PlatformIcon(x.id),
              title: Text(x.name),
              subtitle: Text(
                platformHelp(l10n, x),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              onTap: () => Navigator.pop(context, _Pick(x.id)),
            ),
          if (catalog.isNotEmpty) ...[
            DsSectionLabel(l10n.messagingCatalog),
            Text(
              l10n.messagingCatalogIntro,
              style: TextStyle(fontSize: 13, color: p.textMuted),
            ),
            for (final c in catalog)
              ListTile(
                key: ValueKey('catalog-${c.name}'),
                contentPadding: EdgeInsets.zero,
                leading: PlatformIcon(c.name),
                title: Text(c.title),
                subtitle: Text(
                  c.blockedReason ?? c.summary,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                ),
                trailing: _installing == c.name
                    ? const SizedBox.square(
                        dimension: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : TextButton(
                        onPressed:
                            c.blockedReason != null || _installing != null
                            ? null
                            : () => _install(c),
                        child: Text(l10n.messagingInstall),
                      ),
              ),
          ],
        ],
      ),
    );
  }
}
