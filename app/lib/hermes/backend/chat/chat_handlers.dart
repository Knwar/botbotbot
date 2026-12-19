import '../hermes_backend.dart';
import 'chat_settings_handler.dart';
import 'files_handler.dart';
import 'inbox_handler.dart';
import 'messages_handler.dart';
import 'runs_handler.dart';
import 'sessions_handler.dart';
import 'voice_handler.dart';

/// The chat's contract calls answered from Hermes (the chat itself goes
/// over the socket: `lib/hermes/chat/`).
const chatHandlers = <String, HermesHandler>{
  'GET /bots/{id}/hermes/api/sessions': listChatSessions,
  'POST /bots/{id}/hermes/api/sessions': createChatSession,
  'GET /bots/{id}/hermes/api/sessions/{sid}': getChatSession,
  'PATCH /bots/{id}/hermes/api/sessions/{sid}': updateChatSession,
  'DELETE /bots/{id}/hermes/api/sessions/{sid}': deleteChatSession,
  'GET /bots/{id}/hermes/api/sessions/{sid}/messages': listChatMessages,
  'POST /bots/{id}/hermes/v1/runs': createRun,
  'GET /bots/{id}/hermes/v1/runs/{rid}': getRun,
  'POST /bots/{id}/hermes/v1/runs/{rid}/stop': stopRun,
  'POST /bots/{id}/hermes/v1/runs/{rid}/steer': steerRun,
  'GET /inbox': listInbox,
  'POST /inbox/{id}/resolve': resolveInboxItem,
  'POST /inbox/{id}/retry': retryInboxItem,
  'GET /messages': listBotMessages,
  'POST /bots/{id}/bot-chat': openBotChat,
  'GET /bots/{id}/sessions/archived': listArchivedChats,
  'GET /bots/{id}/sessions/other': listOtherChats,
  'GET /bots/{id}/sessions/{sid}/settings': getChatSettings,
  'PUT /bots/{id}/sessions/{sid}/settings': putChatSettings,
  'GET /bots/{id}/media': getBotMedia,
  'POST /bots/{id}/files': uploadBotFile,
  'GET /bots/{id}/voice': getBotVoice,
  'POST /bots/{id}/voice/transcribe': transcribeBotVoice,
  'POST /bots/{id}/voice/speak': speakBotVoice,
};
