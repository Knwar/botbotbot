import 'dart:convert';
import 'dart:math';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../../core/auth/device_token_store.dart';

/// How this phone signed in to a Hermes machine.
enum HermesSignInKind {
  /// Username and password (Hermes's own `basic` provider or another
  /// password provider), through the native PKCE flow.
  password,

  /// A login provider in the system browser (OIDC, Nous account), through
  /// the native PKCE flow with a loopback redirect.
  browser,

  /// A deployment token (`HERMES_DASHBOARD_SESSION_TOKEN` on the machine),
  /// for scripted setups. Never renewed or revoked from here.
  token,
}

/// This phone's sign-in on one Hermes machine: its own access and refresh
/// token pair (native flow), or a deployment token.
///
/// Stored as JSON in the machine's token slot in secure storage
/// ([HermesCredentialStore]); never logged.
class HermesCredential {
  const HermesCredential({
    required this.kind,
    required this.accessToken,
    this.refreshToken,
    this.expiresAt,
    this.issuedAt,
    this.provider,
    this.userId,
    this.cookieGateway,
  });

  final HermesSignInKind kind;
  final String accessToken;

  /// Null for a deployment token.
  final String? refreshToken;

  /// When [accessToken] stops working; null when Hermes did not say.
  final DateTime? expiresAt;

  /// When this pair was issued (to renew short-lived tokens half way).
  final DateTime? issuedAt;

  /// The Hermes login provider (`basic`, an OIDC provider's name,
  /// `session-token`).
  final String? provider;
  final String? userId;

  /// The suffix Hermes's Web Access gives its sign-in cookies
  /// (`hermes_session_at_<it>`); sign-out sends the tokens as those cookies.
  /// Null until known.
  final String? cookieGateway;

  /// Marks a token slot that holds a Hermes credential (not a companion
  /// device token).
  static const _marker = 'hermes';

  bool get renewable => refreshToken != null && kind != HermesSignInKind.token;

  /// Whether to renew before the next call: a minute early, or half way for
  /// tokens shorter than two minutes.
  bool needsRenewal(DateTime now) {
    final end = expiresAt;
    if (!renewable || end == null) return false;
    final start = issuedAt ?? end.subtract(const Duration(hours: 12));
    final halfLife = end.difference(start) ~/ 2;
    final early = Duration(
      milliseconds: min(60000, max(0, halfLife.inMilliseconds)),
    );
    return !now.isBefore(end.subtract(early));
  }

  HermesCredential copyWith({String? cookieGateway}) => HermesCredential(
    kind: kind,
    accessToken: accessToken,
    refreshToken: refreshToken,
    expiresAt: expiresAt,
    issuedAt: issuedAt,
    provider: provider,
    userId: userId,
    cookieGateway: cookieGateway ?? this.cookieGateway,
  );

  /// From the JSON of `/auth/native/token` or `/auth/native/refresh`
  /// (`access_token`, `refresh_token`, `expires_at` in epoch seconds,
  /// `provider`, `user_id`).
  static HermesCredential fromTokenResponse(
    Object? body, {
    required HermesSignInKind kind,
    required DateTime now,
    String? cookieGateway,
  }) {
    final m = body is Map ? body : const <String, Object?>{};
    final access = m['access_token'];
    if (access is! String || access.isEmpty) {
      throw const FormatException('Hermes sent no access token');
    }
    final refresh = m['refresh_token'];
    final expires = m['expires_at'];
    return HermesCredential(
      kind: kind,
      accessToken: access,
      refreshToken: refresh is String && refresh.isNotEmpty ? refresh : null,
      expiresAt: expires is num
          ? DateTime.fromMillisecondsSinceEpoch(
              (expires * 1000).round(),
              isUtc: true,
            )
          : null,
      issuedAt: now.toUtc(),
      provider: m['provider'] is String ? m['provider'] as String : null,
      userId: m['user_id'] is String ? m['user_id'] as String : null,
      cookieGateway: cookieGateway,
    );
  }

  String encode() => jsonEncode({
    'v': 1,
    'type': _marker,
    'kind': kind.name,
    'access': accessToken,
    'refresh': ?refreshToken,
    'expiresAt': ?expiresAt?.toUtc().toIso8601String(),
    'issuedAt': ?issuedAt?.toUtc().toIso8601String(),
    'provider': ?provider,
    'userId': ?userId,
    'cookieGateway': ?cookieGateway,
  });

  /// Reads what [encode] wrote; null for anything else (a companion device
  /// token, garbage).
  static HermesCredential? decode(String? text) {
    if (text == null || !text.startsWith('{')) return null;
    final Object? json;
    try {
      json = jsonDecode(text);
    } on FormatException {
      return null;
    }
    if (json is! Map || json['type'] != _marker) return null;
    final j = json;
    final access = j['access'];
    final kind = HermesSignInKind.values
        .where((k) => k.name == j['kind'])
        .firstOrNull;
    if (access is! String || access.isEmpty || kind == null) return null;
    String? s(String key) => j[key] is String ? j[key] as String : null;
    DateTime? t(String key) {
      final v = s(key);
      return v == null ? null : DateTime.tryParse(v);
    }

    return HermesCredential(
      kind: kind,
      accessToken: access,
      refreshToken: s('refresh'),
      expiresAt: t('expiresAt'),
      issuedAt: t('issuedAt'),
      provider: s('provider'),
      userId: s('userId'),
      cookieGateway: s('cookieGateway'),
    );
  }

  /// Whether [text] (a token slot's value) is a Hermes credential.
  static bool isHermes(String? text) => decode(text) != null;
}

/// One Hermes machine's sign-in in secure storage.
///
/// It lives in the machine's token slot ([DeviceTokenStore.forServer]), so
/// the multi-machine plumbing (signed-in checks, the active slot the pairing
/// state reads, forgetting a machine) works for Hermes machines unchanged.
/// When the machine is the active one, the active slot is kept in step on
/// every renewal.
class HermesCredentialStore {
  HermesCredentialStore(this.machine, [FlutterSecureStorage? storage])
    : _storage = storage ?? DeviceTokenStore.defaultStorage;

  /// The machine's address (its id in [ServerStore]).
  final String machine;
  final FlutterSecureStorage _storage;

  Future<HermesCredential?> read() async => HermesCredential.decode(
    await DeviceTokenStore.forServer(machine, _storage).read(),
  );

  Future<void> write(HermesCredential credential) async {
    final text = credential.encode();
    await DeviceTokenStore.forServer(machine, _storage).write(text);
    if (await ServerStore(_storage).readUrl() == machine) {
      await DeviceTokenStore(_storage).write(text);
    }
  }

  /// Forgets the sign-in, in the active slot too when the machine is the
  /// active one (the machine's slot falls back to it).
  Future<void> clear() async {
    await DeviceTokenStore.forServer(machine, _storage).clear();
    if (await ServerStore(_storage).readUrl() == machine) {
      await DeviceTokenStore(_storage).clear();
    }
  }
}
