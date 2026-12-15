import 'package:companion_api/companion_api.dart';
import 'package:dio/dio.dart';

/// What pressing a notification button came to (spec §7, "When a button press
/// does not apply").
enum ActionResult {
  /// Hermes accepted the answer.
  applied,

  /// The item (or the token's sibling) was already answered.
  alreadyResolved,

  /// The token or the item ran out, or the token is not known: open the app.
  expired,

  /// The companion could not be reached, or answered 5xx, after one retry.
  unreachable,
}

/// The companion's push calls that need the phone's device token.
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

  /// `POST /push/ack`.
  Future<void> ack(String msgId);
}

/// [PushApi] over the generated client and the authenticated dio.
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

  @override
  Future<void> ack(String msgId) =>
      _api.ackPush(body: AckPushRequest(msgId: msgId));
}

/// Presses a notification button: `POST /actions/{token}`.
///
/// The token is the credential, so this uses a plain dio with no device
/// token. It **never queues**: a stale approval must not be applied once the
/// moment has passed. One retry on a network error or 5xx, then
/// [ActionResult.unreachable].
class ActionRedeemer {
  ActionRedeemer(
    String baseUrl, {
    Dio? dio,
    this.retryDelay = const Duration(seconds: 1),
  }) : _api = CompanionApi(
         dio ??
             Dio(
               BaseOptions(
                 baseUrl: baseUrl,
                 connectTimeout: const Duration(seconds: 10),
                 receiveTimeout: const Duration(seconds: 15),
               ),
             ),
       ).api;

  final ApiClient _api;
  final Duration retryDelay;

  Future<ActionResult> redeem(String token) async {
    for (var attempt = 0; ; attempt++) {
      try {
        final r = await _api.redeemActionToken(token: token);
        return switch (r.outcome) {
          ActionOutcomeOutcome.applied => ActionResult.applied,
          ActionOutcomeOutcome.alreadyResolved => ActionResult.alreadyResolved,
          ActionOutcomeOutcome.expired => ActionResult.expired,
        };
      } on DioException catch (e) {
        final status = e.response?.statusCode;
        // The token is not known, or its item cannot be answered from a
        // notification: the card is the place to go on.
        if (status == 404 || status == 422) return ActionResult.expired;
        final transient = status == null || status >= 500 || status == 429;
        if (!transient) return ActionResult.unreachable;
        if (attempt >= 1 || status == 429) return ActionResult.unreachable;
        await Future<void>.delayed(retryDelay);
      }
    }
  }
}
