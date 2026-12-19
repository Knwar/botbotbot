import 'dart:ui';

import 'package:flutter/widgets.dart' show basicLocaleListResolution;
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

import '../../core/auth/device_token_store.dart';
import '../../core/push/notification_actions.dart';
import '../../core/push/push_api.dart';
import '../../core/push/push_payload.dart';
import '../../core/push/push_service.dart';
import '../../hermes/push/hermes_push_message.dart';
import '../../l10n/gen/app_localizations.dart';
import 'bot_pictures.dart';
import 'local_notifier.dart';

/// The words of every push notification (from ARB). Generic on purpose: a
/// notification can show on the lock screen, so none of it comes from the
/// item (spec §7).
class PushNotificationStrings {
  const PushNotificationStrings({
    required this.channelName,
    required this.title,
    required this.approvalBody,
    required this.clarifyBody,
    required this.failureBody,
    required this.testTitle,
    required this.testBody,
    required this.allowOnce,
    required this.deny,
    required this.allowed,
    required this.denied,
    required this.alreadyAnswered,
    required this.expired,
    required this.unreachable,
    required this.messagesChannelName,
    required this.messageTitle,
    required this.messageBody,
    required this.taskTitle,
    required this.taskBody,
    required this.pairingTitle,
    required this.pairingBody,
    required this.answer,
    required this.answerHint,
    required this.answered,
    required this.replyFailedBody,
    required this.inputBody,
    required this.systemTitle,
    required this.systemBody,
    required this.creditsBody,
  });

  final String channelName;
  final String title;
  final String approvalBody;
  final String clarifyBody;
  final String failureBody;
  final String testTitle;
  final String testBody;
  final String allowOnce;
  final String deny;
  final String allowed;
  final String denied;
  final String alreadyAnswered;
  final String expired;
  final String unreachable;
  final String messagesChannelName;
  final String messageTitle;
  final String messageBody;
  final String taskTitle;
  final String taskBody;
  final String pairingTitle;
  final String pairingBody;
  final String answer;
  final String answerHint;
  final String answered;
  final String replyFailedBody;
  final String inputBody;
  final String systemTitle;
  final String systemBody;
  final String creditsBody;

  factory PushNotificationStrings.fromL10n(AppLocalizations l) =>
      PushNotificationStrings(
        channelName: l.notificationChannelApprovals,
        title: l.notificationPendingTitle,
        approvalBody: l.notificationPendingApprovalBody,
        clarifyBody: l.notificationPendingClarifyBody,
        failureBody: l.notificationFailureBody,
        testTitle: l.notificationTestTitle,
        testBody: l.notificationTestBody,
        allowOnce: l.notificationActionAllowOnce,
        deny: l.notificationActionDeny,
        allowed: l.notificationOutcomeAllowed,
        denied: l.notificationOutcomeDenied,
        alreadyAnswered: l.notificationOutcomeAlreadyAnswered,
        expired: l.notificationOutcomeExpired,
        unreachable: l.notificationOutcomeUnreachable,
        messagesChannelName: l.notificationChannelMessages,
        messageTitle: l.notificationMessageTitle,
        messageBody: l.notificationMessageBody,
        taskTitle: l.tasksNotificationTitle,
        taskBody: l.tasksNotificationBody,
        pairingTitle: l.messagingNotificationPairingTitle,
        pairingBody: l.messagingNotificationPairingBody,
        answer: l.notificationActionAnswer,
        answerHint: l.notificationAnswerHint,
        answered: l.notificationOutcomeAnswered,
        replyFailedBody: l.notificationReplyFailedBody,
        inputBody: l.notificationInputBody,
        systemTitle: l.notificationSystemTitle,
        systemBody: l.notificationSystemBody,
        creditsBody: l.notificationCreditsBody,
      );

  /// The phone's own language, for the background isolate (no widget tree).
  factory PushNotificationStrings.forDevice() =>
      PushNotificationStrings.fromL10n(
        lookupAppLocalizations(
          basicLocaleListResolution(
            PlatformDispatcher.instance.locales,
            AppLocalizations.supportedLocales,
          ),
        ),
      );
}

const _testNotificationId = 1;

/// The approvals channel with generic words, so the lock screen may show them
/// in full (they say nothing about the item).
AndroidNotificationDetails androidDetails(
  PushNotificationStrings strings, {
  List<AndroidNotificationAction> actions = const [],
  bool silent = false,
  String? picture,
}) => AndroidNotificationDetails(
  approvalsChannelId,
  strings.channelName,
  importance: Importance.high,
  priority: Priority.high,
  visibility: NotificationVisibility.public,
  category: AndroidNotificationCategory.reminder,
  silent: silent,
  actions: actions,
  largeIcon: botLargeIcon(picture),
);

/// The bot's picture (a PNG from the picture cache) as a notification's
/// large icon; none without one.
AndroidBitmap<Object>? botLargeIcon(String? picture) =>
    picture == null ? null : FilePathAndroidBitmap(picture);

/// Messages the bot sent on its own: their own channel, at default
/// importance (they are news, not a request waiting on the user).
const messagesChannelId = 'messages';

AndroidNotificationDetails messageDetails(
  PushNotificationStrings strings, {
  String? picture,
}) => AndroidNotificationDetails(
  messagesChannelId,
  strings.messagesChannelName,
  importance: Importance.defaultImportance,
  priority: Priority.defaultPriority,
  visibility: NotificationVisibility.public,
  category: AndroidNotificationCategory.message,
  largeIcon: botLargeIcon(picture),
);

/// What shows for an item push. Built only from the app's own strings and the
/// ids the push carries: never from anything describing the item.
class ItemNotification {
  const ItemNotification({
    required this.id,
    required this.title,
    required this.body,
    required this.android,
    required this.payload,
  });

  final int id;
  final String title;
  final String body;
  final AndroidNotificationDetails android;
  final String payload;
}

/// [picture] is the bot's picture (a PNG path), shown as the large icon.
ItemNotification describeItemNotification(
  PushNotificationStrings strings,
  PushPayload push, {
  String? picture,
}) {
  final target = NotificationPayload.fromPush(push);
  if (push.kind == PushKind.message) {
    return ItemNotification(
      id: notificationIdFor('message:${push.messageId ?? push.msgId}'),
      title: strings.messageTitle,
      body: strings.messageBody,
      android: messageDetails(strings, picture: picture),
      payload: target.encode(),
    );
  }
  if (push.kind == PushKind.task) {
    // News, like a message: the messages channel; a tap opens the thread.
    return ItemNotification(
      id: notificationIdFor('task:${push.taskId ?? ''}:${push.msgId}'),
      title: strings.taskTitle,
      body: strings.taskBody,
      android: messageDetails(strings, picture: picture),
      payload: target.encode(),
    );
  }
  if (push.kind == PushKind.pairing) {
    // Someone waits to be let in: the approvals channel, no buttons (who it
    // is shows only in the app); a tap opens Needs you.
    return ItemNotification(
      id: notificationIdFor('pairing:${push.botId ?? ''}'),
      title: strings.pairingTitle,
      body: strings.pairingBody,
      android: androidDetails(strings, picture: picture),
      payload: target.encode(),
    );
  }
  final buttons = push.kind == PushKind.approval && target.hasButtons;
  return ItemNotification(
    id: notificationIdFor(push.inboxItemId ?? push.msgId),
    title: strings.title,
    body: switch (push.kind) {
      PushKind.approval => strings.approvalBody,
      PushKind.clarify => strings.clarifyBody,
      _ => strings.failureBody,
    },
    android: androidDetails(
      strings,
      picture: picture,
      actions: [
        if (buttons && target.onceToken != null)
          // Allow needs the phone unlocked: it opens the app, which presses
          // the button (spec §7). The plugin has no "authentication
          // required" flag for Android actions.
          AndroidNotificationAction(
            NotificationActionIds.allowOnce,
            strings.allowOnce,
            showsUserInterface: true,
            cancelNotification: false,
          ),
        if (buttons && target.denyToken != null)
          // Refusing is always safe: no unlock, no app.
          AndroidNotificationAction(
            NotificationActionIds.deny,
            strings.deny,
            showsUserInterface: false,
            cancelNotification: false,
          ),
      ],
    ),
    payload: target.encode(),
  );
}

/// What shows for a push from a Hermes machine. Its words are the sealed
/// preview Hermes wrote (opened on this phone; the relay and ntfy never see
/// them), so the notification is private on the lock screen. When the
/// preview did not open, the app's own generic words.
///
/// Grouped per bot ([AndroidNotificationDetails.groupKey]); one
/// notification per chat for replies and results, one per prompt for
/// approvals and questions.
ItemNotification describeHermesNotification(
  PushNotificationStrings strings,
  HermesPushMessage m, {
  String? picture,
}) {
  final target = NotificationPayload.fromHermes(m);
  final chat = m.threadId ?? m.sessionId ?? '';
  final key = switch (m.kind) {
    HermesPushKind.approval ||
    HermesPushKind.clarify ||
    HermesPushKind.input => 'prompt:${m.requestId ?? m.eventId ?? chat}',
    HermesPushKind.pairing => 'pairing:${m.requestId ?? ''}',
    HermesPushKind.system => 'system',
    _ => 'chat:$chat',
  };
  final (title, body) = switch (m.kind) {
    HermesPushKind.approval => (strings.title, strings.approvalBody),
    HermesPushKind.clarify => (strings.title, strings.clarifyBody),
    HermesPushKind.input => (strings.title, strings.inputBody),
    HermesPushKind.failure => (strings.title, strings.replyFailedBody),
    HermesPushKind.pairing => (strings.pairingTitle, strings.pairingBody),
    HermesPushKind.delivery => (strings.taskTitle, strings.taskBody),
    HermesPushKind.system => (strings.systemTitle, strings.systemBody),
    HermesPushKind.credits => (strings.title, strings.creditsBody),
    _ => (strings.messageTitle, strings.messageBody),
  };
  final shownBody = m.opened ? (m.body ?? body) : body;
  final approval = target.hermesApproval;
  return ItemNotification(
    id: notificationIdFor('hermes:${m.address}:${m.bot}:$key'),
    title: m.opened ? (m.title ?? title) : title,
    body: shownBody,
    android: AndroidNotificationDetails(
      m.kind.waitsOnYou ? approvalsChannelId : messagesChannelId,
      m.kind.waitsOnYou ? strings.channelName : strings.messagesChannelName,
      importance: m.kind.waitsOnYou
          ? Importance.high
          : Importance.defaultImportance,
      priority: m.kind.waitsOnYou ? Priority.high : Priority.defaultPriority,
      // Hermes's own words (a command, a reply) are not for the lock screen.
      visibility: m.opened
          ? NotificationVisibility.private
          : NotificationVisibility.public,
      category: m.kind.waitsOnYou
          ? AndroidNotificationCategory.reminder
          : AndroidNotificationCategory.message,
      subText: m.opened ? m.subtitle : null,
      styleInformation: BigTextStyleInformation(shownBody),
      groupKey: hermesGroupKey(m.address, m.bot),
      largeIcon: botLargeIcon(picture),
      actions: [
        if (approval) ...[
          // Allow needs the phone unlocked: it opens the app.
          AndroidNotificationAction(
            NotificationActionIds.allowOnce,
            strings.allowOnce,
            showsUserInterface: true,
            cancelNotification: false,
          ),
          AndroidNotificationAction(
            NotificationActionIds.deny,
            strings.deny,
            showsUserInterface: false,
            cancelNotification: false,
          ),
        ],
        if (target.hermesQuestion)
          AndroidNotificationAction(
            NotificationActionIds.answer,
            strings.answer,
            showsUserInterface: false,
            cancelNotification: false,
            inputs: [AndroidNotificationActionInput(label: strings.answerHint)],
          ),
      ],
    ),
    payload: target.encode(),
  );
}

/// One notification group per bot of a Hermes machine.
String hermesGroupKey(String address, String bot) => 'hermes:$address:$bot';

/// Shows pushes with flutter_local_notifications. No Google libraries.
class LocalPushNotifier implements PushNotifier {
  LocalPushNotifier(
    this._plugin,
    this._strings, {
    this._pictures = BotPictureCache.lookup,
  });

  final FlutterLocalNotificationsPlugin _plugin;
  final PushNotificationStrings _strings;
  final BotPictureLookup _pictures;

  /// The bot's cached picture; null when it has none (or cannot be read).
  Future<String?> _picture(String? botId) async {
    if (botId == null) return null;
    try {
      return await _pictures(botId);
    } on Object {
      return null;
    }
  }

  /// Initialises the plugin. [onResponse] runs in the app's isolate;
  /// [onBackgroundResponse] must be a top-level `@pragma('vm:entry-point')`
  /// function (it runs in its own isolate when the app is closed).
  static Future<LocalPushNotifier> create(
    PushNotificationStrings strings, {
    DidReceiveNotificationResponseCallback? onResponse,
    DidReceiveBackgroundNotificationResponseCallback? onBackgroundResponse,
  }) async {
    final plugin = FlutterLocalNotificationsPlugin();
    await plugin.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
      ),
      onDidReceiveNotificationResponse: onResponse,
      onDidReceiveBackgroundNotificationResponse: onBackgroundResponse,
    );
    return LocalPushNotifier(plugin, strings);
  }

  FlutterLocalNotificationsPlugin get plugin => _plugin;

  AndroidNotificationDetails _details({bool silent = false}) =>
      androidDetails(_strings, silent: silent);

  @override
  Future<void> showItem(PushPayload push) async {
    final n = describeItemNotification(
      _strings,
      push,
      picture: await _picture(push.botId),
    );
    return _plugin.show(
      id: n.id,
      title: n.title,
      body: n.body,
      notificationDetails: NotificationDetails(android: n.android),
      payload: n.payload,
    );
  }

  @override
  Future<void> showHermes(HermesPushMessage push) async {
    final picture = await _picture(push.bot);
    final n = describeHermesNotification(_strings, push, picture: picture);
    await _plugin.show(
      id: n.id,
      title: n.title,
      body: n.body,
      notificationDetails: NotificationDetails(android: n.android),
      payload: n.payload,
    );
    // The group's summary, so the bot's notifications fold together.
    final group = hermesGroupKey(push.address, push.bot);
    await _plugin.show(
      id: notificationIdFor('$group:summary'),
      title: null,
      body: null,
      notificationDetails: NotificationDetails(
        android: AndroidNotificationDetails(
          push.kind.waitsOnYou ? approvalsChannelId : messagesChannelId,
          push.kind.waitsOnYou
              ? _strings.channelName
              : _strings.messagesChannelName,
          groupKey: group,
          setAsGroupSummary: true,
          silent: true,
          largeIcon: botLargeIcon(picture),
        ),
      ),
    );
  }

  @override
  Future<void> requestPermission() async {
    await _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >()
        ?.requestNotificationsPermission();
  }

  @override
  Future<void> showTest() => _plugin.show(
    id: _testNotificationId,
    title: _strings.testTitle,
    body: _strings.testBody,
    notificationDetails: NotificationDetails(android: _details()),
  );

  @override
  Future<void> showOutcome(
    NotificationPayload target,
    ActionChoice? choice,
    ActionResult result,
  ) async {
    final itemId = target.itemId;
    final picture = await _picture(target.botId);
    final hermes = target.hermes;
    return _plugin.show(
      id: hermes != null
          ? notificationIdFor(
              'hermes:$hermes:${target.botId}:prompt:${target.requestId}',
            )
          : notificationIdFor(itemId ?? 'unknown'),
      title: _strings.title,
      body: switch (result) {
        ActionResult.applied => switch (choice) {
          ActionChoice.once => _strings.allowed,
          ActionChoice.deny => _strings.denied,
          null => _strings.answered,
        },
        ActionResult.alreadyResolved => _strings.alreadyAnswered,
        ActionResult.expired => _strings.expired,
        ActionResult.unreachable => _strings.unreachable,
      },
      notificationDetails: NotificationDetails(
        android: androidDetails(_strings, silent: true, picture: picture),
      ),
      // No tokens any more: a tap still opens the card.
      payload: target.withoutTokens().encode(),
    );
  }
}

/// The body of the app-closed button handler. Android starts a new isolate
/// for a button that does not open the app (Deny, Answer), so this builds
/// what it needs from storage: the server URL, and no device token (the
/// action token is the credential). A Hermes push answers on a short socket
/// with the machine's stored sign-in.
@pragma('vm:entry-point')
Future<void> pushNotificationBackgroundResponse(
  NotificationResponse response,
) async {
  final baseUrl = await ServerStore().readUrl();
  final notifier = await LocalPushNotifier.create(
    PushNotificationStrings.forDevice(),
  );
  await NotificationActions(
    notifier: notifier,
    redeemer: baseUrl == null ? null : ActionRedeemer(baseUrl),
    open: (_) {},
  ).handle(
    actionId: response.actionId,
    payload: response.payload,
    input: response.input,
  );
}
