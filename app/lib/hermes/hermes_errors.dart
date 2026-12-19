/// What went wrong talking to a Hermes machine directly. [HermesRest],
/// [HermesSocket] and [HermesSignIn] throw only these; the backend adapter
/// turns them into the contract's problem answers (see README.md).
sealed class HermesException implements Exception {
  const HermesException(this.message);

  /// For logs, never shown as is.
  final String message;

  @override
  String toString() => '$runtimeType($message)';
}

/// Hermes did not answer: no network, DNS, TLS, a timeout or a refused
/// connection.
final class HermesUnreachable extends HermesException {
  const HermesUnreachable(super.message);
}

/// Hermes no longer accepts this phone's sign-in, and renewing it failed:
/// the user signs in again.
final class HermesSignedOut extends HermesException {
  const HermesSignedOut([super.message = 'signed out']);
}

/// Hermes answered an HTTP error.
final class HermesHttpError extends HermesException {
  const HermesHttpError(
    this.status, {
    this.detail,
    this.retryAfter,
    String? message,
  }) : super(message ?? 'Hermes answered $status');

  final int status;

  /// Hermes's own `detail` (or `error`), cut short.
  final String? detail;

  /// From `Retry-After`, when Hermes sent one.
  final Duration? retryAfter;
}

/// Hermes answered a JSON-RPC call on `/api/ws` with an error.
final class HermesRpcError extends HermesException {
  const HermesRpcError(this.code, String message, {this.data}) : super(message);

  final int code;
  final Object? data;
}

/// The `/api/ws` socket closed (or was paused for the background) while a
/// call waited for its answer. Whether Hermes ran the call is not known.
final class HermesSocketClosed extends HermesException {
  const HermesSocketClosed(super.message);
}

/// A call got no answer in time.
final class HermesTimeout extends HermesException {
  const HermesTimeout(super.message);
}

/// Hermes answered something this app cannot read.
final class HermesProtocolError extends HermesException {
  const HermesProtocolError(super.message);
}

/// The address answered, but not as Hermes's Web Access.
final class HermesNotHermes extends HermesException {
  const HermesNotHermes(super.message);
}

/// Hermes refused the username and password, or the token.
final class HermesSignInRefused extends HermesException {
  const HermesSignInRefused(super.message);
}

/// Too many sign-in attempts.
final class HermesSignInRateLimited extends HermesException {
  const HermesSignInRateLimited([this.retryAfter])
    : super('too many sign-in attempts');

  final Duration? retryAfter;
}

/// This Hermes does not offer the sign-in asked for (no such provider, or
/// no browser sign-in on this phone).
final class HermesSignInUnavailable extends HermesException {
  const HermesSignInUnavailable(super.message);
}

/// The browser sign-in was not finished in time, or was cancelled.
final class HermesSignInCancelled extends HermesException {
  const HermesSignInCancelled([super.message = 'sign-in not finished']);
}
