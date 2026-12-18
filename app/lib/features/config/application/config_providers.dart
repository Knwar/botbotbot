import 'package:companion_api/companion_api.dart' as api;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/remote/management.dart';

/// A bot's config.yaml, secrets masked (`GET /config-file?bot=`).
final configFileProvider = FutureProvider.autoDispose
    .family<api.ConfigFile, String>(
      (ref, botId) =>
          manage(() => ref.watch(apiClientProvider).getConfigFile(bot: botId)),
    );

/// Earlier versions of a bot's config.yaml, newest first.
final configRevisionsProvider = FutureProvider.autoDispose
    .family<List<api.ConfigRevisionInfo>, String>(
      (ref, botId) => manage(
        () => ref.watch(apiClientProvider).listConfigRevisions(bot: botId),
      ),
    );

/// One earlier version.
final configRevisionProvider = FutureProvider.autoDispose
    .family<api.ConfigRevision, int>(
      (ref, rid) => manage(
        () => ref.watch(apiClientProvider).getConfigRevision(rid: rid),
      ),
    );
