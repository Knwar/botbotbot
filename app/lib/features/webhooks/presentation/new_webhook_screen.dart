import 'package:companion_api/companion_api.dart' as api;
import 'package:design_system/design_system.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../data/remote/management.dart';
import '../../../l10n/gen/app_localizations.dart';
import '../../integrations/presentation/integrations_widgets.dart';
import '../../settings/presentation/control_widgets.dart';
import 'webhooks_screen.dart' show deliverLabel;

/// The delivery targets the form offers, the app first.
const _deliveries = [
  api.WebhookDeliver.ntfy,
  api.WebhookDeliver.log,
  api.WebhookDeliver.telegram,
  api.WebhookDeliver.discord,
  api.WebhookDeliver.slack,
  api.WebhookDeliver.email,
];

/// The name Hermes keeps for what was typed: lowercase, spaces as dashes.
String webhookName(String typed) =>
    typed.trim().toLowerCase().replaceAll(RegExp(r'\s+'), '-');

/// Whether [name] (as [webhookName] makes it) is one Hermes accepts.
bool webhookNameOk(String name) =>
    RegExp(r'^[a-z0-9][a-z0-9_-]{0,63}$').hasMatch(name);

/// A new webhook: its name, what the bot is asked (a template over the
/// request's fields), where the answer goes, and which signature it
/// accepts. Pops the created webhook with its one-time secret.
class NewWebhookScreen extends ConsumerStatefulWidget {
  const NewWebhookScreen({super.key});

  @override
  ConsumerState<NewWebhookScreen> createState() => _NewWebhookScreenState();
}

class _NewWebhookScreenState extends ConsumerState<NewWebhookScreen> {
  final _name = TextEditingController();
  final _description = TextEditingController();
  final _prompt = TextEditingController();
  final _events = TextEditingController();
  final _chatId = TextEditingController();
  var _deliver = api.WebhookDeliver.ntfy;
  var _signature = api.WebhookCreateSignature.generic;
  var _busy = false;

  @override
  void dispose() {
    for (final c in [_name, _description, _prompt, _events, _chatId]) {
      c.dispose();
    }
    super.dispose();
  }

  bool get _ready =>
      webhookNameOk(webhookName(_name.text)) && _prompt.text.trim().isNotEmpty;

  bool get _platform =>
      _deliver != api.WebhookDeliver.ntfy && _deliver != api.WebhookDeliver.log;

  Future<void> _create() async {
    setState(() => _busy = true);
    try {
      final created = await manage(
        () => ref
            .read(apiClientProvider)
            .createWebhook(
              body: api.WebhookCreate(
                name: webhookName(_name.text),
                prompt: _prompt.text.trim(),
                description: _description.text.trim().isEmpty
                    ? null
                    : _description.text.trim(),
                deliver: _deliver,
                deliverChatId: _platform && _chatId.text.trim().isNotEmpty
                    ? _chatId.text.trim()
                    : null,
                events: [
                  for (final e in _events.text.split(','))
                    if (e.trim().isNotEmpty) e.trim(),
                ],
                signature: _signature,
              ),
            ),
      );
      if (mounted) Navigator.of(context).pop(created);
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
    final name = webhookName(_name.text);
    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.webhooksNewTitle),
        actions: [
          TextButton(
            key: const ValueKey('webhook-create'),
            onPressed: _busy || !_ready ? null : _create,
            child: Text(l10n.webhooksCreate),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, DsSpacing.l),
        children: [
          FieldLabel(l10n.webhooksNameLabel),
          TextField(
            key: const ValueKey('webhook-name'),
            controller: _name,
            autocorrect: false,
            style: DsTheme.mono(context, size: 15),
            decoration: InputDecoration(hintText: l10n.webhooksNameHint),
            onChanged: (_) => setState(() {}),
          ),
          FieldHelp(
            _name.text.isEmpty || webhookNameOk(name)
                ? l10n.webhooksNameHelp
                : l10n.webhooksNameBad,
          ),
          FieldLabel(l10n.webhooksDescriptionLabel),
          TextField(
            key: const ValueKey('webhook-description'),
            controller: _description,
            decoration: InputDecoration(hintText: l10n.webhooksDescriptionHint),
          ),
          FieldLabel(l10n.webhooksPromptLabel),
          TextField(
            key: const ValueKey('webhook-prompt'),
            controller: _prompt,
            minLines: 3,
            maxLines: 8,
            decoration: InputDecoration(
              hintText: l10n.webhooksPromptHint(
                '{issue.title}',
                '{sender.login}',
              ),
            ),
            onChanged: (_) => setState(() {}),
          ),
          FieldHelp(l10n.webhooksPromptHelp('{issue.title}', '{__raw__}')),
          FieldLabel(l10n.webhooksDeliverLabel),
          DropdownButtonFormField<api.WebhookDeliver>(
            key: const ValueKey('webhook-deliver'),
            initialValue: _deliver,
            isExpanded: true,
            items: [
              for (final d in _deliveries)
                DropdownMenuItem(
                  value: d,
                  child: Text(deliverLabel(l10n, d.value)),
                ),
            ],
            onChanged: (d) => setState(() => _deliver = d ?? _deliver),
          ),
          FieldHelp(switch (_deliver) {
            api.WebhookDeliver.ntfy => l10n.webhooksDeliverAppHelp,
            api.WebhookDeliver.log => l10n.webhooksDeliverLogHelp,
            _ => l10n.webhooksDeliverPlatformHelp,
          }),
          if (_platform) ...[
            FieldLabel(l10n.webhooksChatIdLabel),
            TextField(
              key: const ValueKey('webhook-chat-id'),
              controller: _chatId,
              autocorrect: false,
              decoration: InputDecoration(hintText: l10n.webhooksChatIdHint),
            ),
          ],
          FieldLabel(l10n.webhooksSignatureLabel),
          DropdownButtonFormField<api.WebhookCreateSignature>(
            key: const ValueKey('webhook-signature'),
            initialValue: _signature,
            isExpanded: true,
            items: [
              for (final s in api.WebhookCreateSignature.values)
                DropdownMenuItem(
                  value: s,
                  child: Text(switch (s) {
                    api.WebhookCreateSignature.github => l10n.webhooksSigGithub,
                    api.WebhookCreateSignature.gitlab => l10n.webhooksSigGitlab,
                    api.WebhookCreateSignature.linear => l10n.webhooksSigLinear,
                    api.WebhookCreateSignature.generic =>
                      l10n.webhooksSigGeneric,
                  }),
                ),
            ],
            onChanged: (s) => setState(() => _signature = s ?? _signature),
          ),
          FieldHelp(l10n.webhooksSignatureHelp),
          FieldLabel(l10n.webhooksEventsLabel),
          TextField(
            key: const ValueKey('webhook-events'),
            controller: _events,
            autocorrect: false,
            decoration: InputDecoration(hintText: l10n.webhooksEventsHint),
          ),
          FieldHelp(l10n.webhooksEventsHelp),
        ],
      ),
    );
  }
}
