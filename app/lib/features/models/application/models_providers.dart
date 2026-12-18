import 'package:companion_api/companion_api.dart' as api;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/remote/management.dart';

/// The default model, what scheduled tasks use, and the providers
/// (`GET /models`).
final modelsProvider = FutureProvider<api.Models>(
  (ref) => manage(() => ref.watch(apiClientProvider).getModels()),
);

/// The machine's API keys, set or not; never a value (`GET /keys`).
final keysProvider = FutureProvider<List<api.KeyStatus>>(
  (ref) => manage(() => ref.watch(apiClientProvider).listKeys()),
);

/// Whether [p] can serve models now (a model of it can be picked).
bool providerUsable(api.ModelProvider p) => switch (p.status) {
  api.ModelProviderStatus.connected ||
  api.ModelProviderStatus.keySaved ||
  api.ModelProviderStatus.signedIn => true,
  _ => false,
};

/// The provider id as the sign-in route takes it; null for providers the app
/// cannot sign in to.
api.StartProviderSignInProvider? signInProviderOf(String id) {
  for (final p in api.StartProviderSignInProvider.values) {
    if (p.value == id) return p;
  }
  return null;
}
