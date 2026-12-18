import 'package:companion_api/companion_api.dart' as api;
import 'package:design_system/design_system.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../data/remote/companion_gateway.dart' show RemoteError;
import '../../../data/remote/management.dart';
import '../../../l10n/gen/app_localizations.dart';
import '../../chats/presentation/chats_format.dart';
import '../../models/application/models_providers.dart';
import '../../models/presentation/model_picker.dart';
import '../application/bot_chat_providers.dart';

/// Opens the model picker for a chat and saves the choice. "Same as the
/// bot" puts the chat back on its bot's model; once the chat has had its own
/// model, that is the bot's model of now (Hermes keeps a chat's model lock),
/// which the picker says.
Future<void> pickChatModel(
  BuildContext context,
  WidgetRef ref,
  BotThread thread,
) async {
  final l10n = AppLocalizations.of(context);
  final messenger = ScaffoldMessenger.of(context);
  final api.Models models;
  final api.ChatSettings settings;
  try {
    settings = await ref.read(chatSettingsProvider(thread).future);
    models = await ref.read(modelsProvider.future);
  } on RemoteError catch (e) {
    if (context.mounted) {
      messenger.showSnackBar(
        SnackBar(
          content: Text(failureText(context, e, l10n.chatsChangeFailed)),
        ),
      );
    }
    return;
  }
  if (!context.mounted) return;
  final botModel = settings.bot.model;
  final choice = await pickModel(
    context,
    title: l10n.chatModelPickTitle,
    models: models,
    followLabel: botModel.isEmpty
        ? l10n.chatModelSameAsBotNoModel
        : l10n.chatModelSameAsBot(botModel),
    current: settings.model == null
        ? followDefault
        : (settings.provider ?? '', settings.model!),
    // Hermes cannot lift a chat's own model: going back fixes it to the bot's.
    note: settings.model == null ? null : l10n.chatModelOwnNote,
  );
  if (choice == null || !context.mounted) return;
  await saveChatSettings(
    context,
    ref,
    thread,
    api.ChatSettingsUpdate(model: choice.$2, provider: choice.$1),
  );
}

/// Opens the reasoning effort sheet for a chat and saves the choice.
Future<void> pickChatReasoning(
  BuildContext context,
  WidgetRef ref,
  BotThread thread,
) async {
  final api.ChatSettings settings;
  try {
    settings = await ref.read(chatSettingsProvider(thread).future);
  } on RemoteError {
    return;
  }
  if (!context.mounted) return;
  final level = await showModalBottomSheet<String>(
    context: context,
    showDragHandle: true,
    builder: (context) => _ReasoningSheet(settings: settings),
  );
  if (level == null || !context.mounted) return;
  await saveChatReasoning(context, ref, thread, level);
}

/// Saves a reasoning effort for a chat: `''` is the bot's.
Future<void> saveChatReasoning(
  BuildContext context,
  WidgetRef ref,
  BotThread thread,
  String level,
) => saveChatSettings(
  context,
  ref,
  thread,
  api.ChatSettingsUpdate(
    reasoningEffort: api.ChatSettingsUpdateReasoningEffort.fromJson(level),
  ),
);

/// Saves [update] for a chat, says so, and shows the new settings.
Future<void> saveChatSettings(
  BuildContext context,
  WidgetRef ref,
  BotThread thread,
  api.ChatSettingsUpdate update,
) async {
  final l10n = AppLocalizations.of(context);
  final messenger = ScaffoldMessenger.of(context);
  try {
    await manage(
      () => ref
          .read(apiClientProvider)
          .putChatSettings(
            id: thread.botId,
            sid: thread.sessionId!,
            body: update,
          ),
    );
    ref.invalidate(chatSettingsProvider(thread));
    messenger.showSnackBar(SnackBar(content: Text(l10n.chatSettingsSaved)));
  } on RemoteError catch (e) {
    if (!context.mounted) return;
    messenger.showSnackBar(
      SnackBar(content: Text(failureText(context, e, l10n.chatsChangeFailed))),
    );
  }
}

/// A reasoning effort for people.
String reasoningLabel(AppLocalizations l10n, String? level) =>
    level == null ? l10n.chatReasoningDefault : l10n.chatReasoningLevel(level);

/// The chat's model and reasoning effort as two small pills above the
/// composer; each opens its picker. Hidden until the companion answers, and
/// when it cannot (an older companion, Hermes management off).
class ChatSettingsBar extends ConsumerWidget {
  const ChatSettingsBar({super.key, required this.thread});

  final BotThread thread;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final settings = ref.watch(chatSettingsProvider(thread)).value;
    if (settings == null) return const SizedBox.shrink();
    final model = settings.model ?? settings.bot.model;
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, DsSpacing.xs, 12, 0),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: [
            if (model.isNotEmpty || settings.model != null)
              _Pill(
                key: const ValueKey('chat-model-pill'),
                icon: Icons.auto_awesome_outlined,
                label: model,
                own: settings.model != null,
                mono: true,
                tooltip: l10n.chatModelPill,
                onTap: () => pickChatModel(context, ref, thread),
              ),
            if (settings.reasoning) ...[
              const SizedBox(width: DsSpacing.s),
              _Pill(
                key: const ValueKey('chat-reasoning-pill'),
                icon: Icons.psychology_outlined,
                label: l10n.chatReasoningPill(
                  reasoningLabel(l10n, settings.reasoningEffort),
                ),
                own: settings.reasoningEffort != null,
                tooltip: l10n.chatReasoningPillTooltip,
                onTap: () => pickChatReasoning(context, ref, thread),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _Pill extends StatelessWidget {
  const _Pill({
    super.key,
    required this.icon,
    required this.label,
    required this.own,
    required this.tooltip,
    required this.onTap,
    this.mono = false,
  });

  final IconData icon;
  final String label;

  /// The chat's own choice, not its bot's: drawn in the accent.
  final bool own;
  final String tooltip;
  final VoidCallback onTap;
  final bool mono;

  @override
  Widget build(BuildContext context) {
    final p = DsPalette.of(context);
    final color = own ? p.accent : p.textMuted;
    final style = mono
        ? DsTheme.mono(context, size: 12)
        : Theme.of(context).textTheme.labelMedium;
    return Tooltip(
      message: tooltip,
      child: Material(
        color: own ? p.accentSurface : p.surface,
        shape: StadiumBorder(side: BorderSide(color: p.border)),
        child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(10, 5, 8, 5),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, size: 14, color: color),
                const SizedBox(width: 6),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 180),
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: style?.copyWith(color: own ? p.text : p.textMuted),
                  ),
                ),
                Icon(Icons.expand_more_rounded, size: 16, color: color),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ReasoningSheet extends StatelessWidget {
  const _ReasoningSheet({required this.settings});

  final api.ChatSettings settings;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final p = DsPalette.of(context);
    final current = settings.reasoningEffort ?? '';
    Widget row(String level, String label) => ListTile(
      key: ValueKey('reasoning-${level.isEmpty ? 'bot' : level}'),
      contentPadding: const EdgeInsets.symmetric(horizontal: 4),
      title: Text(label),
      trailing: current == level
          ? Icon(Icons.check_rounded, color: p.accent)
          : null,
      onTap: () => Navigator.pop(context, level),
    );
    return SafeArea(
      child: ListView(
        shrinkWrap: true,
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        children: [
          Text(
            l10n.chatReasoningTitle,
            style: DsTheme.display(context, size: 20, weight: FontWeight.w600),
          ),
          const SizedBox(height: DsSpacing.xs),
          Text(
            l10n.chatReasoningAbout,
            style: TextStyle(fontSize: 13, height: 1.4, color: p.textMuted),
          ),
          const SizedBox(height: DsSpacing.s),
          row('', l10n.chatReasoningSameAsBot),
          for (final level in settings.efforts)
            row(level, l10n.chatReasoningLevel(level)),
        ],
      ),
    );
  }
}
