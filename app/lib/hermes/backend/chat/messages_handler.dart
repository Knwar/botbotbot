import '../../hermes_errors.dart';
import '../hermes_backend.dart';
import 'chat_common.dart';

// Messages bots sent on their own: the results Hermes files in each
// profile's Inbox (`inbox.list`: scheduled jobs that deliver to the inbox).
// A message's id is when it was delivered, in milliseconds: the same on
// every read, and increasing.

/// The longest message text kept.
const botMessageMaxChars = 16000;

/// `GET /messages?after=`: oldest first, at most 100.
Future<HermesResponse> listBotMessages(
  HermesContext ctx,
  HermesRequest req,
) async {
  final after = intQuery(req, 'after', 0);
  final found = <({int id, String bot, Map<String, Object?> item})>[];
  for (final bot in await chatBotIds(ctx)) {
    final r = await ctx.socket.callMap('inbox.list', {
      'profile': bot,
      'limit': 200,
    });
    for (final item in jsonMaps(r['items'])) {
      final at = item['delivered_at'];
      if (at is! num || item['running'] == true) continue;
      final id = (at * 1000).round();
      if (id > after) found.add((id: id, bot: bot, item: item));
    }
  }
  found.sort((a, b) => a.id.compareTo(b.id));
  final page = found.take(100).toList();
  final out = <Map<String, Object?>>[];
  for (final m in page) {
    final text = await _textOf(ctx, m.bot, m.item);
    if (text == null) continue;
    out.add({
      'id': m.id,
      'botId': m.bot,
      'text': text,
      'createdAt': DateTime.fromMillisecondsSinceEpoch(
        m.id,
        isUtc: true,
      ).toIso8601String(),
    });
  }
  return HermesResponse.json(out);
}

/// The run's last answer (its preview when the transcript has none).
Future<String?> _textOf(
  HermesContext ctx,
  String bot,
  Map<String, Object?> item,
) async {
  final sid = item['session_id'];
  String? text;
  if (sid is String) {
    final key = 'chat.botMessage.$bot.$sid';
    text = ctx.cache.peek<String>(key);
    if (text == null) {
      Map<String, Object?> r;
      try {
        r = jsonMap(
          await ctx.rest.get(
            '/api/sessions/${Uri.encodeComponent(sid)}/messages',
            bot: bot,
            query: {'limit': '10', 'order': 'latest'},
          ),
        );
      } on HermesHttpError catch (e) {
        // The run's session went away: its preview is all there is.
        if (e.status != 404) rethrow;
        r = const {};
      }
      final rows = jsonMaps(r['messages'])
        ..sort(
          (a, b) => ((a['timestamp'] as num?) ?? 0).compareTo(
            (b['timestamp'] as num?) ?? 0,
          ),
        );
      text = [
        for (final row in rows.reversed)
          if (row['role'] == 'assistant') ?nonEmpty(row['content']),
      ].firstOrNull;
      if (text != null) ctx.cache.put(key, text, now: ctx.now);
    }
  }
  text ??= nonEmpty(item['preview']);
  if (text == null) return null;
  return text.length <= botMessageMaxChars
      ? text
      : text.substring(0, botMessageMaxChars);
}
