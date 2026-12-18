import 'dart:async';

import 'package:design_system/design_system.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router.dart';
import '../../../data/providers.dart';
import '../../../data/repositories/side_chats_repository.dart';
import '../../../l10n/gen/app_localizations.dart';
import '../../chats/presentation/chats_format.dart';
import '../application/bot_chat_providers.dart';

/// Searches a bot's side chats by name and by message text, in what this
/// phone has synced. A message hit opens its chat at that message.
class SearchChatsScreen extends ConsumerStatefulWidget {
  const SearchChatsScreen({super.key, required this.botId});

  final String botId;

  @override
  ConsumerState<SearchChatsScreen> createState() => _SearchChatsScreenState();
}

class _SearchChatsScreenState extends ConsumerState<SearchChatsScreen> {
  final _text = TextEditingController();
  Timer? _debounce;
  String _query = '';
  List<ChatSearchHit>? _hits;

  @override
  void dispose() {
    _debounce?.cancel();
    _text.dispose();
    super.dispose();
  }

  void _changed(String value) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 250), () => _search(value));
  }

  Future<void> _search(String value) async {
    final q = value.trim();
    if (q.isEmpty) {
      setState(() {
        _query = '';
        _hits = null;
      });
      return;
    }
    final engine = ref.read(syncEngineProvider);
    await engine.ready;
    final hits = await engine.sideChats.search(
      widget.botId,
      q,
      exclude: ref.read(taskChatIdsProvider(widget.botId)),
    );
    if (!mounted || _text.text.trim() != q) return;
    setState(() {
      _query = q;
      _hits = hits;
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final p = DsPalette.of(context);
    final hits = _hits;
    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        title: TextField(
          key: const ValueKey('side-chat-search'),
          controller: _text,
          autofocus: true,
          textInputAction: TextInputAction.search,
          onChanged: _changed,
          onSubmitted: _search,
          decoration: InputDecoration(
            hintText: l10n.chatsSideChatSearchHint,
            filled: false,
            border: InputBorder.none,
            enabledBorder: InputBorder.none,
            focusedBorder: InputBorder.none,
          ),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(8, 4, 8, 24),
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(8, 4, 8, 8),
            child: Text(
              l10n.chatsSideChatSearchNote,
              style: TextStyle(fontSize: 13, color: p.textMuted),
            ),
          ),
          if (hits != null && hits.isEmpty)
            Padding(
              padding: const EdgeInsets.all(DsSpacing.m),
              child: Text(
                l10n.chatsSideChatSearchEmpty(_query),
                textAlign: TextAlign.center,
                style: TextStyle(color: p.textMuted),
              ),
            ),
          for (final h in hits ?? const <ChatSearchHit>[])
            _Hit(
              hit: h,
              query: _query,
              onTap: () => context.push(
                Routes.bot(
                  widget.botId,
                  sessionId: h.sessionId,
                  messageId: h.messageId,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _Hit extends StatelessWidget {
  const _Hit({required this.hit, required this.query, required this.onTap});

  final ChatSearchHit hit;
  final String query;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final p = DsPalette.of(context);
    final title = (hit.title?.trim().isNotEmpty ?? false)
        ? hit.title!.trim()
        : l10n.chatsUntitledChat;
    final text = hit.text;
    return ListTile(
      key: ValueKey('search-hit-${hit.sessionId}-${hit.messageId ?? ''}'),
      leading: Icon(
        text == null ? Icons.chat_bubble_outline_rounded : Icons.notes_rounded,
        color: p.textMuted,
      ),
      title: Row(
        children: [
          Flexible(
            child: Text(title, maxLines: 1, overflow: TextOverflow.ellipsis),
          ),
          if (hit.archived) ...[
            const SizedBox(width: DsSpacing.s),
            Text(
              l10n.chatsSideChatSearchArchived,
              style: TextStyle(fontSize: 12, color: p.textFaint),
            ),
          ],
        ],
      ),
      subtitle: Text(
        text == null
            ? l10n.chatsSideChatSearchNameMatch
            : searchSnippet(plainPreview(text), query),
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
      ),
      trailing: hit.at == null
          ? null
          : Text(
              chatTimeLabel(context, hit.at!),
              style: TextStyle(fontSize: 12, color: p.textFaint),
            ),
      onTap: onTap,
    );
  }
}

/// [text] from shortly before its first [query] match, with an ellipsis
/// where its start was cut.
String searchSnippet(String text, String query, {int before = 40}) {
  final at = text.toLowerCase().indexOf(query.toLowerCase());
  if (at <= before) return text;
  return '…${text.substring(at - before)}';
}
