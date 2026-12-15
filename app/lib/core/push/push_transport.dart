import 'dart:typed_data';

import 'package:unifiedpush/unifiedpush.dart';

/// A UnifiedPush endpoint the distributor gave this app.
class PushEndpointInfo {
  const PushEndpointInfo(this.url, {this.p256dh, this.auth});

  final String url;

  /// WebPush keys (RFC 8291), base64url; both null when the distributor
  /// gave none (pushes are then plain JSON).
  final String? p256dh;
  final String? auth;

  ({String p256dh, String auth})? get keys =>
      p256dh != null && auth != null ? (p256dh: p256dh!, auth: auth!) : null;
}

/// What the transport tells the service.
abstract interface class PushTransportEvents {
  void onEndpoint(PushEndpointInfo endpoint);
  void onRegistrationFailed(String reason);
  void onUnregistered();
  void onMessage(Uint8List content);
}

/// The UnifiedPush library behind a seam, so the service is tested without
/// a distributor app.
abstract interface class PushTransport {
  /// Wires [events]; true when a distributor is already chosen.
  Future<bool> init(PushTransportEvents events);

  /// Package names of the installed distributors (the ntfy app, ...).
  Future<List<String>> distributors();

  Future<String?> currentDistributor();

  Future<void> saveDistributor(String distributor);

  /// Asks the chosen distributor for an endpoint; it arrives through
  /// [PushTransportEvents.onEndpoint].
  Future<void> register();

  Future<void> unregister();
}

/// `package:unifiedpush` (no Google libraries: the connector library only
/// talks to whichever distributor app the user installed).
class UnifiedPushTransport implements PushTransport {
  @override
  Future<bool> init(PushTransportEvents events) => UnifiedPush.initialize(
    onNewEndpoint: (e, _) => events.onEndpoint(
      PushEndpointInfo(
        e.url,
        p256dh: e.pubKeySet?.pubKey,
        auth: e.pubKeySet?.auth,
      ),
    ),
    onRegistrationFailed: (reason, _) =>
        events.onRegistrationFailed(reason.name),
    onUnregistered: (_) => events.onUnregistered(),
    onMessage: (m, _) => events.onMessage(m.content),
  );

  @override
  Future<List<String>> distributors() => UnifiedPush.getDistributors();

  @override
  Future<String?> currentDistributor() => UnifiedPush.getDistributor();

  @override
  Future<void> saveDistributor(String distributor) =>
      UnifiedPush.saveDistributor(distributor);

  @override
  Future<void> register() => UnifiedPush.register();

  @override
  Future<void> unregister() => UnifiedPush.unregister();
}
