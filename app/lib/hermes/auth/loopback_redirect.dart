import 'dart:async';
import 'dart:convert';
import 'dart:io';

/// The page the browser shows once it has handed the sign-in back to the
/// app (strings from the app's ARB, escaped here).
class BrowserDonePage {
  const BrowserDonePage({required this.title, required this.message});

  final String title;
  final String message;

  String html() {
    const e = HtmlEscape();
    return '<!doctype html><html><head><meta charset="utf-8">'
        '<meta name="viewport" content="width=device-width,initial-scale=1">'
        '<title>${e.convert(title)}</title></head>'
        '<body style="font-family:sans-serif;margin:3em 1.5em">'
        '<h1>${e.convert(title)}</h1><p>${e.convert(message)}</p>'
        '</body></html>';
  }
}

/// The RFC 8252 loopback redirect of Hermes's native sign-in: a one-shot
/// HTTP listener on `127.0.0.1` that the system browser is sent back to
/// (`/auth/native/authorize` only accepts `http://127.0.0.1:<port>/…`).
///
/// It answers the first request to its path, hands its query to [callback],
/// and closes. Anything else gets a 404.
class LoopbackRedirect {
  LoopbackRedirect._(this._server, this._page) {
    _server.listen(_handle, onError: (Object _) {});
  }

  final HttpServer _server;
  final BrowserDonePage _page;
  final _done = Completer<Uri>();

  static const _path = '/botbotbot/signed-in';

  /// Listens on a free port of `127.0.0.1`.
  static Future<LoopbackRedirect> start(BrowserDonePage page) async =>
      LoopbackRedirect._(
        await HttpServer.bind(InternetAddress.loopbackIPv4, 0),
        page,
      );

  /// What to pass as `redirect_uri`.
  Uri get redirectUri =>
      Uri(scheme: 'http', host: '127.0.0.1', port: _server.port, path: _path);

  /// The URI the browser came back with (its query holds `code` and
  /// `state`, or `error`).
  Future<Uri> get callback => _done.future;

  Future<void> _handle(HttpRequest request) async {
    final res = request.response;
    if (request.uri.path != _path || _done.isCompleted) {
      res.statusCode = HttpStatus.notFound;
      await res.close();
      return;
    }
    res.headers
      ..contentType = ContentType.html
      ..set('cache-control', 'no-store');
    res.write(_page.html());
    await res.close();
    _done.complete(request.uri);
    unawaited(close());
  }

  Future<void> close() => _server.close(force: true);
}
