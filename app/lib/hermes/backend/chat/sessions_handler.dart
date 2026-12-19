import '../../../core/network/backoff.dart' show randomUuid;
import '../../chat/hermes_chat.dart';
import '../../hermes_errors.dart';
import '../hermes_backend.dart';
import 'chat_common.dart';

// A bot's chats: Hermes's sessions of its profile that the app (or Hermes's
// own desktop app) started, stored under the source `local`.

/// One session row as the app reads it (`sessionFromJson`), with Hermes's
/// own fields kept.
Map<String, Object?> sessionJson(Map<String, Object?> row) => {
  ...row,
  'id': row['id'] ?? row['session_id'],
  'title': nonEmpty(row['title']),
  'pinned': _flag(row['pinned']),
  'archived': _flag(row['archived']),
  'last_active': row['last_activity_at'] ?? row['started_at'],
};

/// Hermes's sidebar flags read `true` or `1`.
bool _flag(Object? v) => v == true || v == 1;

Future<List<Map<String, Object?>>> _sessions(
  HermesContext ctx,
  String bot, {
  required String archived,
  int limit = 100,
}) async {
  final r = jsonMap(
    await ctx.rest.get(
      '/api/sessions',
      bot: bot,
      query: {
        'source': appChatSource,
        'archived': archived,
        'order': 'recent',
        'limit': '$limit',
      },
    ),
  );
  return jsonMaps(r['sessions']);
}

/// `GET /bots/{id}/hermes/api/sessions`: the bot's chats, most recent first.
Future<HermesResponse> listChatSessions(
  HermesContext ctx,
  HermesRequest req,
) async {
  final bot = await requireChatBot(ctx, req);
  return HermesResponse.json({
    'sessions': [
      for (final s in await _sessions(ctx, bot, archived: 'exclude'))
        sessionJson(s),
    ],
  });
}

/// `POST /bots/{id}/hermes/api/sessions`: a new chat (`session.create`).
Future<HermesResponse> createChatSession(
  HermesContext ctx,
  HermesRequest req,
) async {
  final bot = await requireChatBot(ctx, req);
  final body = req.body is Map ? req.jsonBody : const <String, Object?>{};
  final snap = await HermesChat.of(ctx)
      .create(bot, title: nonEmpty(body['title']));
  final id = snap['session_id'];
  final info = jsonMap(snap['info']);
  return HermesResponse.json({
    'session': {
      'id': id,
      'session_id': id,
      'title': nonEmpty(info['title']),
      'pinned': false,
      'archived': false,
    },
  });
}

Future<Map<String, Object?>> _row(
  HermesContext ctx,
  String bot,
  String sid,
) async => jsonMap(
  await ctx.rest.get('/api/sessions/${Uri.encodeComponent(sid)}', bot: bot),
);

/// `GET /bots/{id}/hermes/api/sessions/{sid}`.
Future<HermesResponse> getChatSession(
  HermesContext ctx,
  HermesRequest req,
) async {
  final bot = await requireChatBot(ctx, req);
  final row = await _row(ctx, bot, req.param('sid'));
  return HermesResponse.json(sessionJson(jsonMap(row['session'] ?? row)));
}

/// Runs a sidebar change or a delete, fenced by the session's current
/// revision and generation as Hermes asks (`mutation_identity_required`);
/// a change that crossed another one is tried once more.
Future<Object?> _fenced(
  HermesContext ctx,
  String bot,
  String sid,
  Future<Object?> Function(Map<String, Object?> fence) call,
) async {
  for (var attempt = 0; ; attempt++) {
    final row = await _row(ctx, bot, sid);
    final s = jsonMap(row['session'] ?? row);
    final fence = <String, Object?>{
      'request_id': randomUuid(),
      'expected_revision': s['runtime_revision'] ?? 0,
      'expected_generation': ?s['runtime_generation'],
    };
    try {
      return await call(fence);
    } on HermesHttpError catch (e) {
      if (e.status == 400 && (e.detail ?? '').contains('already in use')) {
        // Hermes keeps a bot's chat titles unique.
        throw HermesProblem(409, 'title_in_use', e.detail);
      }
      final conflict =
          e.status == 409 &&
          (e.detail ?? '').contains(RegExp('revision|generation'));
      if (!conflict || attempt > 0) rethrow;
    }
  }
}

/// `PATCH /bots/{id}/hermes/api/sessions/{sid}`: title, pinned, archived.
Future<HermesResponse> updateChatSession(
  HermesContext ctx,
  HermesRequest req,
) async {
  final bot = await requireChatBot(ctx, req);
  final sid = req.param('sid');
  final body = req.jsonBody;
  final change = {
    if (body['title'] is String) 'title': (body['title']! as String).trim(),
    if (body['pinned'] is bool) 'pinned': body['pinned'],
    if (body['archived'] is bool) 'archived': body['archived'],
  };
  if (change.isEmpty) {
    throw const HermesProblem(
      400,
      'validation_failed',
      'nothing to change: title, pinned or archived',
    );
  }
  final r = await _fenced(
    ctx,
    bot,
    sid,
    (fence) => ctx.rest.patch(
      '/api/sessions/${Uri.encodeComponent(sid)}',
      bot: bot,
      body: {...change, ...fence, 'profile': bot},
    ),
  );
  final m = jsonMap(r);
  final row = jsonMap(m['session'] ?? m);
  return HermesResponse.json(
    sessionJson({'id': sid, ...change, ...row, ...change}),
  );
}

/// `DELETE /bots/{id}/hermes/api/sessions/{sid}`. Hermes refuses (409)
/// while a turn runs in it.
Future<HermesResponse> deleteChatSession(
  HermesContext ctx,
  HermesRequest req,
) async {
  final bot = await requireChatBot(ctx, req);
  final sid = req.param('sid');
  await _fenced(
    ctx,
    bot,
    sid,
    (fence) => ctx.rest.delete(
      '/api/sessions/${Uri.encodeComponent(sid)}',
      bot: bot,
      query: {for (final e in fence.entries) e.key: '${e.value}'},
    ),
  );
  return const HermesResponse.noContent();
}

/// `GET /bots/{id}/hermes/api/sessions/{sid}/messages`: the transcript,
/// under `data` as the app reads it (`TranscriptRow.listFromJson`).
Future<HermesResponse> listChatMessages(
  HermesContext ctx,
  HermesRequest req,
) async {
  final bot = await requireChatBot(ctx, req);
  final sid = req.param('sid');
  final r = jsonMap(
    await ctx.rest.get(
      '/api/sessions/${Uri.encodeComponent(sid)}/messages',
      bot: bot,
      query: {
        'limit': '${intQuery(req, 'limit', 100, min: 1, max: 500)}',
        'order': req.queryParam('order') == 'oldest' ? 'oldest' : 'latest',
      },
    ),
  );
  final rows = jsonMaps(r['messages'] ?? r['data']);
  return HermesResponse.json({'session_id': sid, 'data': rows});
}

/// `POST /bots/{id}/bot-chat`: the bot's Bot Chat session (Hermes keeps
/// one session per title), made if it has none yet.
Future<HermesResponse> openBotChat(HermesContext ctx, HermesRequest req) async {
  final bot = await requireChatBot(ctx, req);
  final chat = HermesChat.of(ctx);
  final found = await chat.findTitled(bot, botChatTitle);
  final id =
      found ?? (await chat.create(bot, title: botChatTitle))['session_id'];
  return HermesResponse.json({'sessionId': id});
}

/// `GET /bots/{id}/sessions/archived`.
Future<HermesResponse> listArchivedChats(
  HermesContext ctx,
  HermesRequest req,
) async {
  final bot = await requireChatBot(ctx, req);
  return HermesResponse.json({
    'sessions': [
      for (final s in await _sessions(ctx, bot, archived: 'only'))
        if (s['id'] is String)
          {
            'id': s['id'],
            'title': nonEmpty(s['title']),
            'lastActive': isoOf(s['last_activity_at'] ?? s['started_at']),
          },
    ],
  });
}

/// `GET /bots/{id}/sessions/other`: the bot's conversations elsewhere
/// (messaging apps, the terminal, scheduled runs), most recent first.
Future<HermesResponse> listOtherChats(
  HermesContext ctx,
  HermesRequest req,
) async {
  final bot = await requireChatBot(ctx, req);
  final limit = intQuery(req, 'limit', 50, min: 1, max: 100);
  final offset = intQuery(req, 'offset', 0);
  final r = jsonMap(
    await ctx.rest.get(
      '/api/profiles/sessions',
      bot: bot,
      query: {
        'archived': 'exclude',
        'exclude_sources': appChatSource,
        'min_messages': '1',
        'order': 'recent',
        'limit': '$limit',
        'offset': '$offset',
      },
    ),
  );
  final total = r['total'];
  return HermesResponse.json({
    'sessions': [
      for (final s in jsonMaps(r['sessions']))
        if ((s['id'] ?? s['session_id']) is String &&
            s['source'] != appChatSource)
          {
            'id': s['id'] ?? s['session_id'],
            'source': nonEmpty(s['source']) ?? 'unknown',
            'title': nonEmpty(s['title']),
            'preview': nonEmpty(s['preview']),
            'lastActive': isoOf(
              s['last_active'] ?? s['last_activity_at'] ?? s['started_at'],
            ),
            'messageCount': s['message_count'] is int ? s['message_count'] : 0,
          },
    ],
    'hasMore': total is int && offset + limit < total,
  });
}
