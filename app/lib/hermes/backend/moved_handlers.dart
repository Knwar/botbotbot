import 'bots/bots_handlers.dart';
import 'chat/chat_handlers.dart';
import 'handlers/bots_handler.dart';
import 'handlers/capabilities_handler.dart';
import 'hermes_backend.dart';
import 'machine/machine_handlers.dart';
import 'models/models_handlers.dart';
import 'integrations/integrations_handlers.dart';
import 'library/library_handlers.dart';
import 'messaging/messaging_handlers.dart';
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
  ...chatHandlers,
  ...botsHandlers,
  ...modelsHandlers,
  ...machineHandlers,
  ...integrationsHandlers,
  ...messagingHandlers,
  ...libraryHandlers,
  ...pushHandlers,
  ...taskHandlers,
  ...roomHandlers,
};
