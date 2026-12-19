import '../../core/network/failure.dart';
import 'app_gateway.dart';

/// The wait for a 429 that gave no `Retry-After`.
const defaultBusyWait = Duration(seconds: 5);

/// Maps a [Failure] (or anything [Failure.from] reads) to a [RemoteError].
RemoteError remoteErrorOf(Object error) {
  if (error is RemoteError) return error;
  return switch (Failure.from(error)) {
    Offline() => const OfflineError(),
    Busy(:final retryAfter) => BusyError(retryAfter ?? defaultBusyWait),
    Revoked() => const AuthError(revoked: true),
    Unauthorized() => const AuthError(),
    AlreadyResolved(:final code) => RejectedError(
      code ?? 'already_resolved',
      status: 409,
    ),
    Expired(:final code) => RejectedError(code ?? 'expired', status: 410),
    Unanswerable(:final code) => RejectedError(
      code ?? 'unanswerable',
      status: 422,
    ),
    IncompatibleServer(:final code) => RejectedError(
      code ?? 'incompatible_server',
    ),
    ServerUnavailable(:final code, :final statusCode) => TransientError(
      code ?? 'http_$statusCode',
    ),
    // A call the app does not answer from Hermes: retrying cannot help.
    Unknown(code: 'not_moved_yet', :final detail) => RejectedError(
      'not_moved_yet',
      status: 501,
      detail: detail,
    ),
    Unknown(:final statusCode, :final code, :final detail) =>
      statusCode != null && statusCode >= 400 && statusCode < 500
          ? RejectedError(code ?? 'http_$statusCode', status: statusCode)
          : TransientError(code ?? detail),
  };
}
