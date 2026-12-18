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

/// The machine's local model servers (`GET /models/endpoints`): OpenAI-
/// compatible endpoints every bot can use.
final modelEndpointsProvider = FutureProvider<List<api.ModelEndpoint>>(
  (ref) => manage(() => ref.watch(apiClientProvider).listModelEndpoints()),
);

/// Whether [url] names the machine itself (localhost, 127.x, ::1, 0.0.0.0).
/// Hermes runs in a container, where that is the container, not the
/// computer the model server runs on.
bool isLoopbackUrl(String url) {
  final uri = Uri.tryParse(url.trim());
  if (uri == null || !uri.hasScheme) return false;
  final host = uri.host.toLowerCase();
  return host == 'localhost' ||
      host.endsWith('.localhost') ||
      host == '0.0.0.0' ||
      host == '::1' ||
      host == '::' ||
      host.startsWith('127.');
}

/// [url] with its loopback host replaced by `host.docker.internal`, the
/// name Docker gives the computer it runs on.
String withDockerHost(String url) {
  final uri = Uri.tryParse(url.trim());
  if (uri == null || !uri.hasScheme) return url;
  return uri.replace(host: 'host.docker.internal').toString();
}

/// Whether [url] is a full http(s) address.
bool isHttpUrl(String url) {
  final uri = Uri.tryParse(url.trim());
  return uri != null &&
      (uri.scheme == 'http' || uri.scheme == 'https') &&
      uri.host.isNotEmpty;
}
