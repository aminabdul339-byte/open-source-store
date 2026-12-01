import 'dart:async';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:smooth_page_indicator/smooth_page_indicator.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/scale.dart';
import '../../../shared/widgets/app_network_image.dart';
import 'image_preview.dart';
import 'product_icons.dart';
import 'video_slide.dart';

const _orange = Color(0xFFF97316);

/// Gallery (canvas ProductDetail2): a square carousel of the product images
/// and, last, its video, with slide dots and a row of thumbnails below.
/// Tapping an image opens the full-screen preview; the video plays muted
/// while its slide is showing.
class ProductGallery extends ConsumerStatefulWidget {
  const ProductGallery({
    super.key,
    required this.images,
    required this.videoUrl,
  });

  final List<String> images;
  final String? videoUrl;

  @override
  ConsumerState<ProductGallery> createState() => _ProductGalleryState();
}

class _ProductGalleryState extends ConsumerState<ProductGallery> {
  final _controller = PageController();
  int _index = 0;

  bool get _hasVideo => (widget.videoUrl ?? '').isNotEmpty;
  int get _count => widget.images.length + (_hasVideo ? 1 : 0);
  bool _isVideo(int slide) => _hasVideo && slide == widget.images.length;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _go(int slide) {
    final reduce = MediaQuery.disableAnimationsOf(context);
    if (reduce) {
      _controller.jumpToPage(slide);
    } else {
      unawaited(
        _controller.animateToPage(
          slide,
          duration: const Duration(milliseconds: 350),
          curve: const Cubic(0.2, 0.8, 0.2, 1),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AspectRatio(
          aspectRatio: 1,
          child: Stack(
            fit: StackFit.expand,
            children: [
              if (_count == 0)
                ColoredBox(
                  color: AppColors.surface,
                  child: Center(
                    child: Text(
                      'No image available'.tr(),
                      style: TextStyle(
                        fontSize: 14.sp,
                        color: const Color(0xFF9CA3AF),
                      ),
                    ),
                  ),
                )
              else
                PageView.builder(
                  controller: _controller,
                  itemCount: _count,
                  onPageChanged: (page) => setState(() => _index = page),
                  itemBuilder: (context, slide) => _isVideo(slide)
                      ? ProductVideoSlide(
                          url: widget.videoUrl!,
                          active: _index == slide,
                        )
                      : _ImageSlide(
                          url: widget.images[slide],
                          index: slide,
                          onTap: () => unawaited(
                            showImagePreview(
                              context,
                              images: widget.images,
                              initialIndex: slide,
                            ),
                          ),
                        ),
                ),
              if (_count > 1)
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 14.w,
                  child: Center(
                    child: Container(
                      padding: EdgeInsets.symmetric(
                        horizontal: 8.w,
                        vertical: 5.w,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0x38000000),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Semantics(
                        label: '${_index + 1} / $_count',
                        child: AnimatedSmoothIndicator(
                          activeIndex: _index,
                          count: _count,
                          onDotClicked: _go,
                          effect: ExpandingDotsEffect(
                            dotWidth: 6.w,
                            dotHeight: 6,
                            spacing: 5.w,
                            expansionFactor: 3,
                            dotColor: const Color(0x8CFFFFFF),
                            activeDotColor: Colors.white,
                            radius: 3,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
        if (_count > 1)
          SizedBox(
            height: 52 + 12.w,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: EdgeInsetsDirectional.fromSTEB(16.w, 12.w, 16.w, 0),
              itemCount: _count,
              separatorBuilder: (context, _) => SizedBox(width: 10.w),
              itemBuilder: (context, slide) => _Thumb(
                url: _isVideo(slide) ? null : widget.images[slide],
                video: _isVideo(slide),
                selected: _index == slide,
                label: _isVideo(slide)
                    ? 'Video'.tr()
                    : 'Image {n}'.tr(namedArgs: {'n': '${slide + 1}'}),
                onTap: () => _go(slide),
              ),
            ),
          ),
      ],
    );
  }
}

class _ImageSlide extends StatelessWidget {
  const _ImageSlide({
    required this.url,
    required this.index,
    required this.onTap,
  });

  final String url;
  final int index;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'Preview'.tr(),
      excludeSemantics: true,
      child: GestureDetector(
        onTap: onTap,
        child: ColoredBox(
          color: AppColors.surface,
          child: Hero(
            tag: productImageHeroTag(index),
            child: AppNetworkImage(url: url, fit: BoxFit.contain),
          ),
        ),
      ),
    );
  }
}

class _Thumb extends StatelessWidget {
  const _Thumb({
    required this.url,
    required this.video,
    required this.selected,
    required this.label,
    required this.onTap,
  });

  final String? url;
  final bool video;
  final bool selected;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      excludeSemantics: true,
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          width: 52.w,
          height: 52,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: selected ? _orange : const Color(0xFFE5E7EB),
              width: 2,
            ),
            color: video ? const Color(0xFF2A2B31) : null,
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: video
                ? Center(
                    child: Container(
                      width: 22.w,
                      height: 22.w,
                      decoration: const BoxDecoration(
                        shape: BoxShape.circle,
                        color: Color(0x80000000),
                      ),
                      alignment: Alignment.center,
                      child: svgIcon(playSmallSvg, size: 11.w),
                    ),
                  )
                : AppNetworkImage(url: url),
          ),
        ),
      ),
    );
  }
}
