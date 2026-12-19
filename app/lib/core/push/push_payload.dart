import 'dart:convert';

import '../../hermes/push/hermes_push_message.dart';

/// The `choice` of a notification button. "Always allow" is never offered
/// (spec §7).
enum ActionChoice {
  once('once'),
  deny('deny');

  const ActionChoice(this.wire);
  final String wire;

  static ActionChoice? parse(Object? v) {
    for (final c in values) {
      if (c.wire == v) return c;
    }
    return null;
  }
}

/// What a notification carries back to the app when it is tapped or one of
/// its buttons is pressed (the local notification's `payload` string): the
/// Hermes machine, bot, chat and prompt it is about.
class NotificationPayload {
  const NotificationPayload({
    this.botId,
    this.pairing = false,
    this.hermes,
    this.sessionId,
    this.requestId,
    this.hermesKind,
    this.answersWithText = false,
    this.room = false,
  });

  /// A push from a Hermes machine: [hermes] is its address, [sessionId] the
  /// chat and [requestId] the prompt an approval or question is answered
  /// with (on Hermes's socket, not with a token).
  factory NotificationPayload.fromHermes(HermesPushMessage m) =>
      NotificationPayload(
        botId: m.bot,
        hermes: m.address,
        sessionId: m.sessionId,
        requestId: m.requestId,
        hermesKind: m.kind.name,
        answersWithText: m.answersWithText,
        pairing: m.kind == HermesPushKind.pairing,
        room: m.fromRoom,
      );

  /// The Hermes machine the push came from; null for a notification an
  /// older app showed (a tap then opens nothing).
  final String? hermes;
  final String? sessionId;
  final String? requestId;

  /// [HermesPushKind.name].
  final String? hermesKind;

  /// A question that takes a typed answer from the notification.
  final bool answersWithText;

  /// A bot's turn in a group room; the push does not say which room.
  final bool room;

  /// An approval that can be answered from the notification.
  bool get hermesApproval =>
      hermes != null &&
      hermesKind == HermesPushKind.approval.name &&
      sessionId != null &&
      requestId != null;

  /// A question that can be answered from the notification.
  bool get hermesQuestion =>
      hermes != null &&
      answersWithText &&
      sessionId != null &&
      requestId != null;

  final String? botId;

  /// Someone asked to message the bot: a tap opens Needs you.
  final bool pairing;

  /// The same link with nothing to answer: what an outcome notification
  /// keeps, so a tap still opens the chat.
  NotificationPayload withoutButtons() => NotificationPayload(
    botId: botId,
    pairing: pairing,
    hermes: hermes,
    sessionId: sessionId,
    hermesKind: hermesKind,
    room: room,
  );

  bool get hasButtons => hermesApproval;

  /// The go_router location a tap opens, null when there is none. A push
  /// opens the chat it is about; a task's or webhook's result and a pairing
  /// request open Activity; a restart opens the app; a bot's turn in a room
  /// opens the chats, where the rooms are.
  String? get route {
    if (hermes == null) return null;
    final bot = botId;
    if (room && !hermesApproval && !hermesQuestion) return '/chat';
    switch (hermesKind) {
      case 'delivery' || 'pairing':
        return '/activity';
      case 'system' || 'credits' || 'test':
        return null;
    }
    if (bot == null) return null;
    final path = '/bots/${Uri.encodeComponent(bot)}';
    final s = sessionId;
    return s == null
        ? path
        : Uri(path: path, queryParameters: {'session': s}).toString();
  }

  String encode() => jsonEncode({
    if (botId != null) 'b': botId,
    if (pairing) 'p': 1,
    'h': ?hermes,
    's': ?sessionId,
    'r': ?requestId,
    'k': ?hermesKind,
    if (answersWithText) 'a': 1,
    if (room) 'g': 1,
  });

  static NotificationPayload? tryDecode(String? s) {
    if (s == null || s.isEmpty) return null;
    try {
      final j = jsonDecode(s);
      if (j is! Map) return null;
      return NotificationPayload(
        botId: j['b'] as String?,
        pairing: j['p'] == 1,
        hermes: j['h'] as String?,
        sessionId: j['s'] as String?,
        requestId: j['r'] as String?,
        hermesKind: j['k'] as String?,
        answersWithText: j['a'] == 1,
        room: j['g'] == 1,
      );
    } on FormatException {
      return null;
    } on TypeError {
      return null;
    }
  }
}
