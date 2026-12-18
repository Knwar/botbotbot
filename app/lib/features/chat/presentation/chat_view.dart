import 'dart:async';
import 'dart:math';

import 'package:companion_api/companion_api.dart' as api;
import 'package:design_system/design_system.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router.dart';
import '../../../data/attachments/attachment.dart';
import '../../../data/attachments/attachment_files.dart';
import '../../../data/db/app_database.dart';
import '../../../data/providers.dart';
import '../../../data/remote/companion_gateway.dart';
import '../../../data/remote/management.dart' show apiClientProvider;
import '../../../data/remote/providers.dart';
import '../../../data/repositories/messages_repository.dart';
import '../../../data/sync/sync_engine.dart';
import '../../../l10n/gen/app_localizations.dart';
import '../../chats/presentation/chats_format.dart' show failureText;
import '../../inbox/presentation/inbox_card.dart';
import '../application/bot_chat_providers.dart';
import '../application/chat_providers.dart';
import '../application/media.dart';
import '../domain/thread.dart';
import 'activity_row.dart';
import 'chat_backdrop.dart';
import 'chat_markdown.dart';
import 'chat_settings_bar.dart';
import 'composer_media.dart';
import 'side_chat_actions.dart' show TextEditDialog;
import 'slash_commands.dart';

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
    this.focusMessageId,
    this.greet = false,
    this.sideChat = false,
    this.onTask,
  });

  final ChatTarget target;

  /// A side chat: `/title` renames it.
  final bool sideChat;

  /// Text to start the composer with.
  final String? draft;

  /// A message to scroll to and mark briefly (a search result).
  final String? focusMessageId;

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

  /// Read aloud, stopped when the chat closes (for [dispose]).
  ReadAloud? _readAloud;

  /// Whether a message is on its way or a reply streams, and the run of
  /// that reply (what Stop and Redirect act on), as of the last build.
  ({bool busy, String? runId}) _turn = (busy: false, runId: null);

  /// What the user picked for the next message (in app storage already).
  var _pending = const <ChatAttachment>[];

  /// A picker's files are being copied in.
  var _picking = false;

  /// Voice input: recording for [_voiceSeconds], then transcribing.
  var _voice = _VoiceState.idle;
  var _voiceSeconds = 0;
  Timer? _voiceTimer;

  /// A recording stops by itself after this long.
  static const _voiceMaxMinutes = 5;

  final _scroll = ScrollController();
  final _focusKey = GlobalKey();
  bool _focusStarted = false;
  bool _highlight = false;
  Timer? _highlightTimer;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_engine != null) return;
    final engine = ref.read(syncEngineProvider);
    _engine = engine;
    _readAloud = ref.read(readAloudProvider.notifier);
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
    // Picked but never sent: nothing else holds them.
    for (final a in _pending) {
      _engine?.files.discard(a);
    }
    _voiceTimer?.cancel();
    if (_voice == _VoiceState.recording) _recorder?.cancel();
    final readAloud = _readAloud;
    if (readAloud != null) Future.microtask(readAloud.stop);
    _highlightTimer?.cancel();
    _scroll.dispose();
    _text.dispose();
    super.dispose();
  }

  BotThread get _thread => (botId: _t.botId, sessionId: _t.sessionId);

  /// The slash commands this chat can do now ([watch]: from build).
  List<SlashCommand> _slashCommands({bool watch = false}) {
    final settings =
        (watch
                ? ref.watch(chatSettingsProvider(_thread))
                : ref.read(chatSettingsProvider(_thread)))
            .value;
    final busy = _turn.busy;
    final running = _turn.runId != null;
    return [
      SlashCommand.newChat,
      if (settings != null) SlashCommand.model,
      if (settings != null && settings.reasoning) SlashCommand.reasoning,
      if (busy && running) SlashCommand.stop,
      if (busy) SlashCommand.queue,
      if (busy && running) SlashCommand.steer,
      if (widget.sideChat) SlashCommand.title,
      SlashCommand.skills,
    ];
  }

  /// A suggestion picked: one that takes text waits for it in the
  /// composer; the others run.
  Future<void> _pickSlash(SlashCommand c) async {
    if (c.takesArg) {
      final text = '/${c.word} ';
      _text.value = TextEditingValue(
        text: text,
        selection: TextSelection.collapsed(offset: text.length),
      );
      return;
    }
    _text.clear();
    await _runSlash((command: c, arg: ''));
  }

  /// Runs a slash command with the app's own control for it. False when
  /// it still needs its text (the composer then waits for it).
  Future<bool> _runSlash(SlashInput s) async {
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    String? needsArg() {
      if (s.arg.isNotEmpty) return null;
      final text = '/${s.command.word} ';
      _text.value = TextEditingValue(
        text: text,
        selection: TextSelection.collapsed(offset: text.length),
      );
      return text;
    }

    switch (s.command) {
      case SlashCommand.newChat:
        try {
          final chat = await ref.read(gatewayProvider).createSession(_t.botId);
          ref.invalidate(sideChatsProvider(_t.botId));
          if (mounted) {
            unawaited(context.push(Routes.bot(_t.botId, sessionId: chat.id)));
          }
        } on RemoteError catch (e) {
          if (mounted) {
            messenger.showSnackBar(
              SnackBar(
                content: Text(failureText(context, e, l10n.chatsNewChatFailed)),
              ),
            );
          }
        }
      case SlashCommand.model:
        await pickChatModel(context, ref, _thread);
      case SlashCommand.reasoning:
        final settings = ref.read(chatSettingsProvider(_thread)).value;
        final asked = switch (s.arg.toLowerCase()) {
          'off' => 'none',
          'default' || 'bot' => '',
          final a => a,
        };
        if (s.arg.isNotEmpty &&
            settings != null &&
            (asked.isEmpty || settings.efforts.contains(asked))) {
          await saveChatReasoning(context, ref, _thread, asked);
        } else {
          await pickChatReasoning(context, ref, _thread);
        }
      case SlashCommand.stop:
        await _stop();
      case SlashCommand.queue:
        if (needsArg() != null) return false;
        await _enqueue(s.arg);
      case SlashCommand.steer:
        if (needsArg() != null) return false;
        final runId = _turn.runId;
        if (runId == null) return false;
        await _redirect(s.arg, runId);
      case SlashCommand.title:
        if (needsArg() != null) return false;
        try {
          await ref
              .read(syncEngineProvider)
              .updateSideChat(_t.botId, _t.sessionId, title: s.arg);
          ref.invalidate(sideChatsProvider(_t.botId));
        } on RemoteError catch (e) {
          if (mounted) {
            messenger.showSnackBar(
              SnackBar(
                content: Text(failureText(context, e, l10n.chatsChangeFailed)),
              ),
            );
          }
        }
      case SlashCommand.skills:
        unawaited(context.push(Routes.capabilities(botId: _t.botId)));
    }
    return true;
  }

  /// Sends [content] with [attachments], or while the bot is busy asks
  /// whether to queue it (the default) or redirect the reply with it (text
  /// only). Returns whether it went anywhere (false: the user closed the
  /// question; the text stays).
  Future<bool> _submit(
    String content, {
    List<ChatAttachment> attachments = const [],
  }) async {
    final text = content.trim();
    if (text.isEmpty && attachments.isEmpty) return false;
    final engine = ref.read(syncEngineProvider);
    final turn = _turn;
    if (!turn.busy) {
      await engine.send(
        serverId: _t.serverId,
        botId: _t.botId,
        sessionId: _t.sessionId,
        content: text,
        attachments: attachments,
      );
      return true;
    }
    final choice = await _askWhileBusy(
      canRedirect: turn.runId != null,
      withAttachments: attachments.isNotEmpty,
    );
    if (choice == null || !mounted) return false;
    if (choice == _BusyChoice.redirect) {
      await _redirect(text, turn.runId!);
    } else {
      await _enqueue(text, attachments);
    }
    return true;
  }

  Future<void> _enqueue(
    String text, [
    List<ChatAttachment> attachments = const [],
  ]) => ref
      .read(syncEngineProvider)
      .enqueue(
        serverId: _t.serverId,
        botId: _t.botId,
        sessionId: _t.sessionId,
        content: text,
        attachments: attachments,
      );

  /// Asks where to attach from, and adds what the user picks.
  Future<void> _attach() async {
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final source = await showModalBottomSheet<_AttachSource>(
      context: context,
      useSafeArea: true,
      builder: (sheet) => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox(height: DsSpacing.s),
          ListTile(
            key: const ValueKey('attach-photos'),
            leading: const Icon(Icons.photo_library_outlined),
            title: Text(l10n.chatAttachPhotos),
            onTap: () => Navigator.of(sheet).pop(_AttachSource.photos),
          ),
          ListTile(
            key: const ValueKey('attach-camera'),
            leading: const Icon(Icons.photo_camera_outlined),
            title: Text(l10n.chatAttachCamera),
            onTap: () => Navigator.of(sheet).pop(_AttachSource.camera),
          ),
          ListTile(
            key: const ValueKey('attach-file'),
            leading: const Icon(Icons.attach_file_rounded),
            title: Text(l10n.chatAttachFile),
            subtitle: Text(l10n.chatAttachFileAbout),
            onTap: () => Navigator.of(sheet).pop(_AttachSource.file),
          ),
          const SizedBox(height: DsSpacing.s),
        ],
      ),
    );
    if (source == null || !mounted) return;
    final picker = ref.read(mediaPickerProvider);
    final List<PickedFile> picked;
    try {
      picked = switch (source) {
        _AttachSource.photos => await picker.photos(),
        _AttachSource.camera => [?await picker.camera()],
        _AttachSource.file => await picker.files(),
      };
    } on Object {
      messenger.showSnackBar(
        SnackBar(content: Text(l10n.chatAttachPickFailed)),
      );
      return;
    }
    if (picked.isEmpty || !mounted) return;
    await _addPicked(picked);
  }

  /// Copies [picked] into app storage (photos made smaller) and adds them,
  /// within what one message can carry.
  Future<void> _addPicked(List<PickedFile> picked) async {
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    void say(String text) =>
        messenger.showSnackBar(SnackBar(content: Text(text)));
    final files = ref.read(syncEngineProvider).files;
    setState(() => _picking = true);
    try {
      for (final f in picked) {
        if (_pending.length >= AttachmentLimits.maxPerMessage) {
          say(l10n.chatAttachTooMany(AttachmentLimits.maxPerMessage));
          break;
        }
        try {
          final a = await files.import(f.path, name: f.name);
          final images = [
            ..._pending,
            a,
          ].where((x) => x.isImage).fold(0, (sum, x) => sum + (x.size ?? 0));
          if (!mounted ||
              (a.isImage && images > AttachmentLimits.imagesTotalBytes)) {
            await files.discard(a);
            if (mounted) say(l10n.chatAttachImagesTooLarge);
            continue;
          }
          setState(() => _pending = [..._pending, a]);
        } on AttachmentTooLarge catch (e) {
          say(l10n.chatAttachTooLarge(e.name, fileSizeLabel(l10n, e.limit)));
        } on AttachmentUnreadable catch (e) {
          say(l10n.chatAttachUnreadable(e.name));
        }
      }
    } finally {
      if (mounted) setState(() => _picking = false);
    }
  }

  void _removePending(ChatAttachment a) {
    setState(() => _pending = [..._pending]..remove(a));
    ref.read(syncEngineProvider).files.discard(a);
  }

  VoiceRecorder? _recorder;

  /// Starts recording, unless the bot's machine cannot turn speech into
  /// text: then says why and where to set it up.
  Future<void> _startVoice() async {
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    api.BotVoice? voice;
    try {
      voice = await ref.read(botVoiceProvider(_t.botId).future);
    } on RemoteError {
      // Hermes cannot say: record anyway, and report what transcribing says.
      ref.invalidate(botVoiceProvider(_t.botId));
    }
    if (!mounted) return;
    final stt = voice?.speechToText;
    if (stt != null && !stt.available) {
      await showVoiceSetupSheet(
        context,
        botName: _t.botName,
        reason: stt.reason,
      );
      return;
    }
    final recorder = ref.read(voiceRecorderProvider);
    _recorder = recorder;
    final bool started;
    try {
      started = await recorder.start();
    } on Object {
      messenger.showSnackBar(
        SnackBar(content: Text(l10n.chatVoiceStartFailed)),
      );
      return;
    }
    if (!started) {
      messenger.showSnackBar(
        SnackBar(content: Text(l10n.chatVoiceNoPermission)),
      );
      return;
    }
    if (!mounted) {
      await recorder.cancel();
      return;
    }
    setState(() {
      _voice = _VoiceState.recording;
      _voiceSeconds = 0;
    });
    _voiceTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      setState(() => _voiceSeconds++);
      if (_voiceSeconds >= _voiceMaxMinutes * 60) _finishVoice(limit: true);
    });
  }

  /// Stops recording and puts what was said in the composer, to read over
  /// before sending.
  Future<void> _finishVoice({bool limit = false}) async {
    if (_voice != _VoiceState.recording) return;
    _voiceTimer?.cancel();
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    void say(String text) =>
        messenger.showSnackBar(SnackBar(content: Text(text)));
    setState(() => _voice = _VoiceState.transcribing);
    final client = ref.read(apiClientProvider);
    try {
      final recording = await _recorder!.stop();
      if (recording == null) {
        say(l10n.chatVoiceNothingHeard);
        return;
      }
      final text = await transcribe(client, _t.botId, recording);
      if (!mounted) return;
      if (text.isEmpty) {
        say(l10n.chatVoiceNothingHeard);
        return;
      }
      final before = _text.text.trimRight();
      _text.text = before.isEmpty ? text : '$before $text';
      _text.selection = TextSelection.collapsed(offset: _text.text.length);
      if (limit) say(l10n.chatVoiceLimit(_voiceMaxMinutes));
    } on RemoteError catch (e) {
      if (mounted) say(failureText(context, e, l10n.chatVoiceFailed));
    } on Object {
      say(l10n.chatVoiceFailed);
    } finally {
      if (mounted) setState(() => _voice = _VoiceState.idle);
    }
  }

  Future<void> _cancelVoice() async {
    _voiceTimer?.cancel();
    setState(() => _voice = _VoiceState.idle);
    await _recorder?.cancel();
  }

  /// Steers the running reply with [text]; when Hermes cannot take it now,
  /// the text is queued instead.
  Future<void> _redirect(String text, String runId) async {
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    try {
      await ref
          .read(syncEngineProvider)
          .steer(
            botId: _t.botId,
            sessionId: _t.sessionId,
            runId: runId,
            text: text,
          );
    } on RemoteError {
      await _enqueue(text);
      messenger.showSnackBar(SnackBar(content: Text(l10n.chatRedirectQueued)));
    }
  }

  Future<_BusyChoice?> _askWhileBusy({
    required bool canRedirect,
    bool withAttachments = false,
  }) {
    final l10n = AppLocalizations.of(context);
    return showModalBottomSheet<_BusyChoice>(
      context: context,
      useSafeArea: true,
      builder: (sheet) => Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 8),
            child: Text(
              l10n.chatBusyTitle(_t.botName),
              style: Theme.of(sheet).textTheme.titleMedium,
            ),
          ),
          ListTile(
            key: const ValueKey('busy-queue'),
            autofocus: true,
            leading: const Icon(Icons.queue_rounded),
            title: Text(l10n.chatBusyQueue),
            subtitle: Text(l10n.chatBusyQueueAbout),
            onTap: () => Navigator.of(sheet).pop(_BusyChoice.queue),
          ),
          ListTile(
            key: const ValueKey('busy-redirect'),
            enabled: canRedirect && !withAttachments,
            leading: const Icon(Icons.alt_route_rounded),
            title: Text(l10n.chatBusyRedirect),
            subtitle: Text(
              withAttachments
                  ? l10n.chatBusyRedirectNoAttachments
                  : canRedirect
                  ? l10n.chatBusyRedirectAbout
                  : l10n.chatBusyRedirectUnavailable,
            ),
            onTap: () => Navigator.of(sheet).pop(_BusyChoice.redirect),
          ),
          const SizedBox(height: DsSpacing.s),
        ],
      ),
    );
  }

  Future<void> _stop() async {
    final runId = _turn.runId;
    if (runId == null) return;
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    try {
      await ref
          .read(syncEngineProvider)
          .stopTurn(botId: _t.botId, sessionId: _t.sessionId, runId: runId);
    } on RemoteError catch (e) {
      final early = e is RejectedError && e.code == 'run_not_started';
      messenger.showSnackBar(
        SnackBar(
          content: Text(early ? l10n.chatStopNotStarted : l10n.chatStopFailed),
        ),
      );
    }
  }

  /// Scrolls the thread (newest at the bottom, built lazily) until the
  /// focused message is built, then brings it to the middle and marks it.
  Future<void> _scrollToFocus() async {
    for (var i = 0; i < 400 && mounted; i++) {
      final ctx = _focusKey.currentContext;
      if (ctx != null && ctx.mounted) {
        setState(() => _highlight = true);
        _highlightTimer = Timer(
          const Duration(seconds: 3),
          () => mounted ? setState(() => _highlight = false) : null,
        );
        await Scrollable.ensureVisible(
          ctx,
          alignment: 0.5,
          duration: const Duration(milliseconds: 250),
        );
        return;
      }
      if (!_scroll.hasClients) {
        await WidgetsBinding.instance.endOfFrame;
        continue;
      }
      final pos = _scroll.position;
      if (pos.pixels >= pos.maxScrollExtent) return;
      _scroll.jumpTo(
        min(pos.pixels + pos.viewportDimension * 0.8, pos.maxScrollExtent),
      );
      await WidgetsBinding.instance.endOfFrame;
    }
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
    final msgs = messages.value ?? const <Message>[];
    final live = msgs
        .where(
          (m) =>
              m.role == 'assistant' &&
              m.status == MessageStatus.streaming &&
              m.runId != null,
        )
        .lastOrNull;
    _turn = (
      busy: msgs.any((m) => MessageStatus.pending.contains(m.status)),
      runId: live?.runId,
    );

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
              final focus = widget.focusMessageId;
              if (focus != null &&
                  !_focusStarted &&
                  msgs.any((m) => m.id == focus)) {
                _focusStarted = true;
                WidgetsBinding.instance.addPostFrameCallback(
                  (_) => _scrollToFocus(),
                );
              }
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
                  controller: _scroll,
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
                      if (i == 0) return _StarterChips(onPick: _submit);
                      i -= 1;
                    }
                    final entry = entries[entries.length - 1 - i];
                    final row = switch (entry) {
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
                          botName: _t.botName,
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
                    if (entry is! MessageEntry || entry.message.id != focus) {
                      return row;
                    }
                    return AnimatedContainer(
                      key: _focusKey,
                      duration: const Duration(milliseconds: 400),
                      decoration: BoxDecoration(
                        color: _highlight
                            ? DsPalette.of(context).accentSurface
                            : const Color(0x00000000),
                        borderRadius: BorderRadius.circular(DsRadius.card),
                      ),
                      child: row,
                    );
                  },
                ),
              );
            },
          ),
        ),
        _QueuePanel(
          sessionId: _t.sessionId,
          runId: _turn.runId,
          onRedirect: (id, runId) async {
            final l10n = AppLocalizations.of(context);
            final messenger = ScaffoldMessenger.of(context);
            try {
              await ref
                  .read(syncEngineProvider)
                  .steerQueued(id: id, runId: runId);
            } on RemoteError {
              messenger.showSnackBar(
                SnackBar(content: Text(l10n.chatRedirectFailed)),
              );
            }
          },
        ),
        ChatSettingsBar(thread: _thread),
        _Composer(
          controller: _text,
          hint: l10n.chatComposerHint(_t.botName),
          slashCommands: _slashCommands(watch: true),
          onSlash: _pickSlash,
          busy: _turn.busy,
          onStop: _turn.runId == null ? null : _stop,
          pending: _pending,
          onAttach: _picking ? null : _attach,
          onRemoveAttachment: _removePending,
          voice: _voice,
          voiceSeconds: _voiceSeconds,
          // Hidden when the bot's Hermes has no voice settings to use.
          onVoice: ref.watch(hermesFeatureOffProvider('voice')) == null
              ? _startVoice
              : null,
          onVoiceDone: _finishVoice,
          onVoiceCancel: _cancelVoice,
          onSend: () async {
            final t = _text.text;
            final atts = _pending;
            final slash = atts.isEmpty ? parseSlash(t, _slashCommands()) : null;
            if (slash != null) {
              if (await _runSlash(slash) && _text.text == t) _text.clear();
              return;
            }
            if (!_turn.busy) {
              _text.clear();
              setState(() => _pending = const []);
            }
            if (await _submit(t, attachments: atts)) {
              if (_text.text == t) _text.clear();
              if (mounted && identical(_pending, atts)) {
                setState(() => _pending = const []);
              }
            }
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
    final attachments = ChatAttachment.decodeList(message.attachments);
    return Padding(
      padding: const EdgeInsets.only(top: DsSpacing.m, bottom: DsSpacing.s),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          if (attachments.isNotEmpty)
            ConstrainedBox(
              constraints: BoxConstraints(
                maxWidth: MediaQuery.sizeOf(context).width * 0.8,
              ),
              child: SentAttachments(attachments: attachments),
            ),
          if (message.content.isNotEmpty)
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
    required this.botName,
    this.requests = const [],
    this.turn,
  });

  final Message message;

  /// Whose files the reply's attachments are.
  final String botId;

  /// Whose voice reads it aloud.
  final String botName;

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
    final stopped = message.status == MessageStatus.stopped;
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
                botId: botId,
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
          if (stopped)
            Padding(
              key: ValueKey('stopped-${message.id}'),
              padding: const EdgeInsets.only(top: DsSpacing.xs),
              child: Text(
                l10n.chatReplyStopped,
                style: theme.textTheme.labelSmall?.copyWith(color: p.textMuted),
              ),
            ),
          if (!streaming && body.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: DsSpacing.xs),
              child: Transform.translate(
                offset: const Offset(-10, 0),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      visualDensity: VisualDensity.compact,
                      icon: const Icon(Icons.content_copy_rounded, size: 16),
                      color: p.textFaint,
                      tooltip: l10n.chatCopy,
                      onPressed: () => copyWithNote(context, body),
                    ),
                    ReadAloudButton(
                      botId: botId,
                      botName: botName,
                      messageId: message.id,
                      text: markdownAsText(body),
                    ),
                  ],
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
    this.slashCommands = const [],
    this.onSlash,
    this.busy = false,
    this.onStop,
    this.onTask,
    this.pending = const [],
    this.onAttach,
    this.onRemoveAttachment,
    this.voice = _VoiceState.idle,
    this.voiceSeconds = 0,
    this.onVoice,
    this.onVoiceDone,
    this.onVoiceCancel,
  });

  final TextEditingController controller;

  /// The slash commands offered as `/` is typed, and what picks one.
  final List<SlashCommand> slashCommands;
  final ValueChanged<SlashCommand>? onSlash;
  final String hint;
  final VoidCallback onSend;

  /// Attachments of the next message, shown above the field.
  final List<ChatAttachment> pending;

  /// Adds attachments; null while a pick is being copied in.
  final VoidCallback? onAttach;
  final ValueChanged<ChatAttachment>? onRemoveAttachment;

  /// Voice input: the mic shows when nothing is typed.
  final _VoiceState voice;
  final int voiceSeconds;
  final VoidCallback? onVoice;
  final VoidCallback? onVoiceDone;
  final VoidCallback? onVoiceCancel;

  /// The bot is replying (or a message is on its way): with nothing typed,
  /// the send button is Stop.
  final bool busy;

  /// Stops the reply; null while it cannot be stopped yet.
  final VoidCallback? onStop;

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
    final hasContent = hasText || (!task && widget.pending.isNotEmpty);
    final voice = widget.voice;
    final field = Expanded(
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
    );
    final round = IconButton.styleFrom(
      backgroundColor: p.accent,
      foregroundColor: p.onAccent,
      fixedSize: const Size(44, 44),
    );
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
            if (voice != _VoiceState.idle) ...[
              Expanded(
                child: SizedBox(
                  height: 44,
                  child: VoiceRecordingBar(
                    elapsed: Duration(seconds: widget.voiceSeconds),
                    transcribing: voice == _VoiceState.transcribing,
                    onCancel: widget.onVoiceCancel ?? () {},
                  ),
                ),
              ),
              if (voice == _VoiceState.recording)
                IconButton(
                  key: const ValueKey('voice-done'),
                  style: round,
                  icon: const Icon(Icons.check_rounded, size: 22),
                  tooltip: l10n.chatVoiceDone,
                  onPressed: widget.onVoiceDone,
                ),
            ] else ...[
              if (task || widget.onRemoveAttachment == null)
                const SizedBox(width: 12)
              else
                IconButton(
                  key: const ValueKey('composer-attach'),
                  style: IconButton.styleFrom(fixedSize: const Size(44, 44)),
                  color: p.textMuted,
                  icon: const Icon(Icons.add_rounded, size: 24),
                  tooltip: l10n.chatAttach,
                  onPressed: widget.onAttach,
                ),
              field,
              const SizedBox(width: DsSpacing.xs),
              ..._trailing(context, hasText, hasContent, task),
            ],
          ],
        ),
      ),
    );
    final slash = task || widget.onSlash == null
        ? const <SlashCommand>[]
        : slashSuggestions(widget.controller.text, widget.slashCommands);
    final top = <Widget>[
      if (slash.isNotEmpty)
        SlashSuggestions(commands: slash, onPick: widget.onSlash!),
      if (widget.onTask != null) ...[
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
      ],
      if (!task &&
          widget.pending.isNotEmpty &&
          widget.onRemoveAttachment != null)
        PendingAttachments(
          attachments: widget.pending,
          onRemove: widget.onRemoveAttachment!,
        ),
    ];
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, DsSpacing.xs, 12, 10),
        child: top.isEmpty
            ? pill
            : Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [...top, pill],
              ),
      ),
    );
  }

  /// Stop while the bot replies and nothing is typed; the mic when nothing
  /// is typed; else send (or make a task).
  List<Widget> _trailing(
    BuildContext context,
    bool hasText,
    bool hasContent,
    bool task,
  ) {
    final l10n = AppLocalizations.of(context);
    final p = DsPalette.of(context);
    return [
      if (widget.busy && !hasContent && !task)
        IconButton(
          key: const ValueKey('composer-stop'),
          style: IconButton.styleFrom(
            backgroundColor: p.text,
            foregroundColor: p.background,
            disabledBackgroundColor: p.surfaceRaised,
            fixedSize: const Size(44, 44),
          ),
          icon: const Icon(Icons.stop_rounded, size: 22),
          tooltip: l10n.chatStop,
          onPressed: widget.onStop,
        )
      else if (!hasContent && !task && widget.onVoice != null)
        IconButton(
          key: const ValueKey('composer-mic'),
          style: IconButton.styleFrom(
            backgroundColor: p.surfaceRaised,
            foregroundColor: p.text,
            fixedSize: const Size(44, 44),
          ),
          icon: const Icon(Icons.mic_none_rounded, size: 22),
          tooltip: l10n.chatVoice,
          onPressed: widget.onVoice,
        )
      else
        IconButton(
          key: const ValueKey('composer-send'),
          style: IconButton.styleFrom(
            backgroundColor: hasContent ? p.accent : p.surfaceRaised,
            foregroundColor: hasContent ? p.onAccent : p.textFaint,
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
    ];
  }
}

enum _VoiceState { idle, recording, transcribing }

enum _AttachSource { photos, camera, file }

enum _BusyChoice { queue, redirect }

/// The messages queued behind the reply in progress, above the composer:
/// each can be edited, removed or sent now as a redirect. After a Stop the
/// queue waits until "Send now".
class _QueuePanel extends ConsumerWidget {
  const _QueuePanel({
    required this.sessionId,
    required this.runId,
    required this.onRedirect,
  });

  final String sessionId;

  /// The reply in progress, if any: what a redirect goes to.
  final String? runId;
  final Future<void> Function(int id, String runId) onRedirect;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final queued =
        ref.watch(queuedMessagesProvider(sessionId)).value ?? const [];
    if (queued.isEmpty) return const SizedBox.shrink();
    final paused = ref.watch(queuePausedProvider(sessionId)).value ?? false;
    final l10n = AppLocalizations.of(context);
    final p = DsPalette.of(context);
    final engine = ref.read(syncEngineProvider);
    final run = runId;
    return Container(
      key: const ValueKey('queue-panel'),
      margin: const EdgeInsets.fromLTRB(12, DsSpacing.xs, 12, 0),
      padding: const EdgeInsets.fromLTRB(14, 8, 4, 4),
      decoration: BoxDecoration(
        color: p.surface,
        borderRadius: BorderRadius.circular(DsRadius.card),
        border: Border.all(color: p.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  paused
                      ? l10n.chatQueuePaused
                      : l10n.chatQueueTitle(queued.length),
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: p.textMuted,
                  ),
                ),
              ),
              if (paused)
                TextButton(
                  key: const ValueKey('queue-resume'),
                  onPressed: () => engine.resumeQueue(sessionId),
                  child: Text(l10n.chatQueueResume),
                ),
            ],
          ),
          ConstrainedBox(
            constraints: const BoxConstraints(maxHeight: 160),
            child: ListView(
              shrinkWrap: true,
              padding: EdgeInsets.zero,
              children: [
                for (final q in queued)
                  for (final atts in [ChatAttachment.decodeList(q.attachments)])
                    Row(
                      key: ValueKey('queued-${q.id}'),
                      children: [
                        Icon(
                          Icons.schedule_rounded,
                          size: 14,
                          color: p.textFaint,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              if (q.content.isNotEmpty)
                                Text(
                                  q.content,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(fontSize: 14, color: p.text),
                                ),
                              if (atts.isNotEmpty)
                                Row(
                                  children: [
                                    Icon(
                                      Icons.attach_file_rounded,
                                      size: 13,
                                      color: p.textMuted,
                                    ),
                                    const SizedBox(width: 2),
                                    Text(
                                      l10n.chatQueuedAttachments(atts.length),
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: p.textMuted,
                                      ),
                                    ),
                                  ],
                                ),
                            ],
                          ),
                        ),
                        PopupMenuButton<_QueuedAction>(
                          key: ValueKey('queued-menu-${q.id}'),
                          tooltip: l10n.chatQueueActions,
                          icon: const Icon(Icons.more_horiz_rounded, size: 20),
                          onSelected: (a) async {
                            switch (a) {
                              case _QueuedAction.edit:
                                final text = await showDialog<String>(
                                  context: context,
                                  builder: (context) => TextEditDialog(
                                    title: l10n.chatQueueEditTitle,
                                    initial: q.content,
                                    fieldKey: const ValueKey(
                                      'queued-edit-field',
                                    ),
                                    saveKey: const ValueKey('queued-edit-save'),
                                  ),
                                );
                                if (text == null) return;
                                if (text.isEmpty && atts.isEmpty) {
                                  await engine.queue.remove(q.id);
                                } else {
                                  await engine.queue.edit(q.id, text);
                                }
                              case _QueuedAction.redirect:
                                if (run != null) await onRedirect(q.id, run);
                              case _QueuedAction.remove:
                                if (await engine.queue.remove(q.id)) {
                                  for (final a in atts) {
                                    await engine.files.discard(a);
                                  }
                                }
                            }
                          },
                          itemBuilder: (context) => [
                            PopupMenuItem(
                              key: const ValueKey('queued-edit'),
                              value: _QueuedAction.edit,
                              child: Text(l10n.chatQueueEdit),
                            ),
                            // A redirect is text only.
                            if (run != null && atts.isEmpty)
                              PopupMenuItem(
                                key: const ValueKey('queued-redirect'),
                                value: _QueuedAction.redirect,
                                child: Text(l10n.chatQueueRedirect),
                              ),
                            PopupMenuItem(
                              key: const ValueKey('queued-remove'),
                              value: _QueuedAction.remove,
                              child: Text(l10n.chatQueueRemove),
                            ),
                          ],
                        ),
                      ],
                    ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

enum _QueuedAction { edit, redirect, remove }
