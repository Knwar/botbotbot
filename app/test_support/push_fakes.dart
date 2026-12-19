import 'package:botbotbot/hermes/push/hermes_push_message.dart';
import 'package:botbotbot/core/push/push_api.dart';
import 'package:botbotbot/core/push/push_payload.dart';
import 'package:botbotbot/core/push/push_service.dart';
import 'package:botbotbot/core/push/push_transport.dart';

/// Records what would have been shown.
class FakePushNotifier implements PushNotifier {
  final shown = <PushPayload>[];
  final hermes = <HermesPushMessage>[];
  var tests = 0;
  final outcomes = <(NotificationPayload, ActionChoice?, ActionResult)>[];

  @override
  Future<void> requestPermission() async {}

  @override
  Future<void> showItem(PushPayload push) async => shown.add(push);

  @override
  Future<void> showTest() async => tests++;

  @override
  Future<void> showHermes(HermesPushMessage push) async => hermes.add(push);

  @override
  Future<void> showOutcome(
    NotificationPayload target,
    ActionChoice? choice,
    ActionResult result,
  ) async => outcomes.add((target, choice, result));
}

/// A phone with the given distributor apps installed and none chosen.
class FakePushTransport implements PushTransport {
  FakePushTransport([this.installed = const []]);

  final List<String> installed;
  PushTransportEvents? events;

  @override
  Future<bool> init(PushTransportEvents e) async {
    events = e;
    return false;
  }

  @override
  Future<List<String>> distributors() async => installed;

  @override
  Future<String?> currentDistributor() async => null;

  @override
  Future<void> saveDistributor(String d) async {}

  @override
  Future<void> register() async {}

  @override
  Future<void> unregister() async {}
}

/// A push service for screens that only pass through push setup.
PushService fakePushService() => PushService(
  transport: FakePushTransport(),
  api: () => null,
  notifier: FakePushNotifier(),
);
