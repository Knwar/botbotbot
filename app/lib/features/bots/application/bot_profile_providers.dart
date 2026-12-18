import 'package:companion_api/companion_api.dart' as api;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/remote/management.dart';

/// A bot's model, tools and counts (`GET /bots/{id}/setup`).
final botSetupProvider = FutureProvider.family<api.BotSetup, String>(
  (ref, botId) =>
      manage(() => ref.watch(apiClientProvider).getBotSetup(id: botId)),
);

/// A bot's persona, its SOUL.md (`GET /bots/{id}/persona`).
final botPersonaProvider = FutureProvider.family<String, String>(
  (ref, botId) =>
      manage(() => ref.watch(apiClientProvider).getBotPersona(id: botId))
          .then((p) => p.content),
);

/// What a bot remembers, its own notes first (`GET /bots/{id}/memories`).
final botMemoriesProvider = FutureProvider.family<List<api.Memory>, String>(
  (ref, botId) =>
      manage(() => ref.watch(apiClientProvider).listBotMemories(id: botId)),
);

/// The rule a bot's ID (its Hermes profile name) follows.
final botIdPattern = RegExp(r'^[A-Za-z0-9][A-Za-z0-9_-]{0,63}$');

/// A bot ID made from its name: "Release Scout" → `release-scout`.
String botIdFromName(String name) {
  final id = name
      .toLowerCase()
      .replaceAll(RegExp(r'[^a-z0-9_-]+'), '-')
      .replaceAll(RegExp(r'-{2,}'), '-')
      .replaceAll(RegExp(r'^[-_]+|-+$'), '');
  return id.length > 64 ? id.substring(0, 64) : id;
}
