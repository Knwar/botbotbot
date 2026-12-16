import 'package:design_system/design_system.dart';
import 'package:flutter/services.dart' show Clipboard, ClipboardData;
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
import 'activity_row.dart';

/// The main thread of one bot: the user's messages as bubbles, the bot's as
/// plain text with a collapsed row of its thinking and tool use, inline
/// approval and clarify cards, and the composer (spec §8 "chat").
///
/// The transport (chat stream or runs) is the sync engine's choice from
/// `/capabilities`; this view only writes intents and reads Drift.
class ChatView extends ConsumerStatefulWidget {
  const ChatView({super.key, required this.target, this.draft});

  final ChatTarget target;

  /// Text to start the composer with (from "New routine").
  final String? draft;

  @override
  ConsumerState<ChatView> createState() => _ChatViewState();
}

class _ChatViewState extends ConsumerState<ChatView> {
  late final _text = TextEditingController(text: widget.draft);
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
    final turnById = {for (final t in turns) t.runId: t};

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
                  padding: const EdgeInsets.fromLTRB(
                    DsSpacing.screen,
                    DsSpacing.m,
                    DsSpacing.screen,
                    DsSpacing.m,
                  ),
                  itemCount: entries.length + (showChips ? 1 : 0),
                  itemBuilder: (context, i) {
                    if (showChips) {
                      if (i == 0) return _StarterChips(onPick: _send);
                      i -= 1;
                    }
                    final entry = entries[entries.length - 1 - i];
                    return switch (entry) {
                      MessageEntry(:final message)
                          when message.role == 'user' =>
                        _UserBubble(
                          message: message,
                          onRetry: message.localId == null
                              ? null
                              : () async {
                                  final engine = ref.read(syncEngineProvider);
                                  await engine.messages.retry(message.localId!);
                                },
                        ),
                      MessageEntry(:final message, :final requests) =>
                        _BotMessage(
                          message: message,
                          requests: requests,
                          turn: message.runId == null
                              ? null
                              : turnById[message.runId],
                        ),
                      // The same card as the inbox, backed by the inbox item;
                      // its actions answer through the one resolver.
                      RequestEntry(:final item) => Padding(
                        padding: const EdgeInsets.symmetric(
                          vertical: DsSpacing.s,
                        ),
                        child: InboxCard(
                          key: ValueKey(item.id),
                          item: item,
                          foldWhenAnswered: true,
                        ),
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

class _UserBubble extends StatelessWidget {
  const _UserBubble({required this.message, this.onRetry});

  final Message message;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final p = DsPalette.of(context);
    final failed = message.status == MessageStatus.failed;
    final note = switch (message.status) {
      MessageStatus.sending => l10n.chatMessageSending,
      MessageStatus.failed => l10n.chatMessageFailed,
      _ => null,
    };
    return Padding(
      padding: const EdgeInsets.only(top: DsSpacing.m, bottom: DsSpacing.s),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          ConstrainedBox(
            constraints: BoxConstraints(
              maxWidth: MediaQuery.sizeOf(context).width * 0.8,
            ),
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: p.userBubble,
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(DsRadius.bubble),
                  topRight: Radius.circular(DsRadius.bubble),
                  bottomLeft: Radius.circular(DsRadius.bubble),
                  bottomRight: Radius.circular(6),
                ),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: DsSpacing.m,
                  vertical: DsSpacing.s + 3,
                ),
                child: Text(message.content, style: theme.textTheme.bodyLarge),
              ),
            ),
          ),
          if (note != null)
            GestureDetector(
              onTap: failed ? onRetry : null,
              child: Padding(
                padding: const EdgeInsets.only(top: DsSpacing.xs),
                child: Text(
                  note,
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: failed ? p.danger : null,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// A reply of the bot: no bubble, its activity folded above it.
class _BotMessage extends ConsumerWidget {
  const _BotMessage({
    required this.message,
    this.requests = const [],
    this.turn,
  });

  final Message message;

  /// Requests raised during this turn, shown between its activity and text.
  final List<InboxItem> requests;

  /// The run row of the turn, for how long it took.
  final Run? turn;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final p = DsPalette.of(context);
    final streaming = message.status == MessageStatus.streaming;
    final failed = message.status == MessageStatus.failed;
    final activity = message.runId == null
        ? const TurnActivity([])
        : turnActivity(
            ref.watch(toolStepsProvider(message.runId!)).value ?? [],
          );
    final body = message.content;
    final scheduled = message.id.startsWith('bot:');
    final style = theme.textTheme.bodyLarge!.copyWith(color: p.text);

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: DsSpacing.s),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (scheduled)
            Padding(
              padding: const EdgeInsets.only(bottom: DsSpacing.s),
              child: Row(
                children: [
                  Icon(Icons.schedule_rounded, size: 14, color: p.accent),
                  const SizedBox(width: 6),
                  Text(
                    l10n.chatScheduledLabel(
                      MaterialLocalizations.of(context).formatTimeOfDay(
                        TimeOfDay.fromDateTime(message.createdAt.toLocal()),
                      ),
                    ),
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: p.accent,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
          if (!activity.isEmpty || (streaming && body.isEmpty))
            Padding(
              padding: const EdgeInsets.only(bottom: DsSpacing.s),
              child: ActivityRow(
                key: ValueKey('activity-${message.id}'),
                activity: activity,
                live: streaming,
                startedAt: turn?.startedAt,
                endedAt: turn?.endedAt,
              ),
            ),
          for (final item in requests)
            Padding(
              padding: const EdgeInsets.only(bottom: DsSpacing.s),
              child: InboxCard(
                key: ValueKey(item.id),
                item: item,
                foldWhenAnswered: true,
              ),
            ),
          if (body.isNotEmpty)
            DefaultTextStyle.merge(
              style: style,
              child: GptMarkdown(
                body,
                style: style,
                inlineCodeBuilder: (context, code, codeStyle, chip) =>
                    CodeTextSpan(
                      text: code,
                      codeStyle: chip.copyWith(
                        backgroundColor: p.surfaceRaised,
                      ),
                      style: codeStyle.merge(DsTheme.mono(context, size: 14.5)),
                    ),
                codeBuilder: (context, name, code, closed) =>
                    _CodeBlock(name: name, code: code),
              ),
            ),
          if (failed)
            Padding(
              padding: const EdgeInsets.only(top: DsSpacing.xs),
              child: Text(
                l10n.chatReplyInterrupted,
                style: theme.textTheme.labelSmall?.copyWith(color: p.danger),
              ),
            ),
          if (!streaming && body.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: DsSpacing.xs),
              child: Transform.translate(
                offset: const Offset(-10, 0),
                child: IconButton(
                  visualDensity: VisualDensity.compact,
                  icon: const Icon(Icons.content_copy_rounded, size: 16),
                  color: p.textFaint,
                  tooltip: l10n.chatCopy,
                  onPressed: () async {
                    await Clipboard.setData(ClipboardData(text: body));
                    if (!context.mounted) return;
                    ScaffoldMessenger.of(context)
                        .showSnackBar(SnackBar(content: Text(l10n.chatCopied)));
                  },
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// A fenced code block: mono, on a raised surface, scrolling sideways.
class _CodeBlock extends StatelessWidget {
  const _CodeBlock({required this.name, required this.code});
  final String name;
  final String code;

  @override
  Widget build(BuildContext context) {
    final p = DsPalette.of(context);
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.symmetric(vertical: DsSpacing.s),
      decoration: BoxDecoration(
        color: p.surface,
        borderRadius: BorderRadius.circular(DsRadius.chip),
        border: Border.all(color: p.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (name.trim().isNotEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 10, 14, 0),
              child: Text(
                name.trim(),
                style: Theme.of(context).textTheme.labelSmall,
              ),
            ),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.all(14),
            child: Text(code, style: DsTheme.mono(context)),
          ),
        ],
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
    final p = DsPalette.of(context);
    Widget chip(String label, String prompt) => ActionChip(
      label: Text(label),
      labelStyle: TextStyle(color: p.text, fontSize: 14),
      backgroundColor: p.surface,
      side: BorderSide(color: p.border),
      shape: const StadiumBorder(),
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 10),
      onPressed: () => onPick(prompt),
    );
    return Padding(
      padding: const EdgeInsets.only(top: DsSpacing.s),
      child: Wrap(
        spacing: DsSpacing.s,
        runSpacing: DsSpacing.s,
        children: [
          chip(l10n.chatChipMorning, l10n.chatPromptMorning),
          chip(l10n.chatChipInbox, l10n.chatPromptInbox),
          chip(l10n.chatChipResearch, l10n.chatPromptResearch),
        ],
      ),
    );
  }
}

/// The composer: one pill with the text field, "Run as task" and send.
class _Composer extends StatefulWidget {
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
  State<_Composer> createState() => _ComposerState();
}

class _ComposerState extends State<_Composer> {
  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_changed);
  }

  @override
  void dispose() {
    widget.controller.removeListener(_changed);
    super.dispose();
  }

  void _changed() => setState(() {});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final p = DsPalette.of(context);
    final hasText = widget.controller.text.trim().isNotEmpty;
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, DsSpacing.xs, 12, 10),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: p.surface,
            borderRadius: BorderRadius.circular(DsRadius.pill),
            border: Border.all(color: p.border),
          ),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(DsSpacing.xs, 6, 6, 6),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                if (widget.onRunAsTask != null)
                  IconButton(
                    icon: const Icon(Icons.playlist_play_rounded),
                    color: p.textMuted,
                    tooltip: l10n.chatRunAsTask,
                    onPressed: widget.onRunAsTask,
                  )
                else
                  const SizedBox(width: 12),
                Expanded(
                  child: TextField(
                    controller: widget.controller,
                    minLines: 1,
                    maxLines: 6,
                    textCapitalization: TextCapitalization.sentences,
                    style: Theme.of(context).textTheme.bodyLarge,
                    decoration: InputDecoration(
                      hintText: widget.hint,
                      filled: false,
                      isDense: true,
                      border: InputBorder.none,
                      enabledBorder: InputBorder.none,
                      focusedBorder: InputBorder.none,
                      contentPadding: const EdgeInsets.symmetric(
                        vertical: 12,
                        horizontal: 4,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: DsSpacing.xs),
                IconButton(
                  style: IconButton.styleFrom(
                    backgroundColor: hasText ? p.accent : p.surfaceRaised,
                    foregroundColor: hasText ? p.onAccent : p.textFaint,
                    fixedSize: const Size(44, 44),
                  ),
                  icon: const Icon(Icons.arrow_upward_rounded, size: 22),
                  tooltip: l10n.chatSend,
                  onPressed: widget.onSend,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
