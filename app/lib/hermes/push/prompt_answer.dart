import '../../core/push/push_api.dart' show ActionResult;
import '../backend/tasks/hermes_json.dart';
import '../hermes_errors.dart';
import '../hermes_machine.dart';
import '../socket/hermes_socket.dart';

/// Answers an approval or a question from its notification, on a short
/// socket of its own (the app's shared one may be paused in the background,
/// and the background isolate has none): `session.resume` gives the waiting
/// prompts with their `execution_generation` (the push does not carry it),
/// then `approval.respond` or `clarify.respond`. Checked live against
/// Hermes 1.0.3 for approvals (docs/design/hermes-native.md).
class PromptAnswerer {
  PromptAnswerer({HermesMachine Function(String address)? machine})
    : _machine = machine ?? ((a) => HermesMachine(address: a));

  final HermesMachine Function(String address) _machine;

  /// `once` or `deny` for an approval.
  Future<ActionResult> approve({
    required String address,
    required String sessionId,
    required String requestId,
    required String choice,
  }) => _answer(address, sessionId, requestId, (socket, gen, prompt) {
    return socket.callMap('approval.respond', {
      'session_id': sessionId,
      'execution_generation': gen,
      'prompt_id': prompt,
      'choice': choice,
    });
  });

  /// A typed answer to a question.
  Future<ActionResult> answer({
    required String address,
    required String sessionId,
    required String requestId,
    required String text,
  }) => _answer(address, sessionId, requestId, (socket, gen, prompt) {
    return socket.callMap('clarify.respond', {
      'session_id': sessionId,
      'execution_generation': gen,
      'prompt_id': prompt,
      'answer': text,
    });
  });

  Future<ActionResult> _answer(
    String address,
    String sessionId,
    String requestId,
    Future<Map<String, Object?>> Function(
      HermesSocket socket,
      Object? generation,
      String promptId,
    )
    respond,
  ) async {
    final machine = _machine(address);
    try {
      final resumed = await machine.socket.callMap('session.resume', {
        'session_id': sessionId,
        'omit_messages': true,
      });
      final prompt = objs(resumed['prompts'])
          .where((p) => str(p['prompt_id']) == requestId);
      if (prompt.isEmpty) return ActionResult.alreadyResolved;
      final r = await respond(
        machine.socket,
        prompt.first['execution_generation'] ?? resumed['execution_generation'],
        requestId,
      );
      final status = str(r['status']);
      return status == null || status == 'resolved' || status == 'accepted'
          ? ActionResult.applied
          : ActionResult.alreadyResolved;
    } on HermesRpcError {
      // Answered elsewhere meanwhile, or the session moved on.
      return ActionResult.alreadyResolved;
    } on HermesSignedOut {
      return ActionResult.expired;
    } on HermesException {
      return ActionResult.unreachable;
    } finally {
      await machine.close();
    }
  }
}
