import 'handlers/bots_handler.dart';
import 'handlers/capabilities_handler.dart';
import 'handlers/machine_handler.dart';
import 'hermes_backend.dart';
import 'push/push_handlers.dart';
import 'rooms/rooms_handlers.dart';
import 'tasks/tasks_handlers.dart';

/// The contract calls answered from Hermes, keyed `METHOD /template`
/// exactly as in `companion.v1.yaml` (a test checks every key is there).
/// Every other contract call answers 501 `not_moved_yet`.
///
/// To move a call: write a [HermesHandler] under `handlers/`, add it here,
/// test it against the fake Hermes (`test/hermes/support/`), and update the
/// table in `lib/hermes/README.md`.
const movedHandlers = <String, HermesHandler>{
  'GET /capabilities': getCapabilities,
  'GET /bots': listBots,
  'GET /bots/{id}/images/{imageId}': getBotImage,
  'GET /machine': getMachine,
  ...pushHandlers,
  ...taskHandlers,
  ...roomHandlers,
};
