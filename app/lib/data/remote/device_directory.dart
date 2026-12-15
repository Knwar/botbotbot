import 'package:companion_api/companion_api.dart' show Device;

/// The devices paired with the companion (`/devices`), for the settings
/// screen. Errors are [RemoteError]s (see companion_gateway.dart).
abstract interface class DeviceDirectory {
  /// `GET /devices`: revoked devices included.
  Future<List<Device>> listDevices();

  /// `DELETE /devices/{id}`; revoking a revoked device is a no-op.
  Future<void> revokeDevice(String id);
}
