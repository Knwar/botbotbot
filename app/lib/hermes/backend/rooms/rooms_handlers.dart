import 'dart:math';

import '../../hermes_errors.dart';
import '../../rest/hermes_rest.dart';
import '../hermes_backend.dart';
import '../tasks/hermes_json.dart';
import '../tasks/tasks_handlers.dart' show knownBots;

/// Rooms are Hermes's hosted group chats (2 to 6 bots and you), over the
/// socket's `groups.*` methods (as the companion did). Hermes sends no event
/// with the message itself: `groups.changed` says a room moved, and the app
/// reads the log again from its last `seq`.
const roomHandlers = <String, HermesHandler>{
  'GET /rooms': listRooms,
  'POST /rooms': createRoom,
  'DELETE /rooms/{rid}': deleteRoom,
  'GET /rooms/{rid}/messages': listRoomMessages,
  'POST /rooms/{rid}/messages': sendRoomMessage,
};

final _roomId = RegExp(r'^[A-Za-z0-9][A-Za-z0-9._:-]{0,127}$');

/// A bot's handle in a room: the main bot answers to `@hermes`; Hermes
/// handles do not start with `_`.
String handleOf(String bot) =>
    bot == defaultBotId ? 'hermes' : bot.replaceAll('_', '-').toLowerCase();

void _checkRoom(String rid) {
  if (!_roomId.hasMatch(rid)) {
    throw const HermesProblem(404, 'room_not_found', 'no room with this ID');
  }
}

/// A room's bots, by bot id (the root profile is `default`).
List<String> _members(Map<String, Object?> room) => [
  for (final m in objs(room['members'])) ?str(m['profile']),
];

typedef _Message = ({int seq, String? author, String text, String? at});

/// Chat messages, and which bots are mid-turn, from log events.
///
/// Turn events name a bot by its member id (its handle in the room: the main
/// bot is `hermes`); a bot's messages also carry its profile, which is the
/// bot id the app uses.
///
/// A bot's turn that failed (`turn.failed`: its model refused, it ran out
/// of time, its gateway could not take it) is a message from that bot with
/// empty text, so the room shows that it could not answer instead of
/// nothing. A bot's real message is never empty: one with no text is
/// dropped.
({List<_Message> messages, List<String> thinking, int latestSeq}) _readLog(
  List<Map<String, Object?>> events,
) {
  final profiles = <String, String>{
    for (final e in events)
      if (str(e['kind']) == 'message.member')
        ?str(obj(e['payload'])['member_id']): ?str(obj(e['actor'])['profile']),
  };
  String? botOf(Map<String, Object?> payload) {
    if (str(payload['profile']) case final profile?) return profile;
    final id = str(payload['member_id']);
    if (id == null) return null;
    return profiles[id] ?? (id == handleOf(defaultBotId) ? defaultBotId : id);
  }

  final messages = <_Message>[];
  final turns = <String, bool>{};
  var latest = 0;
  for (final e in events) {
    final seq = integer(e['seq']) ?? 0;
    latest = max(latest, seq);
    final kind = str(e['kind']) ?? '';
    final actor = obj(e['actor']);
    final payload = obj(e['payload']);
    final at = isoOf(e['created_at']);
    if (kind == 'message.user') {
      final text = payload['text'] is String ? payload['text']! as String : '';
      messages.add((seq: seq, author: null, text: text, at: at));
    } else if (kind == 'message.member') {
      final text = payload['text'] is String ? payload['text']! as String : '';
      final who = str(actor['profile']) ?? botOf(payload);
      if (who != null) turns[who] = false;
      if (text.trim() == '(pass)' || text.trim().isEmpty) continue;
      messages.add((seq: seq, author: who, text: text, at: at));
    } else if (kind == 'turn.started') {
      if (botOf(payload) case final who?) turns[who] = true;
    } else if (kind == 'turn.failed') {
      if (botOf(payload) case final who?) {
        turns[who] = false;
        messages.add((seq: seq, author: who, text: '', at: at));
      }
    } else if (kind == 'turn.settled' || kind == 'turn.cancelled') {
      if (botOf(payload) case final who?) turns[who] = false;
    }
  }
  return (
    messages: messages,
    thinking: [
      for (final e in turns.entries)
        if (e.value) e.key,
    ],
    latestSeq: latest,
  );
}

Map<String, Object?> _messageJson(_Message m) => {
  'seq': m.seq,
  'author': m.author,
  'text': m.text,
  'at': m.at,
};

Map<String, Object?> _roomJson(Map<String, Object?> room, _Message? last) => {
  'id': str(room['room_id']) ?? '',
  'name': str(room['name']) ?? 'Room',
  'bots': _members(room),
  'createdAt': isoOf(room['created_at']),
  'updatedAt': isoOf(room['updated_at']),
  'latestSeq': integer(room['latest_seq']) ?? 0,
  'lastText': last?.text,
  'lastAuthor': last?.author,
  'lastAt': last?.at,
};

/// `GET /rooms`: open rooms, each with its last message.
Future<HermesResponse> listRooms(HermesContext ctx, HermesRequest req) async {
  final r = await ctx.socket.callMap('groups.list', {'limit': 100});
  final rooms = [
    for (final room in objs(r['rooms']))
      if (room['disbanded_at'] == null) room,
  ];
  return HermesResponse.json(
    await Future.wait([
      for (final room in rooms)
        () async {
          final latest = integer(room['latest_seq']) ?? 0;
          _Message? last;
          try {
            final log = await ctx.socket.callMap('groups.log', {
              'room_id': str(room['room_id']),
              'since_seq': max(0, latest - 12),
              'limit': 50,
            });
            last = _readLog(objs(log['events'])).messages.lastOrNull;
          } on HermesSignedOut {
            rethrow;
          } on HermesException {
            last = null;
          }
          return _roomJson(room, last);
        }(),
    ]),
  );
}

final _random = Random.secure();

String _uuid() {
  final b = [for (var i = 0; i < 16; i++) _random.nextInt(256)];
  b[6] = (b[6] & 0x0f) | 0x40;
  b[8] = (b[8] & 0x3f) | 0x80;
  final h = [for (final x in b) x.toRadixString(16).padLeft(2, '0')].join();
  return '${h.substring(0, 8)}-${h.substring(8, 12)}-${h.substring(12, 16)}-'
      '${h.substring(16, 20)}-${h.substring(20)}';
}

/// `POST /rooms`: 2 to 6 bots of this machine.
Future<HermesResponse> createRoom(HermesContext ctx, HermesRequest req) async {
  final b = req.jsonBody;
  final name = b['name'] is String ? (b['name']! as String).trim() : '';
  if (name.isEmpty || name.length > 200) {
    throw const HermesProblem(
      400,
      'validation_failed',
      'name must be 1 to 200 characters',
    );
  }
  final bots = <String>{
    for (final x in b['bots'] is List ? b['bots']! as List : const [])
      if (x is String) x,
  }.toList();
  if (bots.length < 2 || bots.length > 6) {
    throw const HermesProblem(
      400,
      'validation_failed',
      'a room has 2 to 6 bots',
    );
  }
  final known = await knownBots(ctx);
  for (final bot in bots) {
    if (!known.contains(bot)) {
      throw const HermesProblem(404, 'bot_not_found', 'no bot with this ID');
    }
  }
  final names = await _displayNames(ctx);
  final r = await ctx.socket.callMap('groups.create', {
    'room_id': 'room-${_uuid()}',
    'name': name,
    'members': [
      for (final bot in bots)
        {
          'member_id': handleOf(bot),
          'profile': bot,
          'handle': handleOf(bot),
          'display_name': names[bot] ?? bot,
        },
    ],
  });
  return HermesResponse.json(_roomJson(obj(r['room']), null), status: 201);
}

Future<Map<String, String>> _displayNames(HermesContext ctx) async {
  final r = await ctx.socket.callMap('profiles.list', {
    'include_sessions': false,
  });
  return {
    for (final p in objs(r['profiles']))
      (p['is_default'] == true ? defaultBotId : str(p['name']) ?? ''): ?str(
        p['display_name'],
      ),
  };
}

/// `GET /rooms/{rid}/messages?since=`: what was said after `since`.
Future<HermesResponse> listRoomMessages(
  HermesContext ctx,
  HermesRequest req,
) async {
  final rid = req.param('rid');
  _checkRoom(rid);
  final from = max(0, int.tryParse(req.queryParam('since') ?? '') ?? 0);
  final events = <Map<String, Object?>>[];
  var since = from;
  for (var page = 0; page < 10; page++) {
    final r = await _roomCall(ctx, 'groups.log', {
      'room_id': rid,
      'since_seq': since,
      'limit': 500,
    });
    final batch = objs(r['events']);
    events.addAll(batch);
    final cursor = integer(r['cursor']) ?? integer(r['latest_seq']) ?? since;
    if (r['has_more'] != true || batch.isEmpty || cursor <= since) break;
    since = cursor;
  }
  final log = _readLog(events);
  return HermesResponse.json({
    'messages': [for (final m in log.messages) _messageJson(m)],
    'thinking': log.thinking,
    'latestSeq': max(log.latestSeq, from),
  });
}

/// `POST /rooms/{rid}/messages`: you say something to the room.
Future<HermesResponse> sendRoomMessage(
  HermesContext ctx,
  HermesRequest req,
) async {
  final rid = req.param('rid');
  _checkRoom(rid);
  final text = req.jsonBody['text'];
  if (text is! String || text.trim().isEmpty || text.length > 16000) {
    throw const HermesProblem(
      400,
      'validation_failed',
      'text must be 1 to 16000 characters',
    );
  }
  final eventId = _uuid();
  final r = await _roomCall(ctx, 'groups.send', {
    'room_id': rid,
    'event_id': eventId,
    'payload': {'text': text, 'thread_id': eventId},
  });
  final e = obj(r['event']);
  return HermesResponse.json({
    'seq': integer(e['seq']) ?? 0,
    'author': null,
    'text': text,
    'at': isoOf(e['created_at']),
  }, status: 201);
}

/// `DELETE /rooms/{rid}`: Hermes stops the room's work, then disbands it.
Future<HermesResponse> deleteRoom(HermesContext ctx, HermesRequest req) async {
  final rid = req.param('rid');
  _checkRoom(rid);
  await _roomCall(ctx, 'groups.disband', {
    'room_id': rid,
    'cancel_id': _uuid(),
  });
  return const HermesResponse.noContent();
}

/// A `groups.*` call on one room; Hermes's "no such room" is a 404.
Future<Map<String, Object?>> _roomCall(
  HermesContext ctx,
  String method,
  Map<String, Object?> params,
) async {
  try {
    return await ctx.socket.callMap(method, params);
  } on HermesRpcError catch (e) {
    final data = obj(e.data);
    final reason = str(data['reason']) ?? e.message;
    if (reason.contains('not_found') || reason.contains('unknown_room')) {
      throw const HermesProblem(404, 'room_not_found', 'no room with this ID');
    }
    rethrow;
  }
}
