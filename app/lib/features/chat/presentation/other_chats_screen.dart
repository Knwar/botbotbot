import 'package:companion_api/companion_api.dart' as api;
import 'package:design_system/design_system.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router.dart';
import '../../../data/remote/companion_gateway.dart' show RemoteError;
import '../../../data/remote/management.dart';
import '../../../data/remote/providers.dart';
import '../../../l10n/gen/app_localizations.dart';
import '../../bots/application/bots_providers.dart';
import '../../chats/presentation/chats_format.dart';
import '../../shared/error_state_view.dart';
import '../application/bot_chat_providers.dart';
import '../domain/transcript_view.dart';
import 'activity_row.dart';
import 'chat_markdown.dart';

/// Where a conversation happened, for people: Hermes's session source.
String otherChatSourceLabel(AppLocalizations l10n, String source) {
  final label = l10n.otherChatSource(source);
  // A source this app has no name for: Hermes's own, made readable.
  return label == l10n.otherChatSource('') && source.trim().isNotEmpty
      ? readableTool(source)
      : label;
}

/// The icon of a conversation's source.
IconData otherChatSourceIcon(String source) => switch (source) {
  'telegram' => Icons.send_rounded,
  'whatsapp' ||
  'whatsapp_cloud' ||
  'signal' ||
  'bluebubbles' ||
  'photon' => Icons.chat_rounded,
  'slack' ||
  'discord' ||
  'matrix' ||
  'mattermost' ||
  'teams' ||
  'irc' => Icons.forum_outlined,
  'sms' => Icons.sms_outlined,
  'email' => Icons.mail_outline_rounded,
  'cli' ||
  'tui' ||
  'local' ||
  'codex' ||
  'acp' ||
  'oneshot' => Icons.terminal_rounded,
  'cron' => Icons.schedule_rounded,
  'webhook' => Icons.webhook_rounded,
  'homeassistant' => Icons.home_outlined,
  'desktop' => Icons.desktop_windows_outlined,
  _ => Icons.chat_bubble_outline_rounded,
};

/// A bot's conversations from other places: messaging apps, the command
/// line, scheduled runs. Each opens read-only ([OtherChatScreen]). They are
/// kept apart from the app's own chats and never notify.
class OtherChatsScreen extends ConsumerStatefulWidget {
  const OtherChatsScreen({super.key, required this.botId, this.now});

  final String botId;

  /// The clock the row times are relative to (tests).
  final DateTime Function()? now;

  @override
  ConsumerState<OtherChatsScreen> createState() => _OtherChatsScreenState();
}

class _OtherChatsScreenState extends ConsumerState<OtherChatsScreen> {
  /// Pages loaded after the first, and whether there are more after them.
  final _more = <api.OtherSession>[];
  bool? _moreAfter;
  var _loading = false;

  Future<void> _refresh() async {
    setState(() {
      _more.clear();
      _moreAfter = null;
    });
    await ref
        .refresh(otherChatsProvider(widget.botId).future)
        .then((_) {}, onError: (_) {});
  }

  Future<void> _loadMore(int loaded) async {
    final l10n = AppLocalizations.of(context);
    setState(() => _loading = true);
    try {
      final page = await manage(
        () => ref
            .read(apiClientProvider)
            .listOtherSessions(
              id: widget.botId,
              limit: otherChatsPage,
              offset: loaded,
            ),
      );
      if (!mounted) return;
      setState(() {
        final seen = {for (final s in _more) s.id};
        _more.addAll(page.sessions.where((s) => seen.add(s.id)));
        _moreAfter = page.hasMore;
      });
    } on RemoteError catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(failureText(context, e, l10n.chatsLoadFailed))),
      );
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final p = DsPalette.of(context);
    final botId = widget.botId;
    final name = ref.watch(botProvider(botId)).value?.displayName ?? botId;
    final first = ref.watch(otherChatsProvider(botId));
    final now = widget.now?.call() ?? DateTime.now();
    return Scaffold(
      appBar: AppBar(title: Text(l10n.otherChatsTitle)),
      body: switch (first) {
        AsyncValue(:final value?) when value.sessions.isEmpty => DsStateView(
          icon: Icons.forum_outlined,
          title: l10n.otherChatsEmptyTitle,
          message: l10n.otherChatsEmptyMessage(name),
        ),
        AsyncValue(:final value?) => RefreshIndicator(
          onRefresh: _refresh,
          child: Builder(
            builder: (context) {
              final seen = {for (final s in value.sessions) s.id};
              final all = [
                ...value.sessions,
                ..._more.where((s) => !seen.contains(s.id)),
              ];
              final hasMore = _moreAfter ?? value.hasMore;
              return ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(4, 4, 4, 12),
                    child: Text(
                      l10n.otherChatsAbout(name),
                      style: TextStyle(
                        fontSize: 13,
                        height: 1.4,
                        color: p.textMuted,
                      ),
                    ),
                  ),
                  for (final s in all)
                    _OtherChatRow(botId: botId, chat: s, now: now),
                  if (hasMore)
                    Padding(
                      padding: const EdgeInsets.only(top: DsSpacing.s),
                      child: Center(
                        child: TextButton(
                          key: const ValueKey('other-chats-more'),
                          onPressed: _loading
                              ? null
                              : () => _loadMore(
                                  value.sessions.length + _more.length,
                                ),
                          child: Text(l10n.otherChatsMore),
                        ),
                      ),
                    ),
                ],
              );
            },
          ),
        ),
        AsyncValue(:final error?) => ErrorStateView(
          error: error,
          onRetry: () => ref.invalidate(otherChatsProvider(botId)),
        ),
        _ => const Center(child: CircularProgressIndicator()),
      },
    );
  }
}

class _OtherChatRow extends StatelessWidget {
  const _OtherChatRow({
    required this.botId,
    required this.chat,
    required this.now,
  });

  final String botId;
  final api.OtherSession chat;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final p = DsPalette.of(context);
    final s = chat;
    final source = otherChatSourceLabel(l10n, s.source);
    final title = _titleOf(l10n, s);
    return InkWell(
      key: ValueKey('other-chat-${s.id}'),
      borderRadius: BorderRadius.circular(10),
      onTap: () => context.push(
        Routes.otherChat(
          botId,
          s.id,
          source: s.source,
          title: title == l10n.chatsUntitledChat ? null : title,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
        child: Row(
          children: [
            Semantics(
              label: source,
              child: DsIconTile(
                icon: otherChatSourceIcon(s.source),
                tone: DsTone.neutral,
                size: 40,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: p.text,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    '$source · ${l10n.otherChatMessages(s.messageCount)}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 13, color: p.textMuted),
                  ),
                ],
              ),
            ),
            if (s.lastActive != null) ...[
              const SizedBox(width: DsSpacing.s),
              Text(
                chatTimeLabel(context, s.lastActive!, now: now),
                style: TextStyle(fontSize: 12, color: p.textFaint),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// A conversation's title: Hermes's, else the start of its first message.
String _titleOf(AppLocalizations l10n, api.OtherSession s) {
  final t = s.title?.trim();
  if (t != null && t.isNotEmpty) return t;
  final p = s.preview?.trim().split('\n').first.trim();
  return p != null && p.isNotEmpty ? p : l10n.chatsUntitledChat;
}

/// One of a bot's conversations from another place, read-only: Hermes's
/// API server could run a turn in it, but the reply would not reach the
/// place it happened and the turn would run beside that place's own. To
/// follow it up, "Continue in a side chat" starts an app chat about it.
class OtherChatScreen extends ConsumerStatefulWidget {
  const OtherChatScreen({
    super.key,
    required this.botId,
    required this.sessionId,
    required this.source,
    this.title,
  });

  final String botId;
  final String sessionId;

  /// Hermes's session source (`telegram`, `cli`, ...).
  final String source;
  final String? title;

  @override
  ConsumerState<OtherChatScreen> createState() => _OtherChatScreenState();
}

class _OtherChatScreenState extends ConsumerState<OtherChatScreen> {
  var _opening = false;

  BotThread get _thread => (botId: widget.botId, sessionId: widget.sessionId);

  Future<void> _continue() async {
    final l10n = AppLocalizations.of(context);
    final source = otherChatSourceLabel(l10n, widget.source);
    final draft = l10n.otherChatContinueDraft(
      source,
      widget.title ?? l10n.chatsUntitledChat,
    );
    setState(() => _opening = true);
    try {
      final s = await ref.read(gatewayProvider).createSession(widget.botId);
      ref.invalidate(sideChatsProvider(widget.botId));
      if (mounted) {
        await context.push(
          Routes.bot(widget.botId, sessionId: s.id, draft: draft),
        );
      }
    } on RemoteError catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(failureText(context, e, l10n.chatsNewChatFailed)),
        ),
      );
    } finally {
      if (mounted) setState(() => _opening = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final p = DsPalette.of(context);
    final theme = Theme.of(context);
    final source = otherChatSourceLabel(l10n, widget.source);
    final rows = ref.watch(otherChatTranscriptProvider(_thread));
    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              widget.title ?? l10n.chatsUntitledChat,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            Text(
              source,
              style: theme.textTheme.labelMedium?.copyWith(color: p.textMuted),
            ),
          ],
        ),
      ),
      body: switch (rows) {
        AsyncValue(:final value?) => Builder(
          builder: (context) {
            final entries = transcriptEntries(value);
            if (entries.isEmpty) {
              return DsStateView(
                icon: otherChatSourceIcon(widget.source),
                title: l10n.otherChatEmpty,
              );
            }
            return ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
              children: [
                if (value.length >= otherChatRows)
                  Padding(
                    padding: const EdgeInsets.only(bottom: DsSpacing.s),
                    child: Text(
                      l10n.otherChatLastRows(otherChatRows),
                      textAlign: TextAlign.center,
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: p.textFaint,
                      ),
                    ),
                  ),
                for (final e in entries)
                  switch (e) {
                    TranscriptAsk() => _Ask(entry: e),
                    TranscriptAnswer() => _Answer(
                      entry: e,
                      botId: widget.botId,
                    ),
                  },
              ],
            );
          },
        ),
        AsyncValue(:final error?) => ErrorStateView(
          error: error,
          onRetry: () => ref.invalidate(otherChatTranscriptProvider(_thread)),
        ),
        _ => const Center(child: CircularProgressIndicator()),
      },
      bottomNavigationBar: DecoratedBox(
        decoration: BoxDecoration(
          color: p.chrome,
          border: Border(top: BorderSide(color: p.border)),
        ),
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  l10n.otherChatReadOnly(source),
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 12.5,
                    height: 1.35,
                    color: p.textMuted,
                  ),
                ),
                const SizedBox(height: 10),
                FilledButton.icon(
                  key: const ValueKey('other-chat-continue'),
                  style: FilledButton.styleFrom(
                    minimumSize: const Size.fromHeight(48),
                  ),
                  onPressed: _opening ? null : _continue,
                  icon: _opening
                      ? const SizedBox.square(
                          dimension: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.add_comment_outlined, size: 18),
                  label: Text(l10n.otherChatContinue),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// What the person said, as in the chat: a bubble on the right.
class _Ask extends StatelessWidget {
  const _Ask({required this.entry});

  final TranscriptAsk entry;

  @override
  Widget build(BuildContext context) {
    final p = DsPalette.of(context);
    final width = MediaQuery.sizeOf(context).width * 0.8;
    return Padding(
      padding: const EdgeInsets.only(top: DsSpacing.m, bottom: DsSpacing.s),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          for (final url in entry.images)
            Padding(
              padding: const EdgeInsets.only(bottom: DsSpacing.xs),
              child: ConstrainedBox(
                constraints: BoxConstraints(maxWidth: width),
                child: GestureDetector(
                  onTap: () {
                    final image = chatImageProvider(url);
                    if (image != null) showImageViewer(context, image);
                  },
                  child: ChatImage(url: url),
                ),
              ),
            ),
          if (entry.text.isNotEmpty)
            MessageMenu(
              text: entry.text,
              child: ConstrainedBox(
                constraints: BoxConstraints(maxWidth: width),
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
                      entry.text,
                      style: Theme.of(context).textTheme.bodyLarge,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// One answer of the bot, its activity folded above it, as in the chat.
class _Answer extends StatelessWidget {
  const _Answer({required this.entry, required this.botId});

  final TranscriptAnswer entry;
  final String botId;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: DsSpacing.s),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (!entry.activity.isEmpty)
            ActivityRow(
              activity: entry.activity,
              live: false,
              botId: botId,
              startedAt: entry.startedAt,
              endedAt: entry.endedAt,
            ),
          if (entry.text.isNotEmpty)
            MessageMenu(
              text: entry.text,
              markdown: true,
              child: ChatMarkdown(entry.text, botId: botId),
            ),
        ],
      ),
    );
  }
}
