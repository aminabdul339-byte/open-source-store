import 'dart:async';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:smooth_page_indicator/smooth_page_indicator.dart';

import '../../../app/router.dart';
import '../../../core/theme/scale.dart';
import '../../../shared/widgets/auto_play_pager.dart';

/// Help article of the "New user guide" promotion (`promotions[0].link` in
/// `src/app/(site)/(storefront)/page.tsx`).
const newUserGuideSlug =
    'beginners-guide-how-to-buy-products-from-china-with-our-website';

/// Home promotion banners (canvas: 358 x 160, radius 18). The website serves
/// its promotions as uploaded images; these are the two canvas banners built
/// as native widgets. The guide opens its bundled help article; the freight
/// estimator opens the Shipping Estimation screen.
class PromoBanners extends StatelessWidget {
  const PromoBanners({super.key});

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(18),
      child: AspectRatio(
        aspectRatio: 358 / 160,
        child: AutoPlayPager(
          itemCount: 2,
          indicatorEffect: const ExpandingDotsEffect(
            dotWidth: 5,
            dotHeight: 5,
            spacing: 4,
            expansionFactor: 16 / 5,
            dotColor: Color(0x80FFFFFF),
            activeDotColor: Colors.white,
          ),
          itemBuilder: (context, index) => index == 0
              ? _Slide(
                  label: 'New user guide'.tr(),
                  tag: 'New user guide'.tr().toUpperCase(),
                  title: 'How to buy from China'.tr(),
                  subtitle: 'Step by step, from link to doorstep'.tr(),
                  art: 'assets/home/banner_guide.svg',
                  gradient: const LinearGradient(
                    begin: Alignment(-0.88, -1.38),
                    end: Alignment(0.88, 1.38),
                    colors: [
                      Color(0xFFFF8A1F),
                      Color(0xFFF24B12),
                      Color(0xFFCF0C02),
                    ],
                    stops: [0, 0.48, 1],
                  ),
                  tagColor: Colors.white,
                  tagBackground: const Color(0x38FFFFFF),
                  subtitleOpacity: 0.88,
                  textWidth: 150,
                  circle: const _Circle(
                    size: 140,
                    start: -30,
                    bottom: -60,
                    color: Color(0x14FFFFFF),
                  ),
                  onTap: () => unawaited(
                    const HelpArticleRoute(slug: newUserGuideSlug)
                        .push<void>(context),
                  ),
                )
              : _Slide(
                  label: 'Freight Estimator'.tr(),
                  tag: 'Freight Estimator'.tr().toUpperCase(),
                  title: 'Know your shipping cost'.tr(),
                  subtitle: 'Estimate it before you buy'.tr(),
                  art: 'assets/home/banner_freight.svg',
                  gradient: const LinearGradient(
                    begin: Alignment(-0.88, -1.38),
                    end: Alignment(0.88, 1.38),
                    colors: [
                      Color(0xFF0B2E52),
                      Color(0xFF134A80),
                      Color(0xFF1C6AA8),
                    ],
                    stops: [0, 0.55, 1],
                  ),
                  tagColor: const Color(0xFFFFB27A),
                  tagBackground: const Color(0x2EFF8A3D),
                  subtitleOpacity: 0.85,
                  textWidth: 168,
                  circle: const _Circle(
                    size: 120,
                    end: 120,
                    top: -50,
                    color: Color(0x0DFFFFFF),
                  ),
                  onTap: () => unawaited(
                    const FreightEstimatorRoute().push<void>(context),
                  ),
                ),
        ),
      ),
    );
  }
}

class _Circle {
  const _Circle({
    required this.size,
    required this.color,
    this.start,
    this.end,
    this.top,
    this.bottom,
  });

  final double size;
  final Color color;
  final double? start;
  final double? end;
  final double? top;
  final double? bottom;
}

class _Slide extends StatelessWidget {
  const _Slide({
    required this.label,
    required this.tag,
    required this.title,
    required this.subtitle,
    required this.art,
    required this.gradient,
    required this.tagColor,
    required this.tagBackground,
    required this.subtitleOpacity,
    required this.textWidth,
    required this.circle,
    required this.onTap,
  });

  final String label;
  final String tag;
  final String title;
  final String subtitle;
  final String art;
  final Gradient gradient;
  final Color tagColor;
  final Color tagBackground;
  final double subtitleOpacity;
  final double textWidth;
  final _Circle circle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: label,
      excludeSemantics: true,
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: LayoutBuilder(
          builder: (context, constraints) {
            // The art is drawn for the 358 x 160 canvas banner.
            final k = constraints.maxWidth / 358;
            return DecoratedBox(
              decoration: BoxDecoration(gradient: gradient),
              child: Stack(
                clipBehavior: Clip.hardEdge,
                children: [
                  PositionedDirectional(
                    start: circle.start?.w,
                    end: circle.end?.w,
                    top: circle.top?.w,
                    bottom: circle.bottom?.w,
                    width: circle.size.w,
                    height: circle.size.w,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: circle.color,
                        shape: BoxShape.circle,
                      ),
                    ),
                  ),
                  PositionedDirectional(
                    end: -4 * k,
                    bottom: 0,
                    width: 176 * k,
                    height: 160 * k,
                    child: ExcludeSemantics(
                      child: SvgPicture.asset(art, fit: BoxFit.contain),
                    ),
                  ),
                  PositionedDirectional(
                    start: 18.w,
                    top: 0,
                    bottom: 0,
                    end: 0,
                    // Shrinks the copy (never the banner) when a long
                    // translation or a large text size would not fit.
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: AlignmentDirectional.centerStart,
                      child: SizedBox(
                        width: textWidth.w,
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            DecoratedBox(
                              decoration: BoxDecoration(
                                color: tagBackground,
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Padding(
                                padding: EdgeInsets.symmetric(
                                  horizontal: 8.w,
                                  vertical: 3.w,
                                ),
                                child: Text(
                                  tag,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 9.5.sp,
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: 9.5 * 0.08,
                                    color: tagColor,
                                  ),
                                ),
                              ),
                            ),
                            SizedBox(height: 6.w),
                            Text(
                              title,
                              style: TextStyle(
                                fontSize: 20.sp,
                                height: 1.15,
                                fontWeight: FontWeight.w800,
                                letterSpacing: -0.2,
                                color: Colors.white,
                              ),
                            ),
                            SizedBox(height: 6.w),
                            Text(
                              subtitle,
                              style: TextStyle(
                                fontSize: 11.sp,
                                color: Colors.white.withValues(
                                  alpha: subtitleOpacity,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}
