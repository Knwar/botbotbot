import '../hermes_backend.dart';
import 'library.dart';
import 'usage.dart';
import 'webhooks.dart';

/// The Library, webhooks, and usage and cost, answered from Hermes's
/// dashboard API; the cross-bot ones call each bot and combine the answers
/// (spread into `movedHandlers`).
const libraryHandlers = <String, HermesHandler>{
  'GET /library': listLibrary,
  'DELETE /bots/{id}/library': deleteLibraryFile,
  'GET /webhooks': getWebhooks,
  'POST /webhooks': createWebhook,
  'POST /webhooks/enable': enableWebhooks,
  'DELETE /webhooks/{name}': deleteWebhook,
  'PUT /webhooks/{name}/enabled': setWebhookEnabled,
  'GET /usage': getUsage,
};
