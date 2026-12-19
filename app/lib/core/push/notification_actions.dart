import '../../hermes/push/prompt_answer.dart';
import 'push_api.dart';
import 'push_payload.dart';
import 'push_service.dart';

/// The ids of the buttons on a notification.
abstract final class NotificationActionIds {
  static const allowOnce = 'allow_once';
  static const deny = 'deny';

  /// A typed answer to a Hermes question (the notification's reply field).
  static const answer = 'answer';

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
    PromptAnswerer? answerer,
  }) : answerer = answerer ?? PromptAnswerer();

  final PushNotifier notifier;

  /// `POST /actions/{token}`; null when this phone is not paired.
  final ActionRedeemer? redeemer;

  /// Answers a Hermes push's approval or question on Hermes's socket.
  final PromptAnswerer answerer;

  /// Opens a go_router location in the app (a no-op in the background
  /// isolate: the tap itself starts the app, which then reads the launch
  /// details).
  final void Function(String route) open;

  /// [actionId] is null for a plain tap; [input] is the typed answer of the
  /// answer button.
  Future<void> handle({
    required String? actionId,
    required String? payload,
    String? input,
  }) async {
    final target = NotificationPayload.tryDecode(payload);
    if (target == null) return;
    if (target.hermes != null) return _hermes(target, actionId, input);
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

  /// A Hermes push: Allow once and Deny answer the approval, Answer sends
  /// the typed text; a tap opens the chat. Never queued.
  Future<void> _hermes(
    NotificationPayload target,
    String? actionId,
    String? input,
  ) async {
    final route = target.route;
    final address = target.hermes!;
    final session = target.sessionId;
    final request = target.requestId;
    final choice = NotificationActionIds.choiceOf(actionId);
    if (choice != null && target.hermesApproval) {
      final result = await answerer.approve(
        address: address,
        sessionId: session!,
        requestId: request!,
        choice: choice.wire,
      );
      await notifier.showOutcome(target, choice, result);
      if (choice == ActionChoice.once && route != null) open(route);
      return;
    }
    final text = input?.trim() ?? '';
    if (actionId == NotificationActionIds.answer &&
        target.hermesQuestion &&
        text.isNotEmpty) {
      final result = await answerer.answer(
        address: address,
        sessionId: session!,
        requestId: request!,
        text: text,
      );
      await notifier.showOutcome(target, null, result);
      return;
    }
    if (route != null) open(route);
  }
}
