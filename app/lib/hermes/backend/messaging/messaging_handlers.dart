import '../hermes_backend.dart';
import 'pairing.dart';
import 'platforms.dart';
import 'setups.dart';

/// A bot's messaging platforms, its guided Telegram and WhatsApp setups, and
/// who may message it (DM pairing), answered from Hermes's dashboard API
/// (spread into `movedHandlers`).
const messagingHandlers = <String, HermesHandler>{
  'GET /bots/{id}/messaging': getBotMessaging,
  'POST /bots/{id}/messaging/catalog/{name}/install': installMessagingPlatform,
  'POST /bots/{id}/messaging/telegram/setup': startTelegramSetup,
  'GET /bots/{id}/messaging/telegram/setup/{setupId}': getTelegramSetup,
  'DELETE /bots/{id}/messaging/telegram/setup/{setupId}': cancelTelegramSetup,
  'POST /bots/{id}/messaging/telegram/setup/{setupId}/apply':
      applyTelegramSetup,
  'POST /bots/{id}/messaging/whatsapp/setup': startWhatsAppSetup,
  'GET /bots/{id}/messaging/whatsapp/setup/{setupId}': getWhatsAppSetup,
  'DELETE /bots/{id}/messaging/whatsapp/setup/{setupId}': cancelWhatsAppSetup,
  'POST /bots/{id}/messaging/whatsapp/setup/{setupId}/apply':
      applyWhatsAppSetup,
  'GET /bots/{id}/messaging/access': getBotAccess,
  'POST /bots/{id}/messaging/access/approve': approvePairing,
  'POST /bots/{id}/messaging/access/deny': denyPairing,
  'POST /bots/{id}/messaging/access/revoke': revokePairing,
  'PUT /bots/{id}/messaging/{platform}': updateMessagingPlatform,
  'DELETE /bots/{id}/messaging/{platform}': removeMessagingPlatform,
  'POST /bots/{id}/messaging/{platform}/test': testMessagingPlatform,
  'GET /pairing-requests': listPairingRequests,
};
