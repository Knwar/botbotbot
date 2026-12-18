import 'package:companion_api/companion_api.dart' as api;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/providers.dart';
import '../../../data/remote/management.dart';
import '../../../data/remote/providers.dart';

/// A bot's messaging platforms (`GET /bots/{id}/messaging`).
final botMessagingProvider = FutureProvider.family<api.Messaging, String>(
  (ref, botId) =>
      manage(() => ref.watch(apiClientProvider).getBotMessaging(id: botId)),
);

/// Who asked to message a bot and who may (`GET /bots/{id}/messaging/access`).
final botAccessProvider = FutureProvider.family<api.BotAccess, String>(
  (ref, botId) =>
      manage(() => ref.watch(apiClientProvider).getBotAccess(id: botId)),
);

/// Every bot's open pairing requests, for Needs you
/// (`GET /pairing-requests`).
final pairingRequestsProvider = FutureProvider<List<api.PairingRequest>>(
  (ref) => manage(() => ref.watch(apiClientProvider).listPairingRequests()),
);

/// Fetches the pairing requests again when the companion says they changed
/// (`pairing.changed`). The app watches this at its root.
final pairingSyncProvider = Provider<void>((ref) {
  if (ref.watch(serverUrlProvider).value == null) return;
  final sub = ref.watch(syncEngineProvider).pairingChanges.listen((botId) {
    ref.invalidate(pairingRequestsProvider);
    if (botId.isNotEmpty) ref.invalidate(botAccessProvider(botId));
  });
  ref.onDispose(sub.cancel);
});

/// Bots with a messaging change saved that only a gateway restart applies.
/// Hermes applies most changes to the running gateway itself; this keeps
/// "Restart to apply" up for the ones it could not, until a restart.
class PendingRestart extends Notifier<Set<String>> {
  @override
  Set<String> build() => const {};

  void mark(String botId) => state = {...state, botId};

  /// The gateway serves every bot: one restart applies them all.
  void clear() => state = const {};
}

final pendingRestartProvider = NotifierProvider<PendingRestart, Set<String>>(
  PendingRestart.new,
);

/// Whether [botId] has a saved change waiting on a gateway restart: one this
/// phone saved, or a platform Hermes says is waiting for one.
/// [pending] is [pendingRestartProvider]'s value.
bool restartPending(Set<String> pending, String botId, api.Messaging? m) =>
    pending.contains(botId) ||
    (m?.platforms.any((p) => p.state == 'pending_restart') ?? false);

/// Approve, deny and revoke, with the lists fetched again after.
class PairingActions {
  PairingActions(this._ref);

  final Ref _ref;

  api.ApiClient get _client => _ref.read(apiClientProvider);

  void _refresh(String botId) {
    _ref
      ..invalidate(pairingRequestsProvider)
      ..invalidate(botAccessProvider(botId));
  }

  Future<void> approve(String botId, String platform, String requestId) async {
    try {
      await manage(
        () => _client.approvePairing(
          id: botId,
          body: api.PairingAnswer(platform: platform, requestId: requestId),
        ),
      );
    } finally {
      _refresh(botId);
    }
  }

  Future<void> deny(String botId, String platform, String requestId) async {
    try {
      await manage(
        () => _client.denyPairing(
          id: botId,
          body: api.PairingAnswer(platform: platform, requestId: requestId),
        ),
      );
    } finally {
      _refresh(botId);
    }
  }

  Future<void> revoke(String botId, String platform, String userId) async {
    try {
      await manage(
        () => _client.revokePairing(
          id: botId,
          body: api.PairingRevoke(platform: platform, userId: userId),
        ),
      );
    } finally {
      _refresh(botId);
    }
  }
}

final pairingActionsProvider = Provider<PairingActions>(PairingActions.new);
