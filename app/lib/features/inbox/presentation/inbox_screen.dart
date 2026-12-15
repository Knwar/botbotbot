import 'package:design_system/design_system.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../l10n/gen/app_localizations.dart';
import '../../shared/error_state_view.dart';
import '../application/inbox_providers.dart';
import 'inbox_card.dart';

/// Everything waiting for the user: approvals, questions and failures.
/// Reads Drift only, so it works offline; answers queue in the outbox.
class InboxScreen extends ConsumerWidget {
  const InboxScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final items = ref.watch(openInboxProvider);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.inboxTitle)),
      body: items.when(
        loading: () => DsStateView.loading(title: l10n.stateLoading),
        error: (e, _) => ErrorStateView(
          error: e,
          title: l10n.inboxErrorTitle,
          onRetry: () => ref.invalidate(openInboxProvider),
        ),
        data: (list) => list.isEmpty
            ? DsStateView(
                icon: Icons.inbox_outlined,
                title: l10n.inboxEmptyTitle,
                message: l10n.inboxEmptyMessage,
              )
            : ListView.separated(
                padding: const EdgeInsets.all(DsSpacing.m),
                itemCount: list.length,
                separatorBuilder: (_, _) => const SizedBox(height: DsSpacing.m),
                itemBuilder: (context, i) =>
                    InboxCard(key: ValueKey(list[i].id), item: list[i]),
              ),
      ),
    );
  }
}

/// One card, opened from a notification (`/bots/{id}/inbox/{itemId}`).
class InboxItemScreen extends ConsumerWidget {
  const InboxItemScreen({super.key, required this.itemId});

  final String itemId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final item = ref.watch(inboxItemProvider(itemId));
    return Scaffold(
      appBar: AppBar(title: Text(l10n.inboxTitle)),
      body: item.when(
        loading: () => DsStateView.loading(title: l10n.stateLoading),
        error: (e, _) => ErrorStateView(
          error: e,
          title: l10n.inboxErrorTitle,
          onRetry: () => ref.invalidate(inboxItemProvider(itemId)),
        ),
        data: (i) => i == null
            ? DsStateView(
                icon: Icons.inbox_outlined,
                title: l10n.inboxItemNotFound,
              )
            : SingleChildScrollView(
                padding: const EdgeInsets.all(DsSpacing.m),
                child: InboxCard(item: i),
              ),
      ),
    );
  }
}
