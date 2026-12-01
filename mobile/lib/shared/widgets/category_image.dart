import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../core/theme/scale.dart';

const _glyph =
    '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24">'
    '<rect x="3.5" y="3.5" width="7" height="7" rx="2" fill="#D3D6DC"/>'
    '<circle cx="17" cy="7" r="3.5" fill="#D3D6DC"/>'
    '<rect x="3.5" y="13.5" width="7" height="7" rx="2" fill="#D3D6DC"/>'
    '<rect x="13.5" y="13.5" width="7" height="7" rx="2" fill="#E2E4E8"/>'
    '</svg>';

/// Round, cover-cropped category picture. While loading, when [url] is empty
/// and when the image fails, it shows the canvas placeholder: a grey circle
/// with a neutral grid glyph. Shared by the Home grid (50) and the Categories
/// tab (60).
class CategoryImage extends StatelessWidget {
  const CategoryImage({super.key, required this.url, this.size = 50});

  final String? url;

  /// Diameter in canvas pixels.
  final double size;

  @override
  Widget build(BuildContext context) {
    final side = size.w;
    final url = this.url;
    final dpr = MediaQuery.devicePixelRatioOf(context);
    return ExcludeSemantics(
      child: ClipOval(
        child: SizedBox(
          width: side,
          height: side,
          child: ColoredBox(
            color: const Color(0xFFF3F4F6),
            child: url == null || url.isEmpty
                ? CategoryImagePlaceholder(size: side)
                : CachedNetworkImage(
                    imageUrl: url,
                    fit: BoxFit.cover,
                    width: side,
                    height: side,
                    memCacheWidth: (side * dpr).round(),
                    fadeInDuration: MediaQuery.disableAnimationsOf(context)
                        ? Duration.zero
                        : const Duration(milliseconds: 150),
                    placeholder: (context, _) =>
                        CategoryImagePlaceholder(size: side),
                    errorWidget: (context, _, _) =>
                        CategoryImagePlaceholder(size: side),
                  ),
          ),
        ),
      ),
    );
  }
}

/// The glyph (44% of the circle: 22 in the 50 canvas circle) centred on the
/// parent's grey fill.
class CategoryImagePlaceholder extends StatelessWidget {
  const CategoryImagePlaceholder({super.key, required this.size});

  final double size;

  @override
  Widget build(BuildContext context) => Center(
    child: SvgPicture.string(_glyph, width: size * 0.44, height: size * 0.44),
  );
}
