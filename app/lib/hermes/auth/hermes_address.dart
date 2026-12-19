/// A Hermes machine's address: its Web Access (dashboard) URL, as the phone
/// reaches it. It is the machine's id in [ServerStore].
abstract final class HermesAddress {
  /// An http(s) URL without a trailing slash (`https://` added when no
  /// scheme was typed), or null.
  static String? normalize(String input) {
    var text = input.trim();
    if (text.isEmpty) return null;
    if (!text.contains('://')) text = 'https://$text';
    final uri = Uri.tryParse(text);
    if (uri == null ||
        !(uri.scheme == 'http' || uri.scheme == 'https') ||
        uri.host.isEmpty) {
      return null;
    }
    return text.replaceFirst(RegExp(r'/+$'), '');
  }

  /// What a QR on the machine can carry: the address itself, or
  /// `botbotbot://hermes?u=<address>` (an older `botbotbot://pair?u=` link
  /// gives its address too). Null for anything else.
  static String? fromScan(String text) {
    final trimmed = text.trim();
    final uri = Uri.tryParse(trimmed);
    if (uri == null) return null;
    if (uri.scheme == 'botbotbot' &&
        (uri.host == 'hermes' || uri.host == 'pair')) {
      return normalize(uri.queryParameters['u'] ?? '');
    }
    if (uri.scheme == 'http' || uri.scheme == 'https') {
      return normalize(trimmed);
    }
    return null;
  }

  /// The `/api/ws` URL of [address] (`ws://` for `http://`, `wss://` for
  /// `https://`), keeping a path prefix.
  static Uri socketUri(String address) {
    final base = Uri.parse(address);
    final path = base.path.endsWith('/') ? base.path : '${base.path}/';
    return base.replace(
      scheme: base.scheme == 'https' ? 'wss' : 'ws',
      path: '${path}api/ws',
    );
  }
}
