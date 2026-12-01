import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import 'skeleton_box.dart';

/// Remote image with a skeleton while loading and a neutral fallback on error
/// or empty URL. The decode size follows the laid-out width x device pixel
/// ratio (`memCacheWidth`), so large originals are not decoded in full.
/// Give it a bounded size (explicit, or a parent such as `AspectRatio`).
class AppNetworkImage extends StatelessWidget {
  const AppNetworkImage({
    super.key,
    required this.url,
    this.width,
    this.height,
    this.fit = BoxFit.cover,
    this.radius = 0,
    this.semanticLabel,
  });

  final String? url;
  final double? width;
  final double? height;
  final BoxFit fit;
  final double radius;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final dpr = MediaQuery.devicePixelRatioOf(context);
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: SizedBox(
        width: width,
        height: height,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final url = this.url;
            if (url == null || url.isEmpty) return const _ImageFallback();
            final laidOut = constraints.hasBoundedWidth
                ? constraints.maxWidth
                : width;
            final cacheWidth = laidOut == null || laidOut <= 0
                ? null
                : (laidOut * dpr).round();
            return CachedNetworkImage(
              imageUrl: url,
              fit: fit,
              width: laidOut,
              height: height,
              memCacheWidth: cacheWidth,
              fadeInDuration: MediaQuery.disableAnimationsOf(context)
                  ? Duration.zero
                  : const Duration(milliseconds: 150),
              imageBuilder: semanticLabel == null
                  ? null
                  : (context, provider) => Semantics(
                      image: true,
                      label: semanticLabel,
                      child: Image(image: provider, fit: fit),
                    ),
              placeholder: (context, _) => const SizedBox.expand(
                child: SkeletonBox(height: double.infinity, radius: 0),
              ),
              errorWidget: (context, _, _) => const _ImageFallback(),
            );
          },
        ),
      ),
    );
  }
}

class _ImageFallback extends StatelessWidget {
  const _ImageFallback();

  @override
  Widget build(BuildContext context) {
    return const ColoredBox(
      color: AppColors.placeholderSurface,
      child: Center(
        child: Icon(
          Icons.image_outlined,
          color: AppColors.placeholder,
          size: 24,
        ),
      ),
    );
  }
}
