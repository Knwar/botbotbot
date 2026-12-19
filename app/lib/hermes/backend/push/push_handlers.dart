import '../../push/push_registrar.dart';
import '../hermes_backend.dart';
import '../tasks/hermes_json.dart';

/// The push calls of the app's push setup, answered on the phone: pairing
/// each bot with Hermes's mobile connector and registering this phone's
/// UnifiedPush endpoint with the push relay ([PushRegistrar]). A push's
/// buttons answer on Hermes's socket (`push/prompt_answer.dart`).
const pushHandlers = <String, HermesHandler>{
  'PUT /push/registration': putPushRegistration,
  'POST /push/test': sendTestPush,
};

/// `PUT /push/registration`: `unifiedpush` pairs every bot and registers the
/// endpoint; `none` takes this phone's endpoint off the relay.
Future<HermesResponse> putPushRegistration(
  HermesContext ctx,
  HermesRequest req,
) async {
  final b = req.jsonBody;
  final registrar = PushRegistrar(ctx);
  switch (str(b['provider'])) {
    case 'none':
      await registrar.unregister();
    case 'unifiedpush':
      final endpoint = str(b['endpoint']);
      final uri = endpoint == null ? null : Uri.tryParse(endpoint);
      if (uri == null || !uri.hasScheme || !uri.scheme.startsWith('http')) {
        throw const HermesProblem(
          400,
          'invalid_endpoint',
          'a UnifiedPush endpoint is required',
        );
      }
      await registrar.register(endpoint!);
    default:
      throw const HermesProblem(
        400,
        'validation_failed',
        'provider must be unifiedpush or none',
      );
  }
  return const HermesResponse.noContent();
}

/// `POST /push/test`: a sealed test notification through the relay.
Future<HermesResponse> sendTestPush(
  HermesContext ctx,
  HermesRequest req,
) async => HermesResponse.json({
  'msgId': await PushRegistrar(ctx).sendTest(),
}, status: 202);
