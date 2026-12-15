import 'push_api.dart';
import 'push_payload.dart';
import 'push_service.dart';

/// The ids of the two buttons on an approval notification.
abstract final class NotificationActionIds {
  static const allowOnce = 'allow_once';
  static const deny = 'deny';

  static ActionChoice? choiceOf(String? id) => switch (id) {
    allowOnce => ActionChoice.once,
    deny => ActionChoice.deny,
    _ => null,
  };
}

/// What happens when a notification is tapped or one of its buttons pressed
/// (spec §7, §8). The same code runs in the app and in the background isolate
/// Android starts for a button press while the app is closed.
class NotificationActions {
  NotificationActions({
    required this.notifier,
    required this.redeemer,
    required this.open,
  });

  final PushNotifier notifier;

  /// `POST /actions/{token}`; null when this phone is not paired.
  final ActionRedeemer? redeemer;

  /// Opens a go_router location in the app (a no-op in the background
  /// isolate: the tap itself starts the app, which then reads the launch
  /// details).
  final void Function(String route) open;

  /// [actionId] is null for a plain tap.
  Future<void> handle({
    required String? actionId,
    required String? payload,
  }) async {
    final target = NotificationPayload.tryDecode(payload);
    if (target == null) return;
    final choice = NotificationActionIds.choiceOf(actionId);
    final route = target.route;
    if (choice == null) {
      // A tap opens the card, where the outbox handles retries.
      if (route != null) open(route);
      return;
    }
    final token = target.tokenFor(choice);
    final r = redeemer;
    if (token == null || r == null) {
      if (route != null) open(route);
      return;
    }
    // Not queued: if it does not go through now, the moment has passed.
    final result = await r.redeem(token);
    await notifier.showOutcome(target, choice, result);
    // Allow once started the app (it needs the phone unlocked): show where
    // the answer went.
    if (choice == ActionChoice.once && route != null) open(route);
  }
}
