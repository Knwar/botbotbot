import 'package:design_system/design_system.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gpt_markdown/gpt_markdown.dart';
import 'package:material_ui/material_ui.dart';

import '../../../data/db/app_database.dart';
import '../../../data/remote/providers.dart';
import '../../../data/repositories/messages_repository.dart';
import '../../../data/providers.dart';
import '../../../l10n/gen/app_localizations.dart';
import '../application/chat_providers.dart';
import '../domain/thread.dart';
import '../../inbox/presentation/inbox_card.dart';

/// The main thread of one bot: messages with streaming Markdown, tool chips,
/// inline approval and clarify cards, and the composer (spec §8 "chat").
///
/// The transport (chat stream or runs) is the sync engine's choice from
/// `/capabilities`; this view only writes intents and reads Drift.
class ChatView extends ConsumerStatefulWidget {
  const ChatView({super.key, required this.target});

  final ChatTarget target;

  @override
  ConsumerState<ChatView> createState() => _ChatViewState();
}

class _ChatViewState extends ConsumerState<ChatView> {
  final _text = TextEditingController();
  bool _greeted = false;

  ChatTarget get _t => widget.target;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_greeted) return;
    _greeted = true;
    // The bot speaks first: a local greeting, and a turn asking Hermes to
    // introduce itself (once per thread).
    final l10n = AppLocalizations.of(context);
    final greeting = l10n.chatGreeting(_t.botName);
    final intro = l10n.chatIntroPrompt;
    () async {
      final engine = ref.read(syncEngineProvider);
      await engine.messages.greet(
        serverId: _t.serverId,
        botId: _t.botId,
        sessionId: _t.sessionId,
        greeting: greeting,
        introPrompt: intro,
      );
    }();
  }

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  Future<void> _send(String content) async {
    final trimmed = content.trim();
    if (trimmed.isEmpty) return;
    final engine = ref.read(syncEngineProvider);
    await engine.messages.send(
      serverId: _t.serverId,
      botId: _t.botId,
      sessionId: _t.sessionId,
      content: trimmed,
    );
  }

  Future<void> _runAsTask(String input) async {
    final trimmed = input.trim();
    if (trimmed.isEmpty) return;
    final engine = ref.read(syncEngineProvider);
    await engine.runs.startTask(
      botId: _t.botId,
      sessionId: _t.sessionId,
      input: trimmed,
    );
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(AppLocalizations.of(context).chatTaskStarted)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final messages = ref.watch(messagesProvider(_t.sessionId));
    final requests =
        ref.watch(chatRequestsProvider(_t.botId)).value ?? const [];
    final turns = ref.watch(chatTurnsProvider(_t.sessionId)).value ?? const [];
    final canRun = ref.watch(serverFeatureProvider(ServerFeature.runs));
    final approvals = ref.watch(serverFeatureProvider(ServerFeature.approvals));
    final clarify = ref.watch(serverFeatureProvider(ServerFeature.clarify));

    return Column(
      children: [
        Expanded(
          child: messages.when(
            loading: () => DsStateView.loading(title: l10n.chatLoading),
            error: (e, _) => DsStateView(
              icon: Icons.error_outline,
              title: l10n.chatErrorTitle,
              message: l10n.chatErrorMessage,
              actionLabel: l10n.chatRetry,
              onAction: () => ref.invalidate(messagesProvider(_t.sessionId)),
            ),
            data: (msgs) {
              final entries = buildThread(
                messages: msgs,
                requests: requests,
                turns: turns,
                sessionId: _t.sessionId,
                // Gated by /capabilities: a server without approvals or
                // clarify never raises them, but stale items stay hidden.
                allow: (i) => i.kind == 'approval' ? approvals : clarify,
              );
              final showChips = !msgs.any((m) => m.role == 'user');
              return SelectionArea(
                child: ListView.builder(
                  reverse: true,
                  padding: const EdgeInsets.all(DsSpacing.m),
                  itemCount: entries.length + (showChips ? 1 : 0),
                  itemBuilder: (context, i) {
                    if (showChips) {
                      if (i == 0) return _StarterChips(onPick: _send);
                      i -= 1;
                    }
                    final entry = entries[entries.length - 1 - i];
                    return switch (entry) {
                      MessageEntry(:final message) => _Bubble(
                        message: message,
                        onRetry: message.localId == null
                            ? null
                            : () async {
                                final engine = ref.read(syncEngineProvider);
                                await engine.messages.retry(message.localId!);
                              },
                      ),
                      // The same card as the inbox, backed by the inbox item;
                      // its actions answer through the one resolver.
                      RequestEntry(:final item) => InboxCard(
                        key: ValueKey(item.id),
                        item: item,
                      ),
                    };
                  },
                ),
              );
            },
          ),
        ),
        _Composer(
          controller: _text,
          hint: l10n.chatComposerHint(_t.botName),
          onSend: () {
            final t = _text.text;
            _text.clear();
            _send(t);
          },
          onRunAsTask: canRun
              ? () {
                  final t = _text.text;
                  _text.clear();
                  _runAsTask(t);
                }
              : null,
        ),
      ],
    );
  }
}

class _Bubble extends ConsumerWidget {
  const _Bubble({required this.message, this.onRetry});

  final Message message;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final mine = message.role == 'user';
    final streaming = message.status == MessageStatus.streaming;
    final chips = message.runId == null
        ? const <ToolChip>[]
        : toolChips(ref.watch(toolStepsProvider(message.runId!)).value ?? []);
    final body = message.content;

    final Widget content;
    if (mine) {
      content = Text(body);
    } else if (body.isEmpty && streaming) {
      content = Text(l10n.chatWorking, style: theme.textTheme.bodyMedium);
    } else {
      content = GptMarkdown(body);
    }

    final note = switch (message.status) {
      MessageStatus.sending when mine => l10n.chatMessageSending,
      MessageStatus.failed when mine => l10n.chatMessageFailed,
      MessageStatus.failed => l10n.chatReplyInterrupted,
      _ => null,
    };

    return Align(
      alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: MediaQuery.sizeOf(context).width * 0.85,
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: DsSpacing.xs),
          child: Column(
            crossAxisAlignment: mine
                ? CrossAxisAlignment.end
                : CrossAxisAlignment.start,
            children: [
              if (chips.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(bottom: DsSpacing.xs),
                  child: Wrap(
                    spacing: DsSpacing.xs,
                    runSpacing: DsSpacing.xs,
                    children: [
                      for (final c in chips)
                        Chip(
                          avatar: Icon(
                            c.done ? Icons.check : Icons.autorenew,
                            size: 16,
                          ),
                          label: Text(c.label),
                          visualDensity: VisualDensity.compact,
                        ),
                    ],
                  ),
                ),
              DecoratedBox(
                decoration: BoxDecoration(
                  color: mine
                      ? theme.colorScheme.primaryContainer
                      : theme.colorScheme.surfaceContainerHighest,
                  borderRadius: BorderRadius.circular(DsRadius.bubble),
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: DsSpacing.m,
                    vertical: DsSpacing.s + 2,
                  ),
                  child: content,
                ),
              ),
              if (note != null)
                GestureDetector(
                  onTap: mine && message.status == MessageStatus.failed
                      ? onRetry
                      : null,
                  child: Padding(
                    padding: const EdgeInsets.only(top: DsSpacing.xs),
                    child: Text(
                      note,
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: message.status == MessageStatus.failed
                            ? theme.colorScheme.error
                            : null,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StarterChips extends StatelessWidget {
  const _StarterChips({required this.onPick});
  final void Function(String prompt) onPick;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: DsSpacing.s),
      child: Wrap(
        spacing: DsSpacing.s,
        runSpacing: DsSpacing.xs,
        children: [
          ActionChip(
            label: Text(l10n.chatChipMorning),
            onPressed: () => onPick(l10n.chatPromptMorning),
          ),
          ActionChip(
            label: Text(l10n.chatChipInbox),
            onPressed: () => onPick(l10n.chatPromptInbox),
          ),
          ActionChip(
            label: Text(l10n.chatChipResearch),
            onPressed: () => onPick(l10n.chatPromptResearch),
          ),
        ],
      ),
    );
  }
}

class _Composer extends StatelessWidget {
  const _Composer({
    required this.controller,
    required this.hint,
    required this.onSend,
    this.onRunAsTask,
  });

  final TextEditingController controller;
  final String hint;
  final VoidCallback onSend;

  /// Null when the server has no `runs` feature.
  final VoidCallback? onRunAsTask;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          DsSpacing.m,
          DsSpacing.xs,
          DsSpacing.s,
          DsSpacing.s,
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Expanded(
              child: TextField(
                controller: controller,
                minLines: 1,
                maxLines: 5,
                textCapitalization: TextCapitalization.sentences,
                decoration: InputDecoration(hintText: hint),
              ),
            ),
            if (onRunAsTask != null)
              IconButton(
                icon: const Icon(Icons.playlist_play),
                tooltip: l10n.chatRunAsTask,
                onPressed: onRunAsTask,
              ),
            IconButton.filled(
              icon: const Icon(Icons.send),
              tooltip: l10n.chatSend,
              onPressed: onSend,
            ),
          ],
        ),
      ),
    );
  }
}
