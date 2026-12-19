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

/// `kind` of a push (spec §7).
enum PushKind {
  approval,
  clarify,
  failure,

  /// A message the bot sent on its own (a scheduled job's result). The text
  /// is fetched with `GET /messages`; a tap opens the chat.
  message,

  /// A task's run has news: a tap opens the task's thread ([taskId]).
  task,

  /// Someone asked to message a bot on a platform (DM pairing): a tap opens
  /// Activity, where Needs you has Approve and Deny.
  pairing,
  test;

  static PushKind? parse(Object? v) {
    for (final k in values) {
      if (k.name == v) return k;
    }
    return null;
  }
}

/// One button on an approval push: a single-use token bound to the item and
/// the choice.
class PushActionToken {
  const PushActionToken({required this.choice, required this.token});

  final ActionChoice choice;
  final String token;
}

/// A push as the companion sends it (`PushPayload`, spec §7, ≤ 3 KB). The
/// preview text is deliberately not carried here: the app renders its own
/// generic words, so a payload can never put a command on the lock screen.
class PushPayload {
  const PushPayload({
    required this.msgId,
    required this.kind,
    this.botId,
    this.inboxItemId,
    this.runId,
    this.expiresAt,
    this.actions = const [],
    this.messageId,
    this.taskId,
  });

  final String msgId;
  final PushKind kind;
  final String? botId;
  final String? inboxItemId;
  final String? runId;
  final DateTime? expiresAt;
  final List<PushActionToken> actions;

  /// On [PushKind.message]: the message, as `GET /messages` numbers it.
  final int? messageId;

  /// On [PushKind.task] and a task's [PushKind.failure]: the task whose
  /// thread to open.
  final String? taskId;

  /// Parses the bytes of a push message. Null when it is not a v1 payload
  /// the app understands (it is then ignored, never half-shown).
  static PushPayload? tryParse(List<int> bytes) {
    try {
      final json = jsonDecode(utf8.decode(bytes));
      if (json is! Map<String, Object?>) return null;
      if (json['v'] != 1) return null;
      final msgId = json['msgId'];
      final kind = PushKind.parse(json['kind']);
      if (msgId is! String || msgId.isEmpty || kind == null) return null;
      final actions = <PushActionToken>[];
      final raw = json['actions'];
      if (raw is List && kind == PushKind.approval) {
        for (final a in raw) {
          if (a is! Map) continue;
          final choice = ActionChoice.parse(a['choice']);
          final token = a['token'];
          if (choice != null && token is String && token.isNotEmpty) {
            actions.add(PushActionToken(choice: choice, token: token));
          }
        }
      }
      final expires = json['expiresAt'];
      return PushPayload(
        msgId: msgId,
        kind: kind,
        botId: _str(json['botId']),
        inboxItemId: _str(json['inboxItemId']),
        runId: _str(json['runId']),
        expiresAt: expires is String ? DateTime.tryParse(expires) : null,
        actions: actions,
        messageId: json['messageId'] is int ? json['messageId'] as int : null,
        taskId: _str(json['taskId']),
      );
    } on FormatException {
      return null;
    }
  }

  static String? _str(Object? v) => v is String && v.isNotEmpty ? v : null;

  String? tokenFor(ActionChoice choice) {
    for (final a in actions) {
      if (a.choice == choice) return a.token;
    }
    return null;
  }
}

/// What a notification carries back to the app when it is tapped or one of
/// its buttons is pressed (the local notification's `payload` string).
///
/// It holds the deep link and, for an approval, the two tokens. They stay on
/// this phone, in the notification, until it is replaced or dismissed.
class NotificationPayload {
  const NotificationPayload({
    this.botId,
    this.itemId,
    this.onceToken,
    this.denyToken,
    this.messageId,
    this.taskId,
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

  /// The Hermes machine the push came from; null for a companion push.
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
  final String? itemId;

  /// Someone asked to message the bot: a tap opens Needs you.
  final bool pairing;

  /// Set for a task's news (or failure): a tap opens the task's thread.
  final String? taskId;

  /// Set for a message the bot sent on its own: a tap opens the chat.
  final int? messageId;
  final String? onceToken;
  final String? denyToken;

  factory NotificationPayload.fromPush(PushPayload p) => NotificationPayload(
    botId: p.botId,
    itemId: p.inboxItemId,
    onceToken: p.tokenFor(ActionChoice.once),
    denyToken: p.tokenFor(ActionChoice.deny),
    messageId: p.kind == PushKind.message ? p.messageId : null,
    taskId: p.taskId,
    pairing: p.kind == PushKind.pairing,
  );

  /// The same link with no tokens: what an outcome notification keeps, so a
  /// tap still opens the card.
  NotificationPayload withoutTokens() => NotificationPayload(
    botId: botId,
    itemId: itemId,
    messageId: messageId,
    taskId: taskId,
    pairing: pairing,
    hermes: hermes,
    sessionId: sessionId,
    hermesKind: hermesKind,
    room: room,
  );

  bool get hasButtons =>
      onceToken != null || denyToken != null || hermesApproval;

  String? tokenFor(ActionChoice c) => switch (c) {
    ActionChoice.once => onceToken,
    ActionChoice.deny => denyToken,
  };

  /// The go_router location a tap opens: the card of an item, the thread
  /// of a task, the chat for a message; null when there is none.
  String? get route {
    if (hermes != null) return _hermesRoute;
    if (pairing) return '/activity';
    if (botId != null && itemId != null) {
      return '/bots/${Uri.encodeComponent(botId!)}/inbox/${Uri.encodeComponent(itemId!)}';
    }
    if (botId != null && taskId != null) {
      return '/bots/${Uri.encodeComponent(botId!)}/tasks/${Uri.encodeComponent(taskId!)}';
    }
    if (messageId == null) return null;
    // A message lands in its bot's Bot Chat.
    return botId == null ? '/chat' : '/bots/${Uri.encodeComponent(botId!)}';
  }

  /// A Hermes push opens the chat it is about; a task's or webhook's result
  /// and a pairing request open Activity; a restart opens the app; a bot's
  /// turn in a room opens the chats, where the rooms are.
  String? get _hermesRoute {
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
    if (itemId != null) 'i': itemId,
    if (onceToken != null) 'o': onceToken,
    if (denyToken != null) 'd': denyToken,
    if (messageId != null) 'm': messageId,
    if (taskId != null) 't': taskId,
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
        itemId: j['i'] as String?,
        onceToken: j['o'] as String?,
        denyToken: j['d'] as String?,
        messageId: j['m'] as int?,
        taskId: j['t'] as String?,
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
