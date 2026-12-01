import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/scale.dart';
import '../../../shared/widgets/app_network_image.dart';
import '../../../shared/widgets/platform_logo.dart';
import '../../../shared/widgets/skeleton_box.dart';

const _trashSvg = '''
<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none"
  stroke="#9CA3AF" stroke-width="2" stroke-linecap="round" stroke-linejoin="round">
  <path d="M3 6h18"/><path d="M8 6V4h8v2"/><path d="M19 6l-1 14H6L5 6"/>
  <path d="M10 11v6M14 11v6"/>
</svg>
''';

const _chevronSvg = '''
<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none"
  stroke="#B0B5BD" stroke-width="2.2" stroke-linecap="round" stroke-linejoin="round">
  <path d="m9 6 6 6-6 6"/>
</svg>
''';

// A 181px card at design width has a 179px image inside its border.
const _productImageRatio = 179 / 170;

class FavoriteProductCard extends StatelessWidget {
  const FavoriteProductCard({
    super.key,
    required this.title,
    required this.platform,
    required this.image,
    required this.onOpen,
    required this.onDelete,
  });

  final String title;
  final String platform;
  final String? image;
  final VoidCallback? onOpen;
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) => _Card(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        InkWell(
          onTap: onOpen,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AspectRatio(
                aspectRatio: _productImageRatio,
                child: AppNetworkImage(url: image),
              ),
              Padding(
                padding: EdgeInsetsDirectional.fromSTEB(8.w, 8.w, 8.w, 0),
                child: Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: AppColors.ink,
                    fontSize: 12.sp,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
        ),
        Padding(
          padding: EdgeInsetsDirectional.fromSTEB(8.w, 4.w, 8.w, 8.w),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  platform,
                  style: TextStyle(color: AppColors.textMuted, fontSize: 12.sp),
                ),
              ),
              _DeleteButton(onTap: onDelete, size: 24.w),
            ],
          ),
        ),
      ],
    ),
  );
}

class FavoriteShopCard extends StatelessWidget {
  const FavoriteShopCard({
    super.key,
    required this.title,
    required this.platform,
    required this.onOpen,
    required this.onDelete,
  });

  final String title;
  final String platform;
  final VoidCallback? onOpen;
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) => _Card(
    child: Padding(
      padding: EdgeInsets.all(8.w),
      child: Row(
        children: [
          Expanded(
            child: InkWell(
              onTap: onOpen,
              child: Row(
                children: [
                  PlatformLogo(platform: platform, size: 48, radius: 8.w),
                  SizedBox(width: 12.w),
                  Expanded(
                    child: Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: AppColors.ink,
                        fontSize: 14.sp,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                  if (onOpen != null) ...[
                    SizedBox(width: 12.w),
                    SvgPicture.string(
                      _chevronSvg,
                      width: 16.w,
                      height: 16.w,
                      matchTextDirection: true,
                    ),
                  ],
                ],
              ),
            ),
          ),
          _DeleteButton(onTap: onDelete, size: 32.w),
        ],
      ),
    ),
  );
}

class _DeleteButton extends StatelessWidget {
  const _DeleteButton({required this.onTap, required this.size});

  final VoidCallback? onTap;
  final double size;

  @override
  Widget build(BuildContext context) => Tooltip(
    message: 'Delete'.tr(),
    child: InkResponse(
      onTap: onTap,
      radius: 20.w,
      child: SizedBox(
        width: size,
        height: size,
        child: Align(
          alignment: AlignmentDirectional.centerEnd,
          child: Padding(
            padding: EdgeInsetsDirectional.only(end: 4.w),
            child: SvgPicture.string(_trashSvg, width: 16.w, height: 16.w),
          ),
        ),
      ),
    ),
  );
}

class _Card extends StatelessWidget {
  const _Card({required this.child, this.shadow = true});

  final Widget child;
  final bool shadow;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(8.w);
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: radius,
        boxShadow: shadow
            ? const [
                BoxShadow(
                  color: Color(0x0D000000),
                  offset: Offset(0, 1),
                  blurRadius: 2,
                ),
              ]
            : null,
      ),
      child: Material(
        color: AppColors.background,
        shape: RoundedRectangleBorder(borderRadius: radius),
        clipBehavior: Clip.antiAlias,
        child: DecoratedBox(
          position: DecorationPosition.foreground,
          decoration: BoxDecoration(
            border: Border.all(color: AppColors.divider),
            borderRadius: radius,
          ),
          child: Padding(padding: const EdgeInsets.all(1), child: child),
        ),
      ),
    );
  }
}

class FavoriteProductsSkeleton extends StatelessWidget {
  const FavoriteProductsSkeleton({super.key});

  @override
  Widget build(BuildContext context) => Column(
    children: [
      for (var i = 0; i < 3; i++) ...[
        if (i > 0) SizedBox(height: 12.w),
        Row(
          children: [
            const Expanded(child: _ProductSkeleton()),
            SizedBox(width: 12.w),
            const Expanded(child: _ProductSkeleton()),
          ],
        ),
      ],
    ],
  );
}

class _ProductSkeleton extends StatelessWidget {
  const _ProductSkeleton();

  @override
  Widget build(BuildContext context) => _Card(
    shadow: false,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const AspectRatio(
          aspectRatio: _productImageRatio,
          child: SkeletonBox(height: double.infinity, radius: 0),
        ),
        Padding(
          padding: EdgeInsets.all(8.w),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const FractionallySizedBox(
                widthFactor: 0.8,
                child: SkeletonBox(height: 14),
              ),
              SizedBox(height: 8.w),
              const Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  SkeletonBox(width: 60, height: 12),
                  SkeletonBox(width: 16, height: 16, radius: 4),
                ],
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

class FavoriteShopsSkeleton extends StatelessWidget {
  const FavoriteShopsSkeleton({super.key});

  @override
  Widget build(BuildContext context) => Column(
    children: [
      for (var i = 0; i < 4; i++) ...[
        if (i > 0) SizedBox(height: 12.w),
        _Card(
          child: Padding(
            padding: EdgeInsets.all(8.w),
            child: Row(
              children: [
                SkeletonBox(width: 48, height: 48.w, radius: 8.w),
                SizedBox(width: 12.w),
                const Expanded(child: SkeletonBox(height: 14)),
                const Spacer(),
                Padding(
                  padding: EdgeInsetsDirectional.only(end: 4.w),
                  child: const SkeletonBox(width: 24, height: 14),
                ),
              ],
            ),
          ),
        ),
      ],
    ],
  );
}
