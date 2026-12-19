import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:crypto/crypto.dart' as crypto;
import 'package:pointycastle/export.dart';

/// The sealed preview of a push from Hermes's mobile connector
/// (`push/privacy.py` in hermes-mobile-app-connector 2.0.3): AES-256-GCM
/// under the install's preview key, base64 of `12-byte nonce | ciphertext |
/// 16-byte tag`, with the additional data
/// `"hermes-preview-v1:" + sha256_hex(install_key)` (that hex is the
/// `install_id`).
abstract final class SealedPreview {
  static const _aadPrefix = 'hermes-preview-v1:';
  static const _nonceBytes = 12;
  static const _tagBits = 128;

  /// `sha256_hex(installKey)`, as the connector and the relay name an
  /// install.
  static String installIdOf(String installKey) =>
      crypto.sha256.convert(utf8.encode(installKey)).toString();

  /// The plaintext JSON object, or null when it does not open (another key,
  /// another install, tampered, not base64, not JSON).
  static Map<String, Object?>? open({
    required String data,
    required String previewKey,
    required String installId,
  }) {
    try {
      final raw = base64.decode(data);
      final key = base64.decode(previewKey);
      if (key.length != 32 || raw.length <= _nonceBytes + _tagBits ~/ 8) {
        return null;
      }
      final cipher = GCMBlockCipher(AESEngine())
        ..init(
          false,
          AEADParameters(
            KeyParameter(key),
            _tagBits,
            Uint8List.sublistView(raw, 0, _nonceBytes),
            Uint8List.fromList(utf8.encode('$_aadPrefix$installId')),
          ),
        );
      final plain = cipher.process(Uint8List.sublistView(raw, _nonceBytes));
      final json = jsonDecode(utf8.decode(plain));
      return json is Map ? json.cast<String, Object?>() : null;
    } on Object {
      // InvalidCipherTextException (wrong key or tag), FormatException,
      // ArgumentError: all mean "cannot open".
      return null;
    }
  }

  /// Seals [plaintext] as the connector does. The app uses it for its own
  /// test notification, which goes through the relay like any other.
  static String seal({
    required Map<String, Object?> plaintext,
    required String previewKey,
    required String installId,
    Random? random,
  }) {
    final rnd = random ?? Random.secure();
    final nonce = Uint8List.fromList([
      for (var i = 0; i < _nonceBytes; i++) rnd.nextInt(256),
    ]);
    final cipher = GCMBlockCipher(AESEngine())
      ..init(
        true,
        AEADParameters(
          KeyParameter(base64.decode(previewKey)),
          _tagBits,
          nonce,
          Uint8List.fromList(utf8.encode('$_aadPrefix$installId')),
        ),
      );
    final sealed = cipher.process(
      Uint8List.fromList(utf8.encode(jsonEncode(plaintext))),
    );
    return base64.encode([...nonce, ...sealed]);
  }
}
