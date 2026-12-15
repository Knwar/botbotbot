/// What a pairing QR or the paste field holds: the companion's URL and the
/// one-time code (spec §4, §8).
class PairingLink {
  const PairingLink({required this.baseUrl, required this.code});

  final String baseUrl;
  final String code;

  /// Reads `botbotbot://pair?u=<url>&c=<code>` (the QR). Null for anything
  /// else.
  static PairingLink? fromQr(String text) {
    final uri = Uri.tryParse(text.trim());
    if (uri == null || uri.scheme != 'botbotbot' || uri.host != 'pair') {
      return null;
    }
    final url = normalizeUrl(uri.queryParameters['u'] ?? '');
    final code = normalizeCode(uri.queryParameters['c'] ?? '');
    if (url == null || code.isEmpty) return null;
    return PairingLink(baseUrl: url, code: code);
  }

  /// The pasted link, or a pasted URL and code from separate fields. Returns
  /// null when the URL is not an http(s) address or the code is empty.
  static PairingLink? fromFields(String url, String code) {
    final qr = fromQr(url);
    if (qr != null && code.trim().isEmpty) return qr;
    final base = normalizeUrl(url);
    final c = normalizeCode(code);
    if (base == null || c.isEmpty) return null;
    return PairingLink(baseUrl: base, code: c);
  }

  /// An http(s) URL without a trailing slash, or null.
  static String? normalizeUrl(String input) {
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

  /// The code without spaces or dashes (the companion ignores them too).
  static String normalizeCode(String input) =>
      input.replaceAll(RegExp(r'[\s-]'), '');
}
