import 'package:flutter_local_notifications/flutter_local_notifications.dart';

import '../db/app_database.dart';
import 'background_sync.dart';

/// The user-visible strings of a pending-item notification (from ARB).
class PendingNotificationStrings {
  const PendingNotificationStrings({
    required this.channelName,
    required this.title,
    required this.approvalBody,
    required this.clarifyBody,
  });

  final String channelName;
  final String title;
  final String approvalBody;
  final String clarifyBody;
}

/// A stable notification ID for an inbox item, so the push handler and
/// background sync replace each other's notification instead of stacking.
/// (FNV-1a, 31 bits; `String.hashCode` is not stable across runs.)
int notificationIdFor(String itemId) {
  var h = 0x811c9dc5;
  for (final c in itemId.codeUnits) {
    h ^= c;
    h = (h * 0x01000193) & 0xffffffff;
  }
  return h & 0x7fffffff;
}

/// The deep link a tap on an item's notification opens (go_router).
String inboxItemRoute(InboxItem item) => '/bots/${item.botId}/inbox/${item.id}';

const approvalsChannelId = 'approvals';

/// The Android details of a background-sync notification: the high-importance
/// approvals channel, generic lock-screen text, no full-screen intent and
/// **no actions**.
AndroidNotificationDetails pendingItemAndroidDetails(
  PendingNotificationStrings s,
) => AndroidNotificationDetails(
  approvalsChannelId,
  s.channelName,
  importance: Importance.high,
  priority: Priority.high,
  visibility: NotificationVisibility.public,
  category: AndroidNotificationCategory.reminder,
  actions: const [],
);

class LocalNotificationsNotifier implements PendingItemNotifier {
  LocalNotificationsNotifier(this._plugin, this._strings);

  final FlutterLocalNotificationsPlugin _plugin;
  final PendingNotificationStrings _strings;

  static Future<LocalNotificationsNotifier> create(
    PendingNotificationStrings strings,
  ) async {
    final plugin = FlutterLocalNotificationsPlugin();
    await plugin.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
      ),
    );
    return LocalNotificationsNotifier(plugin, strings);
  }

  @override
  Future<void> notifyPending(InboxItem item) => _plugin.show(
    id: notificationIdFor(item.id),
    title: _strings.title,
    body: item.kind == 'clarify' ? _strings.clarifyBody : _strings.approvalBody,
    notificationDetails: NotificationDetails(
      android: pendingItemAndroidDetails(_strings),
    ),
    payload: inboxItemRoute(item),
  );
}
