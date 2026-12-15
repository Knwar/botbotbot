import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_zxing/flutter_zxing.dart';
import 'package:material_ui/material_ui.dart';

import '../../../l10n/gen/app_localizations.dart';

/// Builds the camera view that reports each scanned QR text. A provider so
/// tests can swap the camera for a button.
typedef QrScannerBuilder = Widget Function(
  BuildContext context,
  ValueChanged<String> onCode,
);

final qrScannerBuilderProvider = Provider<QrScannerBuilder>(
  (ref) =>
      (context, onCode) => ZxingQrScanner(onCode: onCode),
);

/// The camera view, over flutter_zxing (no Google ML Kit, so it is allowed
/// in the foss flavor).
class ZxingQrScanner extends StatefulWidget {
  const ZxingQrScanner({super.key, required this.onCode});

  final ValueChanged<String> onCode;

  @override
  State<ZxingQrScanner> createState() => _ZxingQrScannerState();
}

class _ZxingQrScannerState extends State<ZxingQrScanner> {
  final _controller = ScannerController(formats: {BarcodeFormat.qrCode});

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return BarcodeScanner(
      controller: _controller,
      onDetect: (capture) => widget.onCode(capture.barcode.text),
      errorBuilder: (context, error) => Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(
            l10n.pairingCameraUnavailable,
            textAlign: TextAlign.center,
          ),
        ),
      ),
    );
  }
}
