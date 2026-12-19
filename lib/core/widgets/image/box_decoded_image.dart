import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';

/// The size to decode an [intrinsicWidth] × [intrinsicHeight] picture at so
/// it fills a [boxWidth] × [boxHeight] box (physical pixels) drawn with [fit]:
/// the aspect ratio is kept, and never more pixels than the picture has.
///
/// Why not `memCacheWidth` + `memCacheHeight`: with both set, Flutter's
/// `ResizeImage` decodes to exactly that size, so a 2:1 photo in a square
/// avatar is squashed instead of cropped.
ui.TargetImageSize decodeSizeFor({
  required int intrinsicWidth,
  required int intrinsicHeight,
  required int boxWidth,
  required int boxHeight,
  required BoxFit fit,
}) {
  final sx = boxWidth / intrinsicWidth;
  final sy = boxHeight / intrinsicHeight;
  final scale = switch (fit) {
    // The picture covers the box (cropped), so its short side meets it.
    BoxFit.cover => math.max(sx, sy),
    BoxFit.fitWidth => sx,
    BoxFit.fitHeight => sy,
    // Stretched to the box anyway.
    BoxFit.fill => null,
    BoxFit.contain || BoxFit.scaleDown || BoxFit.none => math.min(sx, sy),
  };
  if (scale == null) {
    return ui.TargetImageSize(
      width: math.min(boxWidth, intrinsicWidth),
      height: math.min(boxHeight, intrinsicHeight),
    );
  }
  if (scale >= 1) {
    return ui.TargetImageSize(width: intrinsicWidth, height: intrinsicHeight);
  }
  return ui.TargetImageSize(
    width: math.max(1, (intrinsicWidth * scale).round()),
    height: math.max(1, (intrinsicHeight * scale).round()),
  );
}

/// Decodes [image] at the size its box shows it ([decodeSizeFor]), so a list
/// of photos holds thumbnails in memory, not camera-sized pictures.
@immutable
class BoxDecodedImage extends ImageProvider<BoxDecodedImageKey> {
  const BoxDecodedImage(
    this.image, {
    required this.width,
    required this.height,
    required this.fit,
  });

  final ImageProvider<Object> image;

  /// The box in physical pixels.
  final int width, height;
  final BoxFit fit;

  @override
  Future<BoxDecodedImageKey> obtainKey(ImageConfiguration configuration) {
    // Stay synchronous when the wrapped provider is (as ResizeImage does).
    BoxDecodedImageKey? syncKey;
    Completer<BoxDecodedImageKey>? completer;
    final inner = image.obtainKey(configuration).then((key) {
      final result = BoxDecodedImageKey._(key, width, height, fit);
      if (completer == null) {
        syncKey = result;
      } else {
        completer.complete(result);
      }
      return result;
    });
    if (syncKey != null) return SynchronousFuture(syncKey!);
    completer = Completer<BoxDecodedImageKey>();
    unawaited(
      inner.catchError((Object e, StackTrace s) {
        completer!.completeError(e, s);
        return BoxDecodedImageKey._(Object(), 0, 0, fit);
      }),
    );
    return completer.future;
  }

  @override
  ImageStreamCompleter loadImage(
    BoxDecodedImageKey key,
    ImageDecoderCallback decode,
  ) {
    Future<ui.Codec> decodeToBox(
      ui.ImmutableBuffer buffer, {
      ui.TargetImageSizeCallback? getTargetSize,
    }) => decode(
      buffer,
      getTargetSize: (w, h) => decodeSizeFor(
        intrinsicWidth: w,
        intrinsicHeight: h,
        boxWidth: key.width,
        boxHeight: key.height,
        fit: key.fit,
      ),
    );
    return image.loadImage(key.inner, decodeToBox);
  }

  @override
  bool operator ==(Object other) =>
      other is BoxDecodedImage &&
      other.image == image &&
      other.width == width &&
      other.height == height &&
      other.fit == fit;

  @override
  int get hashCode => Object.hash(image, width, height, fit);
}

/// The cache key of a [BoxDecodedImage]: one entry per picture and box size.
@immutable
class BoxDecodedImageKey {
  const BoxDecodedImageKey._(this.inner, this.width, this.height, this.fit);

  final Object inner;
  final int width, height;
  final BoxFit fit;

  @override
  bool operator ==(Object other) =>
      other is BoxDecodedImageKey &&
      other.inner == inner &&
      other.width == width &&
      other.height == height &&
      other.fit == fit;

  @override
  int get hashCode => Object.hash(inner, width, height, fit);
}
