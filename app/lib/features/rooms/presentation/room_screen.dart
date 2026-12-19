import 'dart:async';

import 'package:companion_api/companion_api.dart' as api;
import 'package:design_system/design_system.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router.dart';
import '../../../data/remote/companion_gateway.dart' show RemoteError;
import '../../../data/remote/management.dart';
import '../../../data/remote/providers.dart' show activeHermesMachineProvider;
import '../../../hermes/socket/hermes_socket.dart' show HermesEvent;
import '../../../l10n/gen/app_localizations.dart';
import '../../bots/application/bots_providers.dart';
import '../../chat/presentation/chat_markdown.dart';
import '../../chats/presentation/chats_format.dart';
import '../../shared/bot_avatar.dart';
import '../../shared/error_state_view.dart';

/// A room: several bots and the user in one discussion. Messages are read
/// every [pollEvery] while it is open (on a Hermes machine when its socket
/// says the room changed), and at once when the app comes back
/// (from the last `latestSeq`, so nothing said meanwhile is missed); bots
/// still answering show as thinking.
class RoomScreen extends ConsumerStatefulWidget {
  const RoomScreen({super.key, required this.roomId});

  final String roomId;

  static const pollEvery = Duration(seconds: 3);

  /// On a Hermes machine, which says when a room changes.
  static const pollEveryHermes = Duration(seconds: 20);

  @override
  ConsumerState<RoomScreen> createState() => _RoomScreenState();
}

class _RoomScreenState extends ConsumerState<RoomScreen> {
  final _text = TextEditingController();
  final _messages = <int, api.RoomMessage>{};
  var _thinking = const <String>[];
  int? _latestSeq;
  var _loaded = false;
  Object? _error;
  var _sending = false;
  Future<void>? _reading;
  Timer? _timer;
  late final AppLifecycleListener _lifecycle;

  StreamSubscription<HermesEvent>? _changes;

  @override
  void initState() {
    super.initState();
    _read();
    // On a Hermes machine, `groups.changed` on its socket says when to read
    // again; the poll is only a safety net there.
    final hermes = ref.read(activeHermesMachineProvider);
    _changes = hermes?.socket.events
        .where((e) => e.type == 'groups.changed' && _isThisRoom(e.payload))
        .listen((_) => _read());
    _timer = Timer.periodic(
      hermes == null ? RoomScreen.pollEvery : RoomScreen.pollEveryHermes,
      (_) => _read(),
    );
    _lifecycle = AppLifecycleListener(onResume: _read);
  }

  /// No `room_ids`: every open room may have moved.
  bool _isThisRoom(Object? payload) {
    final ids = payload is Map ? payload['room_ids'] : null;
    return ids is! List || ids.isEmpty || ids.contains(widget.roomId);
  }

  @override
  void dispose() {
    _changes?.cancel();
    _timer?.cancel();
    _lifecycle.dispose();
    _text.dispose();
    super.dispose();
  }

  /// Reads what is new since the last read. Calls during a read coalesce.
  Future<void> _read() =>
      _reading ??= _readOnce().whenComplete(() => _reading = null);

  Future<void> _readOnce() async {
    try {
      final page = await manage(
        () => ref
            .read(apiClientProvider)
            .listRoomMessages(rid: widget.roomId, since: _latestSeq),
      );
      if (!mounted) return;
      setState(() {
        for (final m in page.messages) {
          _messages[m.seq] = m;
        }
        _thinking = page.thinking;
        _latestSeq = page.latestSeq;
        _loaded = true;
        _error = null;
      });
    } on RemoteError catch (e) {
      if (mounted) setState(() => _error = e);
    }
  }

  Future<void> _send() async {
    final l10n = AppLocalizations.of(context);
    final text = _text.text.trim();
    if (text.isEmpty || _sending) return;
    setState(() => _sending = true);
    try {
      final m = await manage(
        () => ref
            .read(apiClientProvider)
            .sendRoomMessage(
              rid: widget.roomId,
              body: api.RoomSend(text: text),
            ),
      );
      _text.clear();
      if (mounted) setState(() => _messages[m.seq] = m);
      await _read();
    } on RemoteError catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(failureText(context, e, l10n.chatsRoomSendFailed)),
        ),
      );
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  Future<void> _delete(api.Room room) async {
    final l10n = AppLocalizations.of(context);
    final p = DsPalette.of(context);
    final sure = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.chatsDeleteRoomTitle(room.name)),
        content: Text(l10n.chatsDeleteRoomMessage),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(l10n.chatsCancel),
          ),
          TextButton(
            key: const ValueKey('room-delete-confirm'),
            style: TextButton.styleFrom(foregroundColor: p.danger),
            onPressed: () => Navigator.pop(context, true),
            child: Text(l10n.chatsDeleteRoom),
          ),
        ],
      ),
    );
    if (sure != true || !mounted) return;
    try {
      await manage(
        () => ref.read(apiClientProvider).deleteRoom(rid: widget.roomId),
      );
      ref.invalidate(roomsProvider);
      if (mounted) {
        context.canPop() ? context.pop() : context.go(Routes.home);
      }
    } on RemoteError catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(failureText(context, e, l10n.chatsChangeFailed)),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final p = DsPalette.of(context);
    final rooms = ref.watch(roomsProvider);
    final room = rooms.value?.where((r) => r.id == widget.roomId).firstOrNull;
    final bots = {
      for (final b in ref.watch(botsProvider).value ?? const <api.Bot>[])
        b.id: b,
    };
    String nameOf(String id) => bots[id]?.displayName ?? id;

    final Widget body;
    if (!_loaded) {
      body = _error != null
          ? ErrorStateView(
              error: _error!,
              onRetry: () {
                setState(() => _error = null);
                _read();
              },
            )
          : DsStateView.loading(title: l10n.chatsLoadingShort);
    } else {
      final messages = _messages.values.toList()
        ..sort((a, b) => a.seq.compareTo(b.seq));
      final items = <Widget>[
        for (final m in messages)
          m.author == null
              ? _YouMessage(message: m)
              : _BotMessage(
                  message: m,
                  bot: bots[m.author],
                  name: nameOf(m.author!),
                ),
        for (final id in _thinking) _Thinking(bot: bots[id], name: nameOf(id)),
      ];
      body = items.isEmpty
          ? DsStateView(
              icon: Icons.forum_outlined,
              title: l10n.chatsRoomEmpty,
              message: l10n.chatsRoomStart,
            )
          : SelectionArea(
              child: ListView(
                reverse: true,
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
                children: items.reversed.toList(),
              ),
            );
    }

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        title: Row(
          children: [
            RoomFace(
              size: 36,
              colors: [
                for (final id in room?.bots ?? const <String>[])
                  dsParseHex(bots[id]?.color) ?? DsBotColors.yellow,
              ],
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    room?.name ?? '',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: DsTheme.display(
                      context,
                      size: 17,
                      weight: FontWeight.w600,
                    ),
                  ),
                  if (room != null)
                    Text(
                      room.bots.map(nameOf).join(', '),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 12, color: p.textMuted),
                    ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          if (room != null)
            PopupMenuButton<void>(
              key: const ValueKey('room-menu'),
              tooltip: l10n.chatsMore,
              itemBuilder: (context) => [
                PopupMenuItem(
                  onTap: () => _delete(room),
                  child: Text(l10n.chatsDeleteRoom),
                ),
              ],
            ),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Divider(height: 1, color: p.border),
        ),
      ),
      body: Column(
        children: [
          if (_loaded && _error != null)
            Container(
              width: double.infinity,
              color: p.warnSurface,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Text(
                l10n.chatsRoomReconnecting,
                style: TextStyle(fontSize: 13, color: p.warn),
              ),
            ),
          Expanded(child: body),
          _Composer(
            controller: _text,
            sending: _sending,
            enabled: _loaded,
            onSend: _send,
          ),
        ],
      ),
    );
  }
}

class _YouMessage extends StatelessWidget {
  const _YouMessage({required this.message});
  final api.RoomMessage message;

  @override
  Widget build(BuildContext context) {
    final p = DsPalette.of(context);
    return Align(
      alignment: Alignment.centerRight,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: MessageMenu(
          text: message.text,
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
                  bottomRight: Radius.circular(4),
                ),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 10,
                ),
                child: LinkifiedText(
                  message.text,
                  style: TextStyle(fontSize: 15, height: 1.4, color: p.text),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _BotMessage extends StatelessWidget {
  const _BotMessage({
    required this.message,
    required this.bot,
    required this.name,
  });

  final api.RoomMessage message;
  final api.Bot? bot;
  final String name;

  @override
  Widget build(BuildContext context) {
    final p = DsPalette.of(context);
    final b = bot;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (b != null)
            BotAvatar(bot: b, size: 28)
          else
            const SizedBox.square(dimension: 28),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: dsParseHex(b?.color) ?? p.textMuted,
                  ),
                ),
                const SizedBox(height: 2),
                // No text: the bot's turn failed (the backend's room log).
                if (message.text.trim().isEmpty)
                  Text(
                    AppLocalizations.of(context).chatsRoomCouldNotAnswer(name),
                    style: TextStyle(
                      fontSize: 14,
                      height: 1.4,
                      fontStyle: FontStyle.italic,
                      color: p.textMuted,
                    ),
                  )
                else
                  MessageMenu(
                    text: message.text,
                    markdown: true,
                    child: ChatMarkdown(
                      message.text,
                      botId: message.author!,
                      style: TextStyle(
                        fontSize: 15,
                        height: 1.4,
                        color: p.text,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Thinking extends StatelessWidget {
  const _Thinking({required this.bot, required this.name});

  final api.Bot? bot;
  final String name;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final p = DsPalette.of(context);
    final b = bot;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          if (b != null)
            BotAvatar(bot: b, size: 28)
          else
            const SizedBox.square(dimension: 28),
          const SizedBox(width: 10),
          SizedBox.square(
            dimension: 12,
            child: CircularProgressIndicator(
              strokeWidth: 1.6,
              color: p.textMuted,
            ),
          ),
          const SizedBox(width: 8),
          Text(
            l10n.chatsRoomThinking(name),
            style: TextStyle(fontSize: 13, color: p.textMuted),
          ),
        ],
      ),
    );
  }
}

class _Composer extends StatefulWidget {
  const _Composer({
    required this.controller,
    required this.sending,
    required this.enabled,
    required this.onSend,
  });

  final TextEditingController controller;
  final bool sending;
  final bool enabled;
  final VoidCallback onSend;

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
    return DecoratedBox(
      decoration: BoxDecoration(
        color: p.chrome,
        border: Border(top: BorderSide(color: p.border)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: TextField(
                  key: const ValueKey('room-composer'),
                  controller: widget.controller,
                  enabled: widget.enabled,
                  minLines: 1,
                  maxLines: 6,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: InputDecoration(
                    hintText: l10n.chatsRoomComposerHint,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 12,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(22),
                      borderSide: BorderSide(color: p.border),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(22),
                      borderSide: BorderSide(color: p.border),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(22),
                      borderSide: BorderSide(color: p.accent),
                    ),
                    fillColor: p.background,
                  ),
                ),
              ),
              const SizedBox(width: 6),
              IconButton(
                key: const ValueKey('room-send'),
                style: IconButton.styleFrom(
                  backgroundColor: hasText ? p.accent : p.surfaceRaised,
                  foregroundColor: hasText ? p.onAccent : p.textFaint,
                  fixedSize: const Size(44, 44),
                ),
                icon: widget.sending
                    ? const SizedBox.square(
                        dimension: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.arrow_upward_rounded, size: 22),
                tooltip: l10n.chatSend,
                onPressed: hasText && !widget.sending ? widget.onSend : null,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
