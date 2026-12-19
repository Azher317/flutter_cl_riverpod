import 'package:app/core/utils/constants/sizes.dart';
import 'package:app/core/utils/extensions/common_extensions.dart';
import 'package:app/core/widgets/image/box_decoded_image.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:skeletonizer/skeletonizer.dart';

/// A network image that never makes the layout jump:
///
/// - its box has its size ([width] × [height], or [aspectRatio] of the width
///   it is given) before the image arrives;
/// - a shimmer while it loads, then the image fades in over
///   [Time.imageFade] (at once with reduced motion, or from memory);
/// - on failure a broken-image button (at least 48 × 48 dp where the box
///   allows) that tries again;
/// - decoded at the size it is shown (box × device pixel ratio, capped at
///   [devicePixelRatioCap]), keeping its aspect ratio ([BoxDecodedImage]).
///
/// Disk cache: `cached_network_image`.
class CachedImage extends StatefulWidget {
  const CachedImage(
    this.url, {
    super.key,
    this.width,
    this.height,
    this.aspectRatio,
    this.fit = BoxFit.cover,
    this.radius = BorderSize.large,
    this.devicePixelRatioCap = 2.0,
    this.cacheKey,
    this.semanticLabel,
  });

  final String? url;
  final double? width;
  final double? height;

  /// Width / height of the box when only one side is known (a full-width
  /// photo in a list: `aspectRatio: 16 / 9`). The real picture's ratio,
  /// from the API, so nothing moves when it loads.
  final double? aspectRatio;
  final BoxFit fit;
  final double radius;
  final double devicePixelRatioCap;

  /// Pass a stable key when [url] carries expiring/signed query params, so the
  /// same asset maps to one cache entry instead of re-downloading each time.
  final String? cacheKey;

  final String? semanticLabel;

  /// Where the bytes come from; tests swap in an in-memory picture.
  @visibleForTesting
  static ImageProvider<Object> Function(String url, String? cacheKey)
  providerFor = (url, cacheKey) =>
      CachedNetworkImageProvider(url, cacheKey: cacheKey);

  @override
  State<CachedImage> createState() => _CachedImageState();
}

class _CachedImageState extends State<CachedImage> {
  int _retryCount = 0;

  @override
  Widget build(BuildContext context) {
    final borderRadius = BorderRadius.circular(widget.radius);
    final resolved = widget.url?.trim();

    Widget box(Size? size) => ClipRRect(
      borderRadius: borderRadius,
      // Null/blank URL never touches the network.
      child: resolved == null || resolved.isEmpty
          ? _errorBox(context)
          : _image(context, resolved, size),
    );

    Widget child;
    if (widget.width != null && widget.height != null) {
      child = box(Size(widget.width!, widget.height!));
    } else {
      child = LayoutBuilder(
        builder: (context, constraints) => box(
          constraints.hasBoundedWidth && constraints.hasBoundedHeight
              ? constraints.biggest
              : null,
        ),
      );
    }
    if (widget.aspectRatio != null) {
      child = AspectRatio(aspectRatio: widget.aspectRatio!, child: child);
    }
    return SizedBox(width: widget.width, height: widget.height, child: child);
  }

  Widget _image(BuildContext context, String url, Size? size) {
    final dpr = MediaQuery.devicePixelRatioOf(context)
        .clamp(1.0, widget.devicePixelRatioCap);
    final source = CachedImage.providerFor(url, widget.cacheKey);
    final ImageProvider<Object> image = size == null || size.isEmpty
        ? source
        : BoxDecodedImage(
            source,
            width: (size.width * dpr).round(),
            height: (size.height * dpr).round(),
            fit: widget.fit,
          );
    final fade = context.reduceMotion ? Duration.zero : Time.imageFade;

    return Semantics(
      image: true,
      label: widget.semanticLabel,
      child: Image(
        key: ValueKey(_retryCount),
        image: image,
        width: size?.width,
        height: size?.height,
        fit: widget.fit,
        excludeFromSemantics: true,
        frameBuilder: (context, child, frame, wasSynchronouslyLoaded) {
          // From memory: no shimmer, no fade.
          if (wasSynchronouslyLoaded) return child;
          return Stack(
            fit: StackFit.passthrough,
            children: [
              if (frame == null) Positioned.fill(child: _skeleton(context)),
              AnimatedOpacity(
                opacity: frame == null ? 0 : 1,
                duration: fade,
                curve: Curves.easeOut,
                child: child,
              ),
            ],
          );
        },
        errorBuilder: (context, _, _) => _errorBox(
          context,
          onRetry: () {
            // A failed picture is not cached; drop any half entry anyway.
            image.evict();
            setState(() => _retryCount++);
          },
        ),
      ),
    );
  }

  Widget _errorBox(BuildContext context, {VoidCallback? onRetry}) {
    final scheme = Theme.of(context).colorScheme;
    final icon = Icon(
      Icons.broken_image_outlined,
      color: scheme.onSurfaceVariant,
    );
    return ColoredBox(
      color: scheme.surfaceContainerHighest,
      child: Center(
        child: onRetry == null
            ? icon
            // A 48 × 48 tap area (smaller only when the box itself is).
            : IconButton(
                style: IconButton.styleFrom(
                  minimumSize: const Size.square(kMinInteractiveDimension),
                ),
                tooltip: context.l10n.retry,
                onPressed: onRetry,
                icon: icon,
              ),
      ),
    );
  }

  // The default shimmer follows the app theme's brightness, not the phone's
  // (skeletonizer 3 reads the phone's unless told), so a user who picked
  // dark in the app on a light phone still gets the dark shimmer.
  Widget _skeleton(BuildContext context) => SkeletonizerConfig(
    data: SkeletonizerConfigData(brightness: Theme.of(context).brightness),
    child: Skeletonizer(child: _bone()),
  );

  Widget _bone() => LayoutBuilder(
    builder: (context, constraints) => Bone(
      width: constraints.hasBoundedWidth
          ? constraints.maxWidth
          : widget.width ?? 74,
      height: constraints.hasBoundedHeight
          ? constraints.maxHeight
          : widget.height ?? 74,
      borderRadius: BorderRadius.circular(widget.radius),
    ),
  );
}
