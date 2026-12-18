import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_zxing/flutter_zxing.dart';
import 'package:material_ui/material_ui.dart';

/// Draws [data] as a QR code [size] wide. A provider so tests can draw
/// something else (zxing's encoder is native code).
final qrCodeBuilderProvider =
    Provider<Widget Function(String data, double size)>(
      (ref) =>
          (data, size) => ColoredBox(
            // Readers want dark modules on light, whatever the theme.
            color: Colors.white,
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: BarcodeView(
                data,
                width: size,
                height: size,
                errorBuilder: (context, _) => SizedBox.square(dimension: size),
              ),
            ),
          ),
    );

/// A QR code for [data], [size] wide.
class QrCode extends ConsumerWidget {
  const QrCode(this.data, {super.key, this.size = 220});

  final String data;
  final double size;

  @override
  Widget build(BuildContext context, WidgetRef ref) => ClipRRect(
    borderRadius: BorderRadius.circular(12),
    child: ref.watch(qrCodeBuilderProvider)(data, size),
  );
}
