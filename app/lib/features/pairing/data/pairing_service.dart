import 'package:companion_api/companion_api.dart';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/auth/device_session.dart';
import '../../../core/auth/pairing_link.dart';
import '../../../core/auth/device_token_store.dart';
import '../../../core/network/failure.dart';
import '../../../core/network/interceptors.dart';
import '../../../core/version.dart';
import '../../../data/remote/providers.dart';

sealed class PairingOutcome {
  const PairingOutcome();
}

/// The device token is stored; the app is paired.
final class Paired extends PairingOutcome {
  const Paired();
}

/// The server needs a newer app (`minAppVersion` above ours, or an
/// `apiVersion` other than 1). Nothing was stored.
final class UpdateNeeded extends PairingOutcome {
  const UpdateNeeded({this.minAppVersion});
  final String? minAppVersion;
}

/// `POST /pair`, then `GET /capabilities`, then keeps the token (spec §8) and
/// makes the machine the active one; machines paired before stay paired.
/// Failures are thrown as [Failure].
class PairingService {
  PairingService({
    required this._session,
    required this._store,
    required this._onUrl,
    Dio Function(String baseUrl, {String? token})? dioFor,
    this.app = appVersion,
  }) : _dioFor = dioFor ?? _defaultDio;

  final DeviceSession _session;
  final ServerStore _store;
  final Future<void> Function(String) _onUrl;
  final Dio Function(String baseUrl, {String? token}) _dioFor;
  final String app;

  static Dio _defaultDio(String baseUrl, {String? token}) {
    final dio = Dio(
      BaseOptions(
        baseUrl: baseUrl,
        connectTimeout: const Duration(seconds: 10),
        receiveTimeout: const Duration(seconds: 20),
        headers: {'Authorization': ?(token == null ? null : 'Bearer $token')},
      ),
    );
    dio.interceptors.add(FailureInterceptor());
    return dio;
  }

  Future<PairingOutcome> pair(
    PairingLink link, {
    required String deviceName,
    required String platform,
  }) async {
    try {
      final paired = await CompanionApi(_dioFor(link.baseUrl)).api.pair(
        body: PairRequest(
          code: link.code,
          deviceName: deviceName,
          platform: platform,
        ),
      );
      final api = CompanionApi(_dioFor(link.baseUrl, token: paired.token)).api;
      final c = await api.getCapabilities();
      if (!isServerCompatible(
        apiVersion: c.apiVersion.value,
        minAppVersion: c.minAppVersion,
        app: app,
      )) {
        // This phone cannot use the token: do not leave it listed.
        await api
            .revokeDevice(id: paired.deviceId)
            .then<void>((_) {}, onError: (Object _) {});
        return UpdateNeeded(minAppVersion: c.minAppVersion);
      }
      // Added to the machines already paired, and made the active one.
      await _store.addMachine(
        PairedMachine(url: link.baseUrl, deviceId: paired.deviceId),
        paired.token,
      );
      await _store.write(url: link.baseUrl, deviceId: paired.deviceId);
      await _onUrl(link.baseUrl);
      await _session.storeToken(paired.token);
      return const Paired();
    } on DioException catch (e) {
      throw Failure.from(e);
    }
  }
}

final pairingServiceProvider = Provider<PairingService>(
  (ref) => PairingService(
    session: ref.watch(deviceSessionProvider),
    store: ref.watch(serverStoreProvider),
    onUrl: ref.read(serverUrlProvider.notifier).set,
  ),
);
