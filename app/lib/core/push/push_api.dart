import 'package:companion_api/companion_api.dart';
import 'package:dio/dio.dart';

/// What pressing a notification button came to (spec §7, "When a button press
/// does not apply").
enum ActionResult {
  /// Hermes accepted the answer.
  applied,

  /// The prompt was already answered.
  alreadyResolved,

  /// The prompt ran out: open the app.
  expired,

  /// Hermes could not be reached.
  unreachable,
}

/// The push calls of the app's contract, answered by the Hermes handlers
/// (`backend/push/`).
abstract interface class PushApi {
  /// `PUT /push/registration`. [webpushKeys] (p256dh, auth) is null when the
  /// distributor gave none; pushes are then plain JSON.
  Future<void> register(
    String endpoint, {
    ({String p256dh, String auth})? webpushKeys,
  });

  /// `PUT /push/registration` with `provider: none`.
  Future<void> unregister();

  /// `POST /push/test`; returns the `msgId` the test push will carry.
  Future<String> sendTest();
}

/// [PushApi] over the generated client.
class DioPushApi implements PushApi {
  DioPushApi(Dio dio) : _api = CompanionApi(dio).api;

  final ApiClient _api;

  @override
  Future<void> register(
    String endpoint, {
    ({String p256dh, String auth})? webpushKeys,
  }) => _api.putPushRegistration(
    body: PushRegistrationRequest(
      provider: PushRegistrationRequestProvider.unifiedpush,
      endpoint: endpoint,
      webpushKeys: webpushKeys == null
          ? null
          : PushRegistrationRequestWebpushKeys(
              p256dh: webpushKeys.p256dh,
              auth: webpushKeys.auth,
            ),
    ),
  );

  @override
  Future<void> unregister() => _api.putPushRegistration(
    body: const PushRegistrationRequest(
      provider: PushRegistrationRequestProvider.none,
    ),
  );

  @override
  Future<String> sendTest() async => (await _api.sendTestPush()).msgId;
}
