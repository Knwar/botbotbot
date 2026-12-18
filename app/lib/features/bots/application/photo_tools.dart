import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/foundation.dart' show compute;
import 'package:flutter/widgets.dart' show Matrix4, Rect, Size;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image/image.dart' as img;
import 'package:image_picker/image_picker.dart';

/// Pictures are this many pixels square.
const pictureSide = 512;

/// Backgrounds are at most this many pixels on their long side.
const backgroundSide = 1600;

/// The photo picked from the phone, shrunk to work on (≤ 2048 px).
const _pickSide = 2048.0;

/// Picks a photo from the phone's library; null when the user cancels.
abstract interface class PhotoSource {
  Future<Uint8List?> pick();
}

/// [PhotoSource] on `package:image_picker`: the system photo picker.
class GalleryPhotoSource implements PhotoSource {
  @override
  Future<Uint8List?> pick() async {
    final file = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      maxWidth: _pickSide,
      maxHeight: _pickSide,
      imageQuality: 92,
      requestFullMetadata: false,
    );
    return file?.readAsBytes();
  }
}

final photoSourceProvider = Provider<PhotoSource>(
  (ref) => GalleryPhotoSource(),
);

/// A photo ready to show and crop: upright (EXIF orientation applied),
/// JPEG, and its size in pixels.
typedef PreparedPhoto = ({Uint8List bytes, Size size});

/// Shrinks, crops and encodes photos off the UI thread.
abstract interface class PhotoProcessor {
  /// Upright and at most [_pickSide] px; null when [bytes] is no image.
  Future<PreparedPhoto?> prepare(Uint8List bytes);

  /// The [crop] square of [photo] as a [pictureSide] px JPEG.
  Future<Uint8List> picture(Uint8List photo, Rect crop);

  /// [photo] at most [backgroundSide] px on its long side, as JPEG.
  Future<Uint8List> background(Uint8List photo);
}

/// [PhotoProcessor] on `package:image`, in a background isolate.
class IsolatePhotoProcessor implements PhotoProcessor {
  const IsolatePhotoProcessor();

  @override
  Future<PreparedPhoto?> prepare(Uint8List bytes) async {
    final r = await compute(_prepare, bytes);
    if (r == null) return null;
    return (bytes: r.$1, size: Size(r.$2.toDouble(), r.$3.toDouble()));
  }

  @override
  Future<Uint8List> picture(Uint8List photo, Rect crop) =>
      compute(_picture, (photo, crop.left, crop.top, crop.width));

  @override
  Future<Uint8List> background(Uint8List photo) => compute(_background, photo);
}

final photoProcessorProvider = Provider<PhotoProcessor>(
  (ref) => const IsolatePhotoProcessor(),
);

(Uint8List, int, int)? _prepare(Uint8List bytes) {
  final decoded = img.decodeImage(bytes);
  if (decoded == null) return null;
  var image = img.bakeOrientation(decoded);
  image = _fit(image, _pickSide.toInt());
  return (img.encodeJpg(image, quality: 92), image.width, image.height);
}

Uint8List _picture((Uint8List, double, double, double) a) {
  final (photo, left, top, side) = a;
  final image = img.decodeJpg(photo)!;
  final int x = left.round().clamp(0, image.width - 1);
  final int y = top.round().clamp(0, image.height - 1);
  final int s = side.round().clamp(
    1,
    math.min(image.width - x, image.height - y),
  );
  final square = img.copyCrop(image, x: x, y: y, width: s, height: s);
  final out = s > pictureSide
      ? img.copyResize(
          square,
          width: pictureSide,
          height: pictureSide,
          interpolation: img.Interpolation.average,
        )
      : square;
  return img.encodeJpg(out, quality: 88);
}

Uint8List _background(Uint8List photo) =>
    img.encodeJpg(_fit(img.decodeJpg(photo)!, backgroundSide), quality: 82);

img.Image _fit(img.Image image, int side) {
  final long = math.max(image.width, image.height);
  if (long <= side) return image;
  return image.width >= image.height
      ? img.copyResize(
          image,
          width: side,
          interpolation: img.Interpolation.average,
        )
      : img.copyResize(
          image,
          height: side,
          interpolation: img.Interpolation.average,
        );
}

/// The square of an [image] (in its pixels) that a [viewport]-sized square
/// shows, when the image is laid out to cover the square and then moved
/// and zoomed by [transform] (an `InteractiveViewer`'s).
Rect visibleSquare({
  required Size image,
  required double viewport,
  required Matrix4 transform,
}) {
  final cover = viewport / math.min(image.width, image.height);
  final scale = transform.getMaxScaleOnAxis();
  final t = transform.getTranslation();
  final side = math.min(
    viewport / scale / cover,
    math.min(image.width, image.height),
  );
  final left = (-t.x / scale / cover).clamp(0.0, image.width - side);
  final top = (-t.y / scale / cover).clamp(0.0, image.height - side);
  return Rect.fromLTWH(left, top, side, side);
}
