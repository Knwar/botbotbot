import 'package:companion_api/companion_api.dart' as api;
import 'package:design_system/design_system.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../data/remote/companion_gateway.dart' show RemoteError;
import '../../../data/remote/management.dart';
import '../../../l10n/gen/app_localizations.dart';
import '../../chats/presentation/chats_format.dart';
import '../../shared/error_state_view.dart';
import '../application/bot_profile_providers.dart';

/// Edits a bot's persona, its SOUL.md: who it is and how it talks.
class BotPersonaScreen extends ConsumerStatefulWidget {
  const BotPersonaScreen({super.key, required this.botId});

  final String botId;

  @override
  ConsumerState<BotPersonaScreen> createState() => _BotPersonaScreenState();
}

class _BotPersonaScreenState extends ConsumerState<BotPersonaScreen> {
  TextEditingController? _text;
  var _saving = false;

  @override
  void dispose() {
    _text?.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final l10n = AppLocalizations.of(context);
    final text = _text;
    if (text == null) return;
    setState(() => _saving = true);
    try {
      await manage(
        () => ref
            .read(apiClientProvider)
            .putBotPersona(
              id: widget.botId,
              body: api.Persona(content: text.text),
            ),
      );
      ref.invalidate(botPersonaProvider(widget.botId));
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(l10n.chatsPersonaSaved)));
      Navigator.of(context).pop();
    } on RemoteError catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(failureText(context, e, l10n.chatsChangeFailed)),
        ),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final p = DsPalette.of(context);
    final persona = ref.watch(botPersonaProvider(widget.botId));
    if (persona.value case final content? when _text == null) {
      _text = TextEditingController(text: content);
    }
    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.chatsSetupPersona),
        actions: [
          TextButton(
            key: const ValueKey('persona-save'),
            onPressed: _text == null || _saving ? null : _save,
            child: Text(l10n.chatsSave),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: switch (persona) {
        _ when _text != null => ListView(
          padding: const EdgeInsets.all(DsSpacing.screen),
          children: [
            Text(
              l10n.chatsPersonaHelp,
              style: TextStyle(fontSize: 13, color: p.textMuted, height: 1.45),
            ),
            const SizedBox(height: DsSpacing.m),
            TextField(
              key: const ValueKey('persona-text'),
              controller: _text,
              enabled: !_saving,
              minLines: 12,
              maxLines: null,
              style: DsTheme.mono(context, size: 14),
            ),
          ],
        ),
        AsyncValue(:final error?) => ErrorStateView(
          error: error,
          onRetry: () => ref.invalidate(botPersonaProvider(widget.botId)),
        ),
        _ => DsStateView.loading(title: l10n.chatsLoadingShort),
      },
    );
  }
}
