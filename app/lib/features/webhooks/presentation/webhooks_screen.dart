import 'package:companion_api/companion_api.dart' as api;
import 'package:design_system/design_system.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router.dart';
import '../../../data/remote/management.dart';
import '../../../l10n/gen/app_localizations.dart';
import '../../bots/application/bots_providers.dart';
import '../../integrations/application/integrations_providers.dart';
import '../../integrations/presentation/integrations_widgets.dart';
import '../../settings/presentation/control_widgets.dart';
import '../../shared/error_state_view.dart';
import '../../tasks/presentation/task_format.dart';
import '../application/webhooks_providers.dart';
import 'new_webhook_screen.dart';

/// Webhooks (Settings, and the main bot's profile): outside services start
/// a run of the main bot by POSTing to Hermes's webhook listener. Turn the
/// listener on, add a webhook (its secret shows once), switch one off,
/// delete it, and see the latest runs. [botId] is the bot whose profile
/// opened it; Hermes serves the main bot's webhooks only, which another
/// bot's view says.
class WebhooksScreen extends ConsumerStatefulWidget {
  const WebhooksScreen({super.key, this.botId});

  final String? botId;

  @override
  ConsumerState<WebhooksScreen> createState() => _WebhooksScreenState();
}

class _WebhooksScreenState extends ConsumerState<WebhooksScreen> {
  var _busy = false;
  final _switching = <String>{};

  Future<void> _enable() async {
    final l10n = AppLocalizations.of(context);
    setState(() => _busy = true);
    try {
      final r = await manage(
        () => ref.read(apiClientProvider).enableWebhooks(),
      );
      if (r.restartRequired) {
        ref.read(integrationsRestartProvider.notifier).mark();
      }
      if (mounted) showControlDone(context, l10n.webhooksTurnedOn);
      ref.invalidate(webhooksProvider);
    } on Object catch (e) {
      if (mounted) showControlError(context, e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _setEnabled(api.Webhook w, bool on) async {
    setState(() => _switching.add(w.name));
    try {
      await manage(
        () => ref
            .read(apiClientProvider)
            .setWebhookEnabled(
              name: w.name,
              body: api.SetWebhookEnabledRequest(enabled: on),
            ),
      );
      ref.invalidate(webhooksProvider);
      await ref.read(webhooksProvider.future);
    } on Object catch (e) {
      if (mounted) showControlError(context, e);
    } finally {
      if (mounted) setState(() => _switching.remove(w.name));
    }
  }

  Future<void> _add(api.Webhooks hooks) async {
    final created = await Navigator.of(context).push<api.WebhookCreated>(
      MaterialPageRoute(builder: (_) => const NewWebhookScreen()),
    );
    ref.invalidate(webhooksProvider);
    if (created != null && mounted) {
      await showWebhookSecret(context, created, hooks);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final p = DsPalette.of(context);
    final hooks = ref.watch(webhooksProvider);
    final bots = {
      for (final b in ref.watch(allBotsProvider).value ?? const <api.Bot>[])
        b.id: b,
    };
    final on = hooks.value?.enabled ?? false;
    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.webhooksTitle),
        actions: [
          if (on)
            IconButton(
              key: const ValueKey('webhooks-add'),
              tooltip: l10n.webhooksAdd,
              icon: const Icon(Icons.add_rounded),
              onPressed: () => _add(hooks.value!),
            ),
        ],
      ),
      body: hooks.when(
        loading: () => DsStateView.loading(title: l10n.stateLoading),
        error: (e, _) => ErrorStateView(
          error: e,
          onRetry: () => ref.invalidate(webhooksProvider),
        ),
        data: (h) {
          final runAs = bots[h.botId]?.displayName ?? h.botId;
          final other = widget.botId != null && widget.botId != h.botId
              ? bots[widget.botId]?.displayName ?? widget.botId
              : null;
          return RefreshIndicator(
            onRefresh: () => ref.refresh(webhooksProvider.future),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, DsSpacing.l),
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(4, 4, 4, 8),
                  child: Text(
                    l10n.webhooksIntro(runAs),
                    style: TextStyle(fontSize: 14, color: p.textMuted),
                  ),
                ),
                const IntegrationsRestartCard(),
                if (other != null)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: DsCard(
                      key: const ValueKey('webhooks-other-bot'),
                      child: Text(l10n.webhooksOtherBot(runAs, other)),
                    ),
                  ),
                if (!h.enabled)
                  DsCard(
                    key: const ValueKey('webhooks-off'),
                    tone: DsTone.warn,
                    header: l10n.webhooksOffTitle,
                    headerIcon: Icons.webhook_rounded,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      spacing: 10,
                      children: [
                        Text(l10n.webhooksOffMessage),
                        FilledButton(
                          key: const ValueKey('webhooks-enable'),
                          onPressed: _busy ? null : _enable,
                          child: Text(l10n.webhooksTurnOn),
                        ),
                      ],
                    ),
                  )
                else ...[
                  _ReachCard(hooks: h),
                  DsSectionLabel(l10n.webhooksSection(h.subscriptions.length)),
                  if (h.subscriptions.isEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 4,
                        vertical: 8,
                      ),
                      child: Text(
                        l10n.webhooksNone,
                        style: TextStyle(fontSize: 14, color: p.textMuted),
                      ),
                    ),
                  for (final (i, w) in h.subscriptions.indexed)
                    DsNavRow(
                      key: ValueKey('webhook-${w.name}'),
                      label: w.name,
                      monoLabel: true,
                      value: w.lastRunAt == null
                          ? deliverLabel(l10n, w.deliver)
                          : l10n.webhooksLastRun(
                              taskWhen(context, w.lastRunAt!),
                            ),
                      divider: i < h.subscriptions.length - 1,
                      onTap: () => _details(h, w),
                      trailing: DsSwitch(
                        value: w.enabled,
                        label: l10n.webhooksEnabledLabel(w.name),
                        onChanged: _switching.contains(w.name)
                            ? null
                            : (v) => _setEnabled(w, v),
                      ),
                    ),
                ],
                if (h.runs.isNotEmpty) ...[
                  DsSectionLabel(l10n.webhooksRuns),
                  for (final (i, r) in h.runs.indexed)
                    WebhookRunRow(
                      run: r,
                      botName: bots[r.botId]?.displayName ?? r.botId,
                      divider: i > 0,
                    ),
                ],
              ],
            ),
          );
        },
      ),
    );
  }

  Future<void> _details(api.Webhooks h, api.Webhook w) async {
    final deleted = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => _WebhookSheet(hooks: h, webhook: w),
    );
    if (deleted ?? false) ref.invalidate(webhooksProvider);
  }
}

/// What a delivery target is called.
String deliverLabel(AppLocalizations l10n, String deliver) => switch (deliver) {
  'log' => l10n.webhooksDeliverLog,
  'ntfy' => l10n.webhooksDeliverApp,
  'telegram' => l10n.webhooksDeliverTelegram,
  'discord' => l10n.webhooksDeliverDiscord,
  'slack' => l10n.webhooksDeliverSlack,
  'email' => l10n.webhooksDeliverEmail,
  'github_comment' => l10n.webhooksDeliverGithub,
  _ => deliver,
};

/// Whether outside services can reach the webhooks, and what that needs.
class _ReachCard extends StatelessWidget {
  const _ReachCard({required this.hooks});

  final api.Webhooks hooks;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final base = hooks.publicBaseUrl;
    return DsCard(
      key: const ValueKey('webhooks-reach'),
      tone: base == null ? DsTone.warn : DsTone.neutral,
      header: base == null
          ? l10n.webhooksNotReachableTitle
          : l10n.webhooksReachableTitle,
      headerIcon: Icons.public_rounded,
      child: Text(
        base == null
            ? l10n.webhooksNotReachable(hooks.listenerPort)
            : l10n.webhooksReachable(base),
      ),
    );
  }
}

/// A webhook's details: its address, prompt and delivery; copy, share,
/// delete.
class _WebhookSheet extends ConsumerStatefulWidget {
  const _WebhookSheet({required this.hooks, required this.webhook});

  final api.Webhooks hooks;
  final api.Webhook webhook;

  @override
  ConsumerState<_WebhookSheet> createState() => _WebhookSheetState();
}

class _WebhookSheetState extends ConsumerState<_WebhookSheet> {
  var _busy = false;

  Future<void> _delete() async {
    final l10n = AppLocalizations.of(context);
    final ok = await confirmControlAction(
      context,
      title: l10n.webhooksDeleteTitle(widget.webhook.name),
      message: l10n.webhooksDeleteMessage,
      confirmLabel: l10n.webhooksDelete,
    );
    if (!ok || !mounted) return;
    setState(() => _busy = true);
    try {
      await manage(
        () => ref
            .read(apiClientProvider)
            .deleteWebhook(name: widget.webhook.name),
      );
      if (mounted) Navigator.of(context).pop(true);
    } on Object catch (e) {
      if (mounted) {
        showControlError(context, e);
        setState(() => _busy = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final p = DsPalette.of(context);
    final w = widget.webhook;
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              w.name,
              style: DsTheme.mono(context, size: 18).copyWith(color: p.text),
            ),
            if (w.description.trim().isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(
                  w.description,
                  style: TextStyle(fontSize: 14, color: p.textMuted),
                ),
              ),
            DsSectionLabel(
              w.url == null ? l10n.webhooksPathLabel : l10n.webhooksUrlLabel,
            ),
            CopyField(
              key: const ValueKey('webhook-address'),
              value: webhookAddress(w),
            ),
            if (w.url == null)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text(
                  l10n.webhooksPathHelp(widget.hooks.listenerPort),
                  style: TextStyle(fontSize: 12, color: p.textMuted),
                ),
              ),
            DsSectionLabel(l10n.webhooksPromptLabel),
            Text(
              w.deliverOnly
                  ? l10n.webhooksDeliverOnly
                  : w.prompt.trim().isEmpty
                  ? l10n.webhooksPromptDefault
                  : w.prompt,
              style: DsTheme.mono(context, size: 13).copyWith(color: p.text),
            ),
            DsSectionLabel(l10n.webhooksDetails),
            DsNavRow(
              label: l10n.webhooksDeliverLabel,
              value: deliverLabel(l10n, w.deliver),
            ),
            if (w.events.isNotEmpty)
              DsNavRow(
                label: l10n.webhooksEventsLabel,
                value: w.events.join(', '),
              ),
            DsNavRow(
              label: l10n.webhooksSignatureLabel,
              value: w.signature ?? l10n.webhooksSignatureAny,
            ),
            DsNavRow(
              label: l10n.webhooksSecretLabel,
              value: w.secretSet
                  ? l10n.webhooksSecretSet
                  : l10n.webhooksSecretNone,
              divider: false,
            ),
            const SizedBox(height: DsSpacing.m),
            Row(
              spacing: DsSpacing.s,
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    key: const ValueKey('webhook-share'),
                    icon: const Icon(Icons.ios_share_rounded),
                    label: Text(l10n.webhooksShare),
                    onPressed: () =>
                        ref.read(shareTextProvider)(webhookAddress(w)),
                  ),
                ),
                Expanded(
                  child: OutlinedButton.icon(
                    key: const ValueKey('webhook-delete'),
                    style: OutlinedButton.styleFrom(foregroundColor: p.danger),
                    icon: const Icon(Icons.delete_outline_rounded),
                    label: Text(l10n.webhooksDelete),
                    onPressed: _busy ? null : _delete,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// A value to copy, in mono, with a copy button.
class CopyField extends StatelessWidget {
  const CopyField({super.key, required this.value, this.tone});

  final String value;
  final DsTone? tone;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final p = DsPalette.of(context);
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 4, 4, 4),
      decoration: BoxDecoration(
        color: tone == DsTone.warn ? p.warnSurface : p.surface,
        borderRadius: BorderRadius.circular(DsRadius.field),
        border: Border.all(
          color: tone == DsTone.warn ? p.warnBorder : p.border,
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: SelectableText(
              value,
              style: DsTheme.mono(context, size: 13).copyWith(color: p.text),
            ),
          ),
          IconButton(
            tooltip: l10n.webhooksCopy,
            icon: const Icon(Icons.content_copy_rounded, size: 18),
            onPressed: () async {
              await Clipboard.setData(ClipboardData(text: value));
              if (context.mounted) {
                showControlDone(context, l10n.webhooksCopied);
              }
            },
          ),
        ],
      ),
    );
  }
}

/// After adding a webhook: its address and secret, shown once, to copy or
/// share into the outside service.
Future<void> showWebhookSecret(
  BuildContext context,
  api.WebhookCreated created,
  api.Webhooks hooks,
) => showDialog<void>(
  context: context,
  barrierDismissible: false,
  builder: (context) => Consumer(
    builder: (context, ref, _) {
      final l10n = AppLocalizations.of(context);
      final p = DsPalette.of(context);
      final w = created.webhook;
      final address = webhookAddress(w);
      return AlertDialog(
        key: const ValueKey('webhook-secret-dialog'),
        title: Text(l10n.webhooksCreatedTitle(w.name)),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 8,
            children: [
              Text(l10n.webhooksCreatedMessage),
              Text(
                w.url == null ? l10n.webhooksPathLabel : l10n.webhooksUrlLabel,
                style: TextStyle(fontSize: 13, color: p.textMuted),
              ),
              CopyField(value: address),
              Text(
                l10n.webhooksSecretLabel,
                style: TextStyle(fontSize: 13, color: p.textMuted),
              ),
              CopyField(
                key: const ValueKey('webhook-secret'),
                value: created.secret,
                tone: DsTone.warn,
              ),
              Text(
                w.url == null
                    ? l10n.webhooksNotReachable(hooks.listenerPort)
                    : l10n.webhooksReachable(hooks.publicBaseUrl ?? w.url!),
                style: TextStyle(fontSize: 12, color: p.textMuted),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            key: const ValueKey('webhook-secret-share'),
            onPressed: () => ref.read(shareTextProvider)(
              l10n.webhooksShareText(address, created.secret),
            ),
            child: Text(l10n.webhooksShare),
          ),
          FilledButton(
            key: const ValueKey('webhook-secret-done'),
            onPressed: () => Navigator.pop(context),
            child: Text(l10n.webhooksDone),
          ),
        ],
      );
    },
  ),
);

/// A webhook run: when, which webhook, a line of what it was about; opens
/// the run's chat.
class WebhookRunRow extends StatelessWidget {
  const WebhookRunRow({
    super.key,
    required this.run,
    required this.botName,
    required this.divider,
  });

  final api.WebhookRun run;
  final String botName;
  final bool divider;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final p = DsPalette.of(context);
    final preview = run.preview?.trim().split('\n').first;
    return InkWell(
      key: ValueKey('webhook-run-${run.sessionId}'),
      onTap: () =>
          context.push(Routes.bot(run.botId, sessionId: run.sessionId)),
      child: Container(
        constraints: const BoxConstraints(minHeight: 44),
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
        decoration: BoxDecoration(
          border: divider ? Border(top: BorderSide(color: p.divider)) : null,
        ),
        child: Row(
          children: [
            SizedBox(
              width: 96,
              child: Text(
                taskWhen(context, run.startedAt),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: DsTheme.mono(context).copyWith(color: p.textMuted),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l10n.webhooksRunTitle(run.route),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                      color: p.text,
                    ),
                  ),
                  Text(
                    preview == null || preview.isEmpty
                        ? botName
                        : l10n.tasksJoin(botName, preview),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 12, color: p.textMuted),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
