import 'package:design_system/design_system.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../data/db/app_database.dart';
import '../../../data/remote/companion_gateway.dart';
import '../../../data/remote/providers.dart';
import '../../../data/repositories/messages_repository.dart';
import '../../../data/providers.dart';
import '../../../data/sync/sync_engine.dart';
import '../../../l10n/gen/app_localizations.dart';
import '../application/chat_providers.dart';
import '../domain/thread.dart';
import '../../inbox/presentation/inbox_card.dart';
import 'activity_row.dart';
import 'chat_backdrop.dart';
import 'chat_markdown.dart';

/// The main thread of one bot: the user's messages as bubbles, the bot's as
/// plain text with a collapsed row of its thinking and tool use, inline
/// approval and clarify cards, and the composer (spec §8 "chat").
///
/// The transport (chat stream or runs) is the sync engine's choice from
/// `/capabilities`; this view only writes intents and reads Drift.
class ChatView extends ConsumerStatefulWidget {
  const ChatView({
    super.key,
    required this.target,
    this.draft,
    this.greet = false,
    this.onTask,
  });

  final ChatTarget target;

  /// Text to start the composer with.
  final String? draft;

  /// Whether an empty thread starts with the bot's greeting and a turn
  /// asking it to introduce itself: only a bot's Bot Chat, never a side
  /// chat. The greeting waits for Hermes's transcript to show the session
  /// is empty; offline, or with history there, there is none.
  final bool greet;

  /// Given, the composer has a Chat / Task switch: in Task mode, sending
  /// hands the text to this instead of the chat (BotChat opens New task).
  final ValueChanged<String>? onTask;

  @override
  ConsumerState<ChatView> createState() => _ChatViewState();
}

class _ChatViewState extends ConsumerState<ChatView> {
  late final _text = TextEditingController(text: widget.draft);

  ChatTarget get _t => widget.target;

  /// The engine this view registered its session with (for [dispose]).
  SyncEngine? _engine;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_engine != null) return;
    final engine = ref.read(syncEngineProvider);
    _engine = engine;
    final l10n = AppLocalizations.of(context);
    final greeting = l10n.chatGreeting(_t.botName);
    final intro = l10n.chatIntroPrompt;
    final greet = widget.greet;
    () async {
      // The intro turn is never the user's message, also in threads greeted
      // before the app remembered it.
      await engine.messages.hidePrompt(_t.sessionId, intro);
      // What the server has that the phone lacks comes first.
      try {
        await engine.openSession(_t.botId, _t.sessionId);
      } on RemoteError {
        // Hermes could not say whether the session is empty: no greeting.
        return;
      }
      // The bot speaks first: a local greeting, and a turn asking Hermes to
      // introduce itself, in a Bot Chat that is empty on the server too
      // (greet checks the thread, which now holds the server's history).
      if (!greet || !mounted) return;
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
    _engine?.closeSession(_t.sessionId);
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

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final messages = ref.watch(messagesProvider(_t.sessionId));
    final requests =
        ref.watch(chatRequestsProvider(_t.botId)).value ?? const [];
    final turns = ref.watch(chatTurnsProvider(_t.sessionId)).value ?? const [];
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
                          botId: _t.botId,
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
          onTask: widget.onTask == null
              ? null
              : () {
                  final t = _text.text.trim();
                  if (t.isEmpty) return;
                  _text.clear();
                  widget.onTask!(t);
                },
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
          MessageMenu(
            text: message.content,
            child: ConstrainedBox(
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
                  child: LinkifiedText(
                    message.content,
                    style: theme.textTheme.bodyLarge,
                  ),
                ),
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
    required this.botId,
    this.requests = const [],
    this.turn,
  });

  final Message message;

  /// Whose files the reply's attachments are.
  final String botId;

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
            MessageMenu(
              text: body,
              markdown: true,
              child: BackdropBubble(
                child: ChatMarkdown(body, botId: botId, style: style),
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
                  onPressed: () => copyWithNote(context, body),
                ),
              ),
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

/// The composer: one pill with the text field and send; with [onTask], a
/// Chat / Task switch above it (design: BotChat).
class _Composer extends StatefulWidget {
  const _Composer({
    required this.controller,
    required this.hint,
    required this.onSend,
    this.onTask,
  });

  final TextEditingController controller;
  final String hint;
  final VoidCallback onSend;

  /// Sends the text as a new task (Task mode).
  final VoidCallback? onTask;

  @override
  State<_Composer> createState() => _ComposerState();
}

class _ComposerState extends State<_Composer> {
  var _taskMode = false;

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
    final task = _taskMode && widget.onTask != null;
    final pill = DecoratedBox(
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
            const SizedBox(width: 12),
            Expanded(
              child: TextField(
                controller: widget.controller,
                minLines: 1,
                maxLines: 6,
                textCapitalization: TextCapitalization.sentences,
                style: Theme.of(context).textTheme.bodyLarge,
                decoration: InputDecoration(
                  hintText: task ? l10n.chatsComposerTaskHint : widget.hint,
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
              icon: Icon(
                task ? Icons.schedule_send_rounded : Icons.arrow_upward_rounded,
                size: 22,
              ),
              tooltip: task ? l10n.chatsComposerMakeTask : l10n.chatSend,
              onPressed: task
                  ? () {
                      widget.onTask!();
                      setState(() => _taskMode = false);
                    }
                  : widget.onSend,
            ),
          ],
        ),
      ),
    );
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, DsSpacing.xs, 12, 10),
        child: widget.onTask == null
            ? pill
            : Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  DsSegmented<bool>(
                    key: const ValueKey('composer-mode'),
                    height: 30,
                    expand: false,
                    segments: [
                      DsSegment(false, l10n.chatsComposerChat),
                      DsSegment(
                        true,
                        l10n.chatsComposerTask,
                        icon: Icons.schedule_rounded,
                      ),
                    ],
                    selected: _taskMode,
                    onChanged: (v) => setState(() => _taskMode = v),
                  ),
                  const SizedBox(height: DsSpacing.s),
                  pill,
                ],
              ),
      ),
    );
  }
}
