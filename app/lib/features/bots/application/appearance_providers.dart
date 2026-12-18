import 'dart:typed_data';

import 'package:companion_api/companion_api.dart' as api;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/providers.dart';
import '../../../data/remote/management.dart';
import '../../../data/remote/providers.dart';
import 'bots_providers.dart';

/// A photo uploaded for a bot (picture or background). Images never change
/// once stored, so each is fetched once and kept for the app's life.
final botImageProvider =
    FutureProvider.family<Uint8List, ({String botId, String imageId})>(
      (ref, key) async => Uint8List.fromList(
        await manage(
          () => ref
              .watch(apiClientProvider)
              .getBotImage(id: key.botId, imageId: key.imageId),
        ),
      ),
    );

/// Fetches the bots again when another phone changes a bot's picture or
/// backgrounds (`appearance.changed`). The app watches this at its root.
final appearanceSyncProvider = Provider<void>((ref) {
  if (ref.watch(serverUrlProvider).value == null) return;
  final sub = ref
      .watch(syncEngineProvider)
      .appearanceChanges
      .listen((_) => ref.invalidate(allBotsProvider));
  ref.onDispose(sub.cancel);
});

/// The background behind a conversation of [bot]: the side chat
/// [sessionId]'s own, else the bot's. Null when there is none.
api.ChatBackground? backgroundFor(api.Bot? bot, String? sessionId) {
  final look = bot?.appearance;
  if (look == null) return null;
  final own = sessionId == null
      ? null
      : look.chats.where((c) => c.sessionId == sessionId).firstOrNull;
  final b = own?.background ?? look.background;
  return b.kind == api.ChatBackgroundKind.none ? null : b;
}

/// Whether the side chat [sessionId] has a background of its own.
bool hasOwnBackground(api.Bot? bot, String sessionId) =>
    bot?.appearance?.chats.any((c) => c.sessionId == sessionId) ?? false;

/// The seed of [bot]'s generated picture (its ID when it never had one).
String avatarSeedOf(api.Bot bot) => bot.appearance?.avatar.seed ?? bot.id;

/// Changes a bot's look on the companion, then fetches the bots again so
/// every screen shows it.
class AppearanceActions {
  AppearanceActions(this._ref);

  final Ref _ref;

  api.ApiClient get _client => _ref.read(apiClientProvider);

  Future<void> _done() async {
    _ref.invalidate(allBotsProvider);
  }

  /// Uploads a photo (JPEG bytes); returns its image ID.
  Future<String> upload(String botId, Uint8List jpeg) async {
    final img = await manage(
      () => _client.uploadBotImage(id: botId, body: jpeg),
    );
    return img.id;
  }

  Future<void> setAvatar(String botId, api.BotAvatar avatar) async {
    await manage(
      () => _client.putBotAppearance(
        id: botId,
        body: api.BotAppearanceUpdate(avatar: avatar),
      ),
    );
    await _done();
  }

  Future<void> setBackground(
    String botId,
    api.ChatBackground background,
  ) async {
    await manage(
      () => _client.putBotAppearance(
        id: botId,
        body: api.BotAppearanceUpdate(background: background),
      ),
    );
    await _done();
  }

  /// The side chat's own background; null: back to the bot's.
  Future<void> setChatBackground(
    String botId,
    String sessionId,
    api.ChatBackground? background,
  ) async {
    if (background == null) {
      await manage(
        () => _client.deleteChatBackground(id: botId, sid: sessionId),
      );
    } else {
      await manage(
        () => _client.putChatBackground(
          id: botId,
          sid: sessionId,
          body: background,
        ),
      );
    }
    await _done();
  }
}

final appearanceActionsProvider = Provider<AppearanceActions>(
  AppearanceActions.new,
);
