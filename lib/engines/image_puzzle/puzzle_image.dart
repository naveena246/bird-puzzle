import 'dart:ui' as ui;

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Decodes a bundled image once. Large images are scaled down to [maxSide]
/// wide; smaller ones keep their own size (they are never blown up, which
/// would only cost memory).
Future<ui.Image> decodePuzzleImage(String asset, {int maxSide = 1200}) async {
  final data = await rootBundle.load(asset);
  final buffer = await ui.ImmutableBuffer.fromUint8List(
    data.buffer.asUint8List(),
  );
  final descriptor = await ui.ImageDescriptor.encoded(buffer);
  final codec = await descriptor.instantiateCodec(
    targetWidth: descriptor.width > maxSide ? maxSide : null,
  );
  final frame = await codec.getNextFrame();
  codec.dispose();
  descriptor.dispose();
  buffer.dispose();
  return frame.image;
}

/// Cache keyed by asset path (14 bundled paintings, each at most 1200 px wide).
final puzzleImageProvider = FutureProvider.family<ui.Image, String>(
  (ref, asset) => decodePuzzleImage(asset),
);

/// Centre-crop [image] to [aspect] (width / height); returns the source rect.
ui.Rect coverCrop(ui.Image image, double aspect) {
  final iw = image.width.toDouble(), ih = image.height.toDouble();
  final ia = iw / ih;
  if (ia > aspect) {
    final w = ih * aspect;
    return ui.Rect.fromLTWH((iw - w) / 2, 0, w, ih);
  }
  final h = iw / aspect;
  return ui.Rect.fromLTWH(0, (ih - h) / 2, iw, h);
}
