import 'package:dio/dio.dart';

import 'auth/hermes_address.dart';
import 'auth/hermes_credential.dart';
import 'auth/hermes_sign_in.dart';
import 'backend/hermes_backend.dart';
import 'backend/hermes_backend_adapter.dart';
import 'hermes_errors.dart';
import 'rest/hermes_rest.dart';
import 'socket/hermes_socket.dart';

/// Everything the app holds for one Hermes machine: its stored sign-in, the
/// dashboard client, the one shared `/api/ws` socket, and the backend
/// adapter that answers the app's contract from them.
///
/// Get it from `hermesMachineProvider(address)`; build one by hand only in
/// tests and tools.
class HermesMachine {
  HermesMachine({
    required this.address,
    HermesCredentialStore? store,
    void Function()? onSignedOut,
    HttpClientAdapter? httpAdapter,
    HermesSocketConnector? connect,
    bool logNetwork = false,
    DateTime Function()? now,
  }) : credentials = store ?? HermesCredentialStore(address),
       signIn = HermesSignIn(address, adapter: httpAdapter, now: now) {
    rest = HermesRest(
      address: address,
      credentials: credentials,
      signIn: signIn,
      onSignedOut: onSignedOut,
      adapter: httpAdapter,
      logNetwork: logNetwork,
      now: now,
    );
    socket = HermesSocket(
      uri: HermesAddress.socketUri(address),
      token: rest.accessToken,
      onRefused: _socketRefused,
      connect: connect,
    );
    context = HermesContext(
      address: address,
      rest: rest,
      socket: socket,
      now: now,
    );
    adapter = HermesBackendAdapter(context: () => context);
  }

  /// The machine's Web Access address (its id in `ServerStore`).
  final String address;
  final HermesCredentialStore credentials;
  final HermesSignIn signIn;
  late final HermesRest rest;
  late final HermesSocket socket;
  late final HermesContext context;

  /// Install on a dio to answer contract calls from this machine.
  late final HermesBackendAdapter adapter;

  /// The socket upgrade was refused: true when there is a new token to try
  /// at once. `/api/auth/me` tells a stale token (401: renewed, or the
  /// sign-in is reported lost and [HermesSignedOut] stops the socket) from
  /// a refusal for another reason.
  Future<bool> _socketRefused() async {
    final before = (await credentials.read())?.accessToken;
    try {
      await rest.get('/api/auth/me');
    } on HermesSignedOut {
      rethrow;
    } on HermesException {
      return false;
    }
    final after = (await credentials.read())?.accessToken;
    return after != null && after != before;
  }

  /// Ends this phone's sign-in on Hermes (best effort: an unreachable
  /// machine still forgets it here) and forgets the stored credential.
  Future<void> signOut() async {
    final c = await credentials.read();
    if (c != null) {
      try {
        await signIn.signOut(c);
      } on HermesException {
        // Unreachable: the sign-in ends here anyway.
      }
    }
    await credentials.clear();
    await socket.close();
  }

  Future<void> close() async {
    await socket.close();
    rest.close();
    signIn.close();
  }
}
