import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:companion_api/companion_api.dart' as api;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/remote/management.dart';

/// The Hermes the companion uses (`GET /hermes/connection`): how it is
/// reached, the sign-in, each requirement checked now, the features it has,
/// its bots and the permissions the user gave.
final hermesConnectionProvider =
    FutureProvider.autoDispose<api.HermesConnection>(
      (ref) => manage(() => ref.watch(apiClientProvider).getHermesConnection()),
    );

/// The number of requirements that are missing.
int missingChecks(api.HermesConnection c) =>
    c.checks.where((x) => x.status == api.HermesCheckStatus.missing).length;

/// A redirect the browser sign-in comes back to: a one-time listener on this
/// phone's loopback (RFC 8252), as Hermes's own desktop app uses.
abstract class LoopbackRedirect {
  /// `http://127.0.0.1:<port>/callback`.
  String get redirectUri;

  /// The redirect's query (`code`, `state`) once the browser comes back.
  Future<Map<String, String>> get result;

  Future<void> close();
}

/// Opens a [LoopbackRedirect]; [donePage] is what the browser shows after.
typedef LoopbackOpener = Future<LoopbackRedirect> Function(String donePage);

/// The loopback listener the browser sign-in uses. Tests replace it.
final loopbackRedirectProvider = Provider<LoopbackOpener>(
  (ref) => _IoLoopbackRedirect.open,
);

class _IoLoopbackRedirect implements LoopbackRedirect {
  _IoLoopbackRedirect(this._server, this._donePage) {
    _sub = _server.listen(_handle);
  }

  static Future<LoopbackRedirect> open(String donePage) async {
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    return _IoLoopbackRedirect(server, donePage);
  }

  final HttpServer _server;
  final String _donePage;
  late final StreamSubscription<HttpRequest> _sub;
  final _done = Completer<Map<String, String>>();

  @override
  String get redirectUri => 'http://127.0.0.1:${_server.port}/callback';

  @override
  Future<Map<String, String>> get result => _done.future;

  Future<void> _handle(HttpRequest req) async {
    if (req.uri.path != '/callback') {
      req.response.statusCode = HttpStatus.notFound;
      await req.response.close();
      return;
    }
    final page =
        '<!doctype html><meta charset="utf-8">'
        '<meta name="viewport" content="width=device-width">'
        '<p style="font:18px system-ui;margin:2em">'
        '${const HtmlEscape().convert(_donePage)}</p>';
    req.response
      ..statusCode = HttpStatus.ok
      ..headers.contentType = ContentType.html
      ..write(page);
    await req.response.close();
    if (!_done.isCompleted) _done.complete(req.uri.queryParameters);
  }

  @override
  Future<void> close() async {
    await _sub.cancel();
    await _server.close(force: true);
  }
}
