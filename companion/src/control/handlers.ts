import type { FastifyReply, FastifyRequest } from 'fastify';
import { deviceOf } from '../auth/hook.ts';
import type { AppearanceUpdate, ChatBackground } from '../appearance/store.ts';
import type { Handlers } from '../http/contract.ts';
import * as bots from './bots.ts';
import * as caps from './capabilities.ts';
import * as chats from './chats.ts';
import { activity } from './collector.ts';
import * as cfg from './configfile.ts';
import * as integ from './integrations.ts';
import * as library from './library.ts';
import * as memory from './memory.ts';
import * as routing from './routing.ts';
import * as toolsets from './toolsets.ts';
import { getUsage } from './usage.ts';
import * as webhooks from './webhooks.ts';
import { RateLimiter } from '../http/ratelimit.ts';
import { HttpProblem } from '../http/errors.ts';
import type { ControlDeps } from './deps.ts';
import * as endpoints from './endpoints.ts';
import * as machine from './machine.ts';
import * as messaging from './messaging.ts';
import { getMedia } from './media.ts';
import { requireBot } from './deps.ts';
import * as models from './models.ts';
import * as pairing from './pairing.ts';
import type { PairingWatcher } from './pairing.ts';
import * as rooms from './rooms.ts';
import * as tasks from './tasks.ts';
import { uploadFile } from './uploads.ts';
import * as voice from './voice.ts';

type Req = FastifyRequest;
type Rep = FastifyReply;
const params = (req: Req): Record<string, string> => req.params as Record<string, string>;
const query = (req: Req): Record<string, string | undefined> => req.query as Record<string, string | undefined>;
// eslint-disable-next-line @typescript-eslint/no-unnecessary-type-parameters -- a typed view of the validated body
const body = <T>(req: Req): T => req.body as T;
const noStore = (reply: Rep): void => { void reply.header('cache-control', 'no-store'); };
const int = (v: string | undefined, fallback: number, max: number): number => {
  const n = Number(v);
  return Number.isInteger(n) && n > 0 ? Math.min(n, max) : fallback;
};

/** The management routes (bots, tasks, activity, machine, models, capabilities, config, rooms, messaging). */
export function makeControlHandlers(d: ControlDeps, watcher: PairingWatcher): Handlers {
  const setups = new messaging.SetupOwners();
  const libraryIndex = new library.LibraryIndex(d);
  const callbackLimiter = new RateLimiter(30, 60_000, d.now);
  const deviceId = (req: Req): string => deviceOf(req).id;
  return {
    // ── bots ──
    getBotMedia: async (req: Req, reply: Rep) => {
      const m = await getMedia(d, params(req).id ?? '', query(req).path ?? '');
      const ascii = m.name.replace(/[^\x20-\x7e]|["\\]/g, '_');
      return reply
        .header('content-type', m.type)
        .header('content-disposition', `inline; filename="${ascii}"; filename*=UTF-8''${encodeURIComponent(m.name)}`)
        .header('cache-control', 'private, max-age=3600')
        .header('x-content-type-options', 'nosniff')
        .header('content-security-policy', "default-src 'none'; style-src 'unsafe-inline'; sandbox")
        .send(m.bytes);
    },
    uploadBotFile: async (req: Req, reply: Rep) => reply.code(201).send(await uploadFile(d, params(req).id ?? '', body<{ name: string; data: string }>(req))),
    getBotVoice: async (req: Req, reply: Rep) => {
      noStore(reply);
      return voice.getVoice(d, params(req).id ?? '');
    },
    transcribeBotVoice: async (req: Req, reply: Rep) => {
      noStore(reply);
      return voice.transcribe(d, params(req).id ?? '', body<{ audio: string; mimeType: string }>(req));
    },
    speakBotVoice: async (req: Req, reply: Rep) => {
      noStore(reply);
      return voice.speak(d, params(req).id ?? '', body<{ text: string }>(req).text);
    },
    createBot: async (req: Req, reply: Rep) => reply.code(201).send(await bots.createBot(d, body<bots.BotCreate>(req))),
    updateBot: (req: Req) => Promise.resolve(bots.updateBot(d, params(req).id ?? '', body<bots.BotUpdate>(req))),
    deleteBot: async (req: Req, reply: Rep) => {
      await bots.deleteBot(d, params(req).id ?? '');
      return reply.code(204).send();
    },
    duplicateBot: async (req: Req, reply: Rep) => reply.code(201).send(await bots.duplicateBot(d, params(req).id ?? '', body<{ id: string; displayName: string }>(req))),
    getBotSetup: async (req: Req, reply: Rep) => {
      noStore(reply);
      return bots.getSetup(d, params(req).id ?? '');
    },
    updateBotSetup: async (req: Req) => bots.updateSetup(d, params(req).id ?? '', body<bots.SetupUpdate>(req)),
    getBotPersona: async (req: Req, reply: Rep) => {
      noStore(reply);
      return bots.getPersona(d, params(req).id ?? '');
    },
    putBotPersona: async (req: Req) => bots.putPersona(d, params(req).id ?? '', body<{ content: string }>(req).content),
    listBotMemories: async (req: Req, reply: Rep) => {
      noStore(reply);
      return bots.listMemories(d, params(req).id ?? '');
    },
    updateBotMemory: async (req: Req, reply: Rep) => {
      const b = body<{ id: string; content: string }>(req);
      await bots.editMemory(d, params(req).id ?? '', b.id, b.content);
      return reply.code(204).send();
    },
    deleteBotMemory: async (req: Req, reply: Rep) => {
      await bots.deleteMemory(d, params(req).id ?? '', query(req).memoryId ?? '');
      return reply.code(204).send();
    },
    openBotChat: async (req: Req) => ({ sessionId: await bots.ensureBotChat(d, params(req).id ?? '') }),
    listArchivedSessions: async (req: Req, reply: Rep) => {
      noStore(reply);
      return bots.listArchivedSessions(d, params(req).id ?? '');
    },
    listOtherSessions: async (req: Req, reply: Rep) => {
      noStore(reply);
      const q = query(req);
      return chats.listOtherSessions(d, params(req).id ?? '', { limit: int(q.limit, 50, 100), offset: Math.max(0, Number(q.offset) || 0) });
    },
    getChatSettings: async (req: Req, reply: Rep) => {
      noStore(reply);
      const { id = '', sid = '' } = params(req);
      return chats.getChatSettings(d, id, sid);
    },
    putChatSettings: async (req: Req) => {
      const { id = '', sid = '' } = params(req);
      return chats.putChatSettings(d, id, sid, body<chats.ChatSettingsUpdate>(req));
    },

    // ── appearance ──
    getBotAppearance: async (req: Req, reply: Rep) => {
      noStore(reply);
      const id = params(req).id ?? '';
      requireBot(d, id);
      return d.appearance.get(id);
    },
    putBotAppearance: async (req: Req) => {
      const id = params(req).id ?? '';
      requireBot(d, id);
      const out = await d.appearance.put(id, body<AppearanceUpdate>(req));
      d.bus.publish('appearance.changed', id, null, { sessionId: null });
      return out;
    },
    putChatBackground: async (req: Req) => {
      const { id = '', sid = '' } = params(req);
      requireBot(d, id);
      const out = await d.appearance.putChat(id, sid, body<ChatBackground>(req));
      d.bus.publish('appearance.changed', id, null, { sessionId: sid });
      return out;
    },
    deleteChatBackground: async (req: Req) => {
      const { id = '', sid = '' } = params(req);
      requireBot(d, id);
      const out = await d.appearance.deleteChat(id, sid);
      d.bus.publish('appearance.changed', id, null, { sessionId: sid });
      return out;
    },
    uploadBotImage: async (req: Req, reply: Rep) => {
      const id = params(req).id ?? '';
      requireBot(d, id);
      return reply.code(201).send(await d.appearance.saveImage(id, body<Buffer>(req)));
    },
    getBotImage: async (req: Req, reply: Rep) => {
      const { id = '', imageId = '' } = params(req);
      requireBot(d, id);
      const img = await d.appearance.readImage(id, imageId);
      return reply
        .header('content-type', img.type)
        .header('cache-control', 'private, max-age=31536000, immutable')
        .header('x-content-type-options', 'nosniff')
        .send(img.bytes);
    },

    // ── messaging platforms ──
    getBotMessaging: async (req: Req, reply: Rep) => {
      noStore(reply);
      return messaging.getMessaging(d, params(req).id ?? '');
    },
    updateMessagingPlatform: async (req: Req, reply: Rep) => {
      noStore(reply);
      const { id = '', platform = '' } = params(req);
      return messaging.updatePlatform(d, id, platform, body<messaging.PlatformUpdate>(req));
    },
    removeMessagingPlatform: async (req: Req, reply: Rep) => {
      noStore(reply);
      const { id = '', platform = '' } = params(req);
      return messaging.removePlatform(d, id, platform);
    },
    testMessagingPlatform: async (req: Req, reply: Rep) => {
      noStore(reply);
      const { id = '', platform = '' } = params(req);
      return messaging.testPlatform(d, id, platform);
    },
    installMessagingPlatform: async (req: Req, reply: Rep) => {
      noStore(reply);
      const { id = '', name = '' } = params(req);
      return messaging.installCatalog(d, id, name);
    },
    startTelegramSetup: async (req: Req, reply: Rep) => {
      noStore(reply);
      return reply.code(201).send(await messaging.startTelegram(d, setups, params(req).id ?? '', body<{ botName?: string }>(req).botName));
    },
    getTelegramSetup: async (req: Req, reply: Rep) => {
      noStore(reply);
      const { id = '', setupId = '' } = params(req);
      return messaging.telegramStatus(d, setups, id, setupId);
    },
    applyTelegramSetup: async (req: Req, reply: Rep) => {
      noStore(reply);
      const { id = '', setupId = '' } = params(req);
      return messaging.applyTelegram(d, setups, id, setupId, body<{ allowedUserIds: string[] }>(req).allowedUserIds);
    },
    cancelTelegramSetup: async (req: Req, reply: Rep) => {
      const { id = '', setupId = '' } = params(req);
      await messaging.cancelSetup(d, setups, id, 'telegram', setupId);
      return reply.code(204).send();
    },
    startWhatsAppSetup: async (req: Req, reply: Rep) => {
      noStore(reply);
      return reply.code(201).send(await messaging.startWhatsApp(d, setups, params(req).id ?? '', body<messaging.WhatsAppStart>(req)));
    },
    getWhatsAppSetup: async (req: Req, reply: Rep) => {
      noStore(reply);
      const { id = '', setupId = '' } = params(req);
      return messaging.whatsappStatus(d, setups, id, setupId);
    },
    applyWhatsAppSetup: async (req: Req, reply: Rep) => {
      noStore(reply);
      const { id = '', setupId = '' } = params(req);
      return messaging.applyWhatsApp(d, setups, id, setupId, body<{ mode?: 'bot' | 'self-chat'; allowedUsers?: string }>(req));
    },
    cancelWhatsAppSetup: async (req: Req, reply: Rep) => {
      const { id = '', setupId = '' } = params(req);
      await messaging.cancelSetup(d, setups, id, 'whatsapp', setupId);
      return reply.code(204).send();
    },

    // ── who may message a bot (DM pairing) ──
    listPairingRequests: async (_req: Req, reply: Rep) => {
      noStore(reply);
      await watcher.tick();
      return watcher.open();
    },
    getBotAccess: async (req: Req, reply: Rep) => {
      noStore(reply);
      return pairing.getAccess(d, watcher, params(req).id ?? '');
    },
    approvePairing: async (req: Req, reply: Rep) => {
      const b = body<{ platform: string; requestId: string }>(req);
      await pairing.approve(d, watcher, params(req).id ?? '', b.platform, b.requestId, deviceId(req));
      return reply.code(204).send();
    },
    denyPairing: async (req: Req, reply: Rep) => {
      const b = body<{ platform: string; requestId: string }>(req);
      pairing.deny(d, watcher, params(req).id ?? '', b.platform, b.requestId, deviceId(req));
      return reply.code(204).send();
    },
    revokePairing: async (req: Req, reply: Rep) => {
      const b = body<{ platform: string; userId: string }>(req);
      await pairing.revoke(d, params(req).id ?? '', b.platform, b.userId);
      return reply.code(204).send();
    },

    // ── tasks ──
    listTasks: async (req: Req, reply: Rep) => {
      noStore(reply);
      return tasks.listTasks(d, query(req).bot);
    },
    createTask: async (req: Req, reply: Rep) => reply.code(201).send(await tasks.createTask(d, params(req).id ?? '', body<tasks.TaskCreate>(req))),
    getTask: async (req: Req, reply: Rep) => {
      noStore(reply);
      const { id = '', jid = '' } = params(req);
      return tasks.taskJson(d, await tasks.getJob(d, id, jid), id);
    },
    updateTask: async (req: Req) => {
      const { id = '', jid = '' } = params(req);
      return tasks.updateTask(d, id, jid, body<tasks.TaskUpdate>(req));
    },
    deleteTask: async (req: Req, reply: Rep) => {
      const { id = '', jid = '' } = params(req);
      await tasks.deleteTask(d, id, jid);
      return reply.code(204).send();
    },
    runTask: async (req: Req, reply: Rep) => {
      const { id = '', jid = '' } = params(req);
      await tasks.runTask(d, id, jid);
      return reply.code(202).send(tasks.taskJson(d, await tasks.getJob(d, id, jid), id));
    },
    stopTask: async (req: Req) => {
      const { id = '', jid = '' } = params(req);
      return tasks.stopTask(d, id, jid);
    },
    listTaskRuns: async (req: Req, reply: Rep) => {
      noStore(reply);
      const { id = '', jid = '' } = params(req);
      return tasks.listRuns(d, id, jid, int(query(req).limit, 30, 100));
    },
    getActivity: async (_req: Req, reply: Rep) => {
      noStore(reply);
      return activity(d);
    },

    // ── machine ──
    getMachine: async (_req: Req, reply: Rep) => {
      noStore(reply);
      return machine.getMachine(d);
    },
    restartGateway: async (_req: Req, reply: Rep) => {
      await machine.restartGateway(d);
      return reply.code(202).send({ accepted: true });
    },
    setScheduler: async (req: Req) => machine.setScheduler(d, body<{ enabled: boolean }>(req).enabled),
    runHealthCheck: async (_req: Req, reply: Rep) => reply.code(202).send(await machine.runHealthCheck(d)),
    getLogs: async (req: Req, reply: Rep) => {
      noStore(reply);
      const q = query(req);
      return machine.getLogs(d, {
        ...(q.file === undefined ? {} : { file: q.file }),
        lines: int(q.lines, 200, 500),
        ...(q.bot === undefined ? {} : { bot: q.bot }),
        ...(q.search === undefined ? {} : { search: q.search }),
      });
    },

    // ── models and keys ──
    getModels: async (_req: Req, reply: Rep) => {
      noStore(reply);
      return models.getModels(d);
    },
    setDefaultModel: async (req: Req) => models.setDefaultModel(d, body<{ provider: string; model: string }>(req)),
    setScheduledModel: async (req: Req) => models.setScheduledModel(d, body<{ mode: 'default' | 'pinned'; provider?: string | null; model?: string | null }>(req)),
    listModelEndpoints: async (_req: Req, reply: Rep) => {
      noStore(reply);
      return endpoints.listEndpoints(d);
    },
    saveModelEndpoint: async (req: Req, reply: Rep) => {
      noStore(reply);
      return endpoints.saveEndpoint(d, body<endpoints.EndpointSave>(req));
    },
    testModelEndpoint: async (req: Req, reply: Rep) => {
      noStore(reply);
      return endpoints.testEndpoint(d, body<endpoints.EndpointTest>(req));
    },
    deleteModelEndpoint: async (req: Req, reply: Rep) => {
      await endpoints.deleteEndpoint(d, params(req).endpointId ?? '');
      return reply.code(204).send();
    },
    listKeys: async (_req: Req, reply: Rep) => {
      noStore(reply);
      return models.listKeys(d);
    },
    setKey: async (req: Req) => models.setKey(d, params(req).name ?? '', body<{ value: string }>(req).value),
    deleteKey: async (req: Req, reply: Rep) => {
      await models.deleteKey(d, params(req).name ?? '');
      return reply.code(204).send();
    },
    startProviderSignIn: async (req: Req, reply: Rep) => {
      noStore(reply);
      return reply.code(201).send(await models.startSignIn(d, params(req).provider ?? ''));
    },
    pollProviderSignIn: async (req: Req, reply: Rep) => {
      noStore(reply);
      const { provider = '', sessionId = '' } = params(req);
      return models.pollSignIn(d, provider, sessionId);
    },

    // ── skills, plugins, MCP ──
    listSkills: async (_req: Req, reply: Rep) => {
      noStore(reply);
      return caps.listSkills(d);
    },
    setSkill: async (req: Req, reply: Rep) => {
      await caps.setSkill(d, params(req).name ?? '', body<{ enabled: boolean; bots?: string[] }>(req));
      return reply.code(204).send();
    },
    searchSkillsHub: async (req: Req, reply: Rep) => {
      noStore(reply);
      return caps.searchHub(d, query(req).q ?? '');
    },
    installHubSkill: async (req: Req, reply: Rep) => reply.code(202).send(await caps.installHubSkill(d, body<{ identifier: string; bots?: string[] }>(req))),
    listPlugins: async (_req: Req, reply: Rep) => {
      noStore(reply);
      return caps.listPlugins(d);
    },
    setPlugin: async (req: Req) => caps.setPlugin(d, params(req).name ?? '', body<{ enabled: boolean; bots?: string[] }>(req)),
    listMcpServers: async (_req: Req, reply: Rep) => {
      noStore(reply);
      return caps.listMcpServers(d);
    },
    setMcpServer: async (req: Req) => caps.setMcpServer(d, params(req).name ?? '', body<{ enabled: boolean; bots?: string[] }>(req)),
    testMcpServer: async (req: Req) => caps.testMcpServer(d, params(req).name ?? '', query(req).bot),

    // ── integrations: MCP servers ──
    listMcpCatalog: (_req: Req, reply: Rep) => {
      noStore(reply);
      return Promise.resolve(integ.mcpCatalog());
    },
    addMcpServer: async (req: Req, reply: Rep) => reply.code(201).send(await integ.addMcpServer(d, body<integ.McpCreate>(req))),
    removeMcpServer: async (req: Req) => integ.removeMcpServer(d, params(req).name ?? '', query(req).bot),
    setMcpServerTools: async (req: Req) => integ.setMcpTools(d, params(req).name ?? '', body<{ include?: string[] | null; exclude?: string[] | null; bots?: string[] }>(req)),
    startMcpSignIn: async (req: Req, reply: Rep) => {
      noStore(reply);
      return reply.code(201).send(await integ.startMcpSignIn(d, params(req).name ?? '', body<{ bot?: string }>(req).bot));
    },
    getMcpSignIn: async (req: Req, reply: Rep) => {
      noStore(reply);
      const { name = '', flowId = '' } = params(req);
      return integ.mcpSignInStatus(d, name, flowId, query(req).bot);
    },
    cancelMcpSignIn: async (req: Req, reply: Rep) => {
      const { name = '', flowId = '' } = params(req);
      await integ.cancelMcpSignIn(d, name, flowId, query(req).bot);
      return reply.code(204).send();
    },
    mcpOAuthCallback: async (req: Req, reply: Rep) => {
      const limited = callbackLimiter.hit(req.ip);
      if (!limited.ok) throw new HttpProblem(429, 'rate_limited', 'too many sign-in callbacks', { retryAfter: limited.retryAfter });
      const page = await integ.mcpOAuthCallback(d, params(req).name ?? '', query(req));
      return reply
        .code(page.status)
        .header('content-type', 'text/html; charset=utf-8')
        .header('cache-control', 'no-store')
        .header('referrer-policy', 'no-referrer')
        .header('x-content-type-options', 'nosniff')
        .header('content-security-policy', "default-src 'none'; style-src 'unsafe-inline'")
        .send(page.html);
    },

    // ── integrations: plugins ──
    getPluginCatalog: async (req: Req, reply: Rep) => {
      noStore(reply);
      const q = query(req);
      return integ.pluginCatalog(d, q.q ?? '', q.category, int(q.limit, 50, 100));
    },
    installPlugin: async (req: Req) => integ.installPlugin(d, body<{ catalogName?: string; identifier?: string }>(req)),
    updatePlugin: async (req: Req) => integ.updatePlugin(d, params(req).name ?? ''),
    updateAllPlugins: async () => integ.updateAllPlugins(d),
    removePlugin: async (req: Req) => integ.removePlugin(d, params(req).name ?? ''),

    // ── integrations: tools and their providers ──
    listBotTools: async (req: Req, reply: Rep) => {
      noStore(reply);
      return toolsets.listTools(d, params(req).id ?? '');
    },
    getBotTool: async (req: Req, reply: Rep) => {
      noStore(reply);
      const { id = '', toolset = '' } = params(req);
      return toolsets.getTool(d, id, toolset);
    },
    setBotToolEnabled: async (req: Req) => {
      const { id = '', toolset = '' } = params(req);
      return toolsets.setToolEnabled(d, id, toolset, body<{ enabled: boolean }>(req).enabled);
    },
    setBotToolProvider: async (req: Req) => {
      const { id = '', toolset = '' } = params(req);
      return toolsets.setToolProvider(d, id, toolset, body<{ provider: string; capability?: 'search' | 'extract'; allBots?: boolean }>(req));
    },
    setBotToolKeys: async (req: Req, reply: Rep) => {
      noStore(reply);
      const { id = '', toolset = '' } = params(req);
      return toolsets.setToolKeys(d, id, toolset, body<{ values: Record<string, string>; allBots?: boolean }>(req));
    },
    setBotToolModel: async (req: Req, reply: Rep) => {
      const { id = '', toolset = '' } = params(req);
      await toolsets.setToolModel(d, id, toolset, body<{ model: string; allBots?: boolean }>(req));
      return reply.code(204).send();
    },
    startBotToolSetup: async (req: Req, reply: Rep) => {
      const { id = '', toolset = '' } = params(req);
      return reply.code(202).send(await toolsets.startToolSetup(d, id, toolset, body<{ key: string }>(req).key));
    },
    getBotToolSetup: async (req: Req, reply: Rep) => {
      noStore(reply);
      const { id = '', toolset = '' } = params(req);
      return toolsets.toolSetupStatus(d, id, toolset);
    },

    // ── integrations: memory providers ──
    listMemoryProviders: async (req: Req, reply: Rep) => {
      noStore(reply);
      return memory.listMemoryProviders(d, params(req).id ?? '');
    },
    getMemoryProvider: async (req: Req, reply: Rep) => {
      noStore(reply);
      const { id = '', name = '' } = params(req);
      return memory.getMemoryProvider(d, id, name);
    },
    saveMemoryProvider: async (req: Req) => {
      const { id = '', name = '' } = params(req);
      return memory.saveMemoryProvider(d, id, name, body<{ values: Record<string, string> }>(req).values);
    },
    setupMemoryProvider: async (req: Req) => {
      const { id = '', name = '' } = params(req);
      return memory.setupMemoryProvider(d, id, name, body<{ values?: Record<string, string> }>(req).values ?? {});
    },
    setMemoryProvider: async (req: Req) => memory.setActiveMemoryProvider(d, params(req).id ?? '', body<{ provider: string }>(req).provider),

    // ── integrations: fallback models and OpenRouter routing ──
    getModelRouting: async (req: Req, reply: Rep) => {
      noStore(reply);
      return routing.getRouting(d, query(req).bot);
    },
    setModelFallbacks: async (req: Req) => routing.setFallbacks(d, body<routing.FallbackInput>(req)),
    setModelRouting: async (req: Req) => routing.setRouting(d, body<routing.RoutingInput>(req)),

    // ── library: files the bots made or received ──
    listLibrary: async (req: Req, reply: Rep) => {
      noStore(reply);
      const q = query(req);
      return library.listLibrary(d, libraryIndex, { bot: q.bot, kind: q.kind, since: q.since, limit: int(q.limit, 200, 500) });
    },
    deleteLibraryFile: async (req: Req, reply: Rep) => {
      await library.deleteLibraryFile(d, params(req).id ?? '', query(req).path ?? '');
      return reply.code(204).send();
    },

    // ── webhooks ──
    getWebhooks: async (_req: Req, reply: Rep) => {
      noStore(reply);
      return webhooks.getWebhooks(d);
    },
    enableWebhooks: async () => webhooks.enableWebhooks(d),
    createWebhook: async (req: Req, reply: Rep) => {
      // The secret is in this answer only.
      noStore(reply);
      return reply.code(201).send(await webhooks.createWebhook(d, body<webhooks.WebhookCreate>(req)));
    },
    setWebhookEnabled: async (req: Req) => webhooks.setWebhookEnabled(d, params(req).name ?? '', body<{ enabled: boolean }>(req).enabled),
    deleteWebhook: async (req: Req, reply: Rep) => {
      await webhooks.deleteWebhook(d, params(req).name ?? '');
      return reply.code(204).send();
    },

    // ── usage and cost ──
    getUsage: async (req: Req, reply: Rep) => {
      noStore(reply);
      const q = query(req);
      return getUsage(d, { days: int(q.days, 30, 365), bot: q.bot });
    },

    // ── config.yaml ──
    getConfigFile: async (req: Req, reply: Rep) => {
      noStore(reply);
      return cfg.getConfigFile(d, query(req).bot);
    },
    putConfigFile: async (req: Req, reply: Rep) => {
      noStore(reply);
      return cfg.putConfigFile(d, body<{ bot?: string; yaml: string; restartGateway?: boolean }>(req), deviceOf(req).id);
    },
    listConfigRevisions: async (req: Req, reply: Rep) => {
      noStore(reply);
      return cfg.listRevisions(d, query(req).bot);
    },
    getConfigRevision: async (req: Req, reply: Rep) => {
      noStore(reply);
      return cfg.getRevision(d, Number(params(req).rid));
    },

    // ── rooms ──
    listRooms: async (_req: Req, reply: Rep) => {
      noStore(reply);
      return rooms.listRooms(d);
    },
    createRoom: async (req: Req, reply: Rep) => reply.code(201).send(await rooms.createRoom(d, body<{ name: string; bots: string[] }>(req))),
    deleteRoom: async (req: Req, reply: Rep) => {
      await rooms.deleteRoom(d, params(req).rid ?? '');
      return reply.code(204).send();
    },
    listRoomMessages: async (req: Req, reply: Rep) => {
      noStore(reply);
      const since = Number(query(req).since ?? 0);
      return rooms.roomMessages(d, params(req).rid ?? '', Number.isInteger(since) && since > 0 ? since : 0);
    },
    sendRoomMessage: async (req: Req, reply: Rep) => reply.code(201).send(await rooms.sendRoomMessage(d, params(req).rid ?? '', body<{ text: string }>(req).text)),
  };
}
