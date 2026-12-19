import '../hermes_backend.dart';
import 'mcp.dart';
import 'memory_providers.dart';
import 'plugins.dart';
import 'skills.dart';
import 'toolsets.dart';

/// Skills, plugins, MCP servers, a bot's tools and its memory provider,
/// answered from Hermes's dashboard API (spread into `movedHandlers`).
///
/// Not here: `GET /mcp-servers/{name}/oauth-callback`. It was the
/// companion's landing page for the browser after an MCP sign-in; Hermes's
/// own callback (`/api/mcp/oauth/callback/<name>`, no sign-in needed) takes
/// that place, so the app never calls it.
const integrationsHandlers = <String, HermesHandler>{
  'GET /skills': listSkills,
  'PUT /skills/{name}': setSkill,
  'GET /skills-hub': searchSkillsHub,
  'POST /skills-hub/install': installHubSkill,
  'GET /plugins': listPlugins,
  'PUT /plugins/{name}': setPlugin,
  'DELETE /plugins/{name}': removePlugin,
  'GET /plugins/catalog': getPluginCatalog,
  'POST /plugins/install': installPlugin,
  'POST /plugins/update-all': updateAllPlugins,
  'POST /plugins/{name}/update': updatePlugin,
  'GET /mcp-servers': listMcpServers,
  'POST /mcp-servers': addMcpServer,
  'PUT /mcp-servers/{name}': setMcpServer,
  'DELETE /mcp-servers/{name}': removeMcpServer,
  'POST /mcp-servers/{name}/test': testMcpServer,
  'PUT /mcp-servers/{name}/tools': setMcpServerTools,
  'GET /mcp-catalog': listMcpCatalog,
  'POST /mcp-servers/{name}/sign-in': startMcpSignIn,
  'GET /mcp-servers/{name}/sign-in/{flowId}': getMcpSignIn,
  'DELETE /mcp-servers/{name}/sign-in/{flowId}': cancelMcpSignIn,
  'GET /bots/{id}/tools': listBotTools,
  'GET /bots/{id}/tools/{toolset}': getBotTool,
  'PUT /bots/{id}/tools/{toolset}': setBotToolEnabled,
  'PUT /bots/{id}/tools/{toolset}/provider': setBotToolProvider,
  'PUT /bots/{id}/tools/{toolset}/keys': setBotToolKeys,
  'PUT /bots/{id}/tools/{toolset}/model': setBotToolModel,
  'GET /bots/{id}/tools/{toolset}/setup': getBotToolSetup,
  'POST /bots/{id}/tools/{toolset}/setup': startBotToolSetup,
  'GET /bots/{id}/memory-providers': listMemoryProviders,
  'PUT /bots/{id}/memory-provider': setMemoryProvider,
  'GET /bots/{id}/memory-providers/{name}': getMemoryProvider,
  'PUT /bots/{id}/memory-providers/{name}': saveMemoryProvider,
  'POST /bots/{id}/memory-providers/{name}/setup': setupMemoryProvider,
};
