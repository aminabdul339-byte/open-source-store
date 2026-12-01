import 'dart:typed_data';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:photo_view/photo_view.dart';
import 'package:photo_view/photo_view_gallery.dart';

import '../../../core/theme/scale.dart';
import 'product_icons.dart';

/// Hero tag shared by a gallery image and its slide in the preview.
String productImageHeroTag(int index) => 'product-image-$index';

/// Full-screen image preview (canvas "Image preview"): black page, pinch
/// zoom, swipe between images, "n / N" counter and a close button. Pass URLs
/// in [images] or bytes in [localImages].
Future<void> showImagePreview(
  BuildContext context, {
  List<String> images = const [],
  List<Uint8List>? localImages,
  required int initialIndex,
  bool hero = true,
}) {
  return Navigator.of(context, rootNavigator: true).push<void>(
    PageRouteBuilder<void>(
      opaque: false,
      barrierColor: Colors.black,
      transitionDuration: const Duration(milliseconds: 200),
      reverseTransitionDuration: const Duration(milliseconds: 200),
      pageBuilder: (context, _, _) => ImagePreviewPage(
        images: images,
        localImages: localImages,
        initialIndex: initialIndex,
        hero: hero,
      ),
      transitionsBuilder: (context, animation, _, child) =>
          FadeTransition(opacity: animation, child: child),
    ),
  );
}

class ImagePreviewPage extends StatefulWidget {
  const ImagePreviewPage({
    super.key,
    this.images = const [],
    this.localImages,
    required this.initialIndex,
    this.hero = true,
  });

  final List<String> images;
  final List<Uint8List>? localImages;
  final int initialIndex;

  /// Whether the image flies in from the gallery (same [productImageHeroTag]).
  final bool hero;

  @override
  State<ImagePreviewPage> createState() => _ImagePreviewPageState();
}

class _ImagePreviewPageState extends State<ImagePreviewPage> {
  late final PageController _controller = PageController(
    initialPage: widget.initialIndex,
  );
  late int _index = widget.initialIndex;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.paddingOf(context).top;
    final localImages = widget.localImages;
    final total = localImages?.length ?? widget.images.length;
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        fit: StackFit.expand,
        children: [
          PhotoViewGallery.builder(
            pageController: _controller,
            itemCount: total,
            backgroundDecoration: const BoxDecoration(color: Colors.black),
            onPageChanged: (index) => setState(() => _index = index),
            builder: (context, index) => PhotoViewGalleryPageOptions(
              imageProvider: localImages == null
                  ? CachedNetworkImageProvider(widget.images[index])
                  : MemoryImage(localImages[index]),
              heroAttributes: widget.hero
                  ? PhotoViewHeroAttributes(tag: productImageHeroTag(index))
                  : null,
              minScale: PhotoViewComputedScale.contained,
              maxScale: PhotoViewComputedScale.covered * 4,
              errorBuilder: (context, _, _) => const Center(
                child: Icon(
                  Icons.image_outlined,
                  color: Colors.white54,
                  size: 48,
                ),
              ),
            ),
          ),
          PositionedDirectional(
            top: top + 11.w,
            start: 0,
            end: 0,
            child: IgnorePointer(
              child: Text(
                '${_index + 1} / $total',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.white, fontSize: 13.sp),
              ),
            ),
          ),
          PositionedDirectional(
            top: top + 3.w,
            end: 12.w,
            child: Semantics(
              button: true,
              label: 'Close'.tr(),
              excludeSemantics: true,
              child: GestureDetector(
                onTap: () => Navigator.of(context).maybePop(),
                child: Container(
                  width: 40.w,
                  height: 40.w,
                  decoration: const BoxDecoration(
                    shape: BoxShape.circle,
                    color: Color(0x24FFFFFF),
                  ),
                  alignment: Alignment.center,
                  child: svgIcon(closeSvg, size: 18.w),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
