import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/scale.dart';
import '../../../shared/widgets/skeleton_box.dart';
import 'product_icons.dart';
import 'product_round_button.dart';

class ProductSkeleton extends StatelessWidget {
  const ProductSkeleton({super.key, required this.onBack});

  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: AppColors.background,
      child: SafeArea(
        top: false,
        left: false,
        right: false,
        child: Stack(
          fit: StackFit.expand,
          children: [
            SingleChildScrollView(
              physics: const NeverScrollableScrollPhysics(),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const AspectRatio(
                    aspectRatio: 1,
                    child: SkeletonBox(height: double.infinity, radius: 0),
                  ),
                  Padding(
                    padding: EdgeInsetsDirectional.fromSTEB(
                      16.w,
                      12.w,
                      16.w,
                      0,
                    ),
                    child: Row(
                      children: [
                        for (var i = 0; i < 3; i++) ...[
                          if (i > 0) SizedBox(width: 10.w),
                          const SkeletonBox(width: 52, height: 52, radius: 10),
                        ],
                      ],
                    ),
                  ),
                  const _InfoSkeleton(),
                  Padding(
                    padding: EdgeInsetsDirectional.fromSTEB(
                      16.w,
                      12.w,
                      16.w,
                      0,
                    ),
                    child: const Column(
                      children: [
                        _DescriptionHeader(width: 101),
                        _DescriptionHeader(width: 137),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                ],
              ),
            ),
            PositionedDirectional(
              top: MediaQuery.paddingOf(context).top + 3.w,
              start: 12.w,
              child: ProductRoundButton(
                label: 'Back'.tr(),
                icon: backChevronSvg,
                onTap: onBack,
                matchTextDirection: true,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _InfoSkeleton extends StatelessWidget {
  const _InfoSkeleton();

  @override
  Widget build(BuildContext context) {
    final titleLineHeight = 15.sp * 1.4;
    return Padding(
      padding: EdgeInsetsDirectional.fromSTEB(16.w, 16.w, 16.w, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            height: titleLineHeight,
            child: const Center(
              child: SkeletonBox(width: double.infinity, height: 13, radius: 4),
            ),
          ),
          SizedBox(
            height: titleLineHeight,
            child: const Align(
              alignment: AlignmentDirectional.centerStart,
              child: FractionallySizedBox(
                widthFactor: 0.58,
                child: SkeletonBox(height: 13, radius: 4),
              ),
            ),
          ),
          SizedBox(height: 10.w),
          SizedBox(
            height: 24.sp * 1.2,
            child: const Align(
              alignment: AlignmentDirectional.centerStart,
              child: SkeletonBox(width: 140, height: 21, radius: 6),
            ),
          ),
          SizedBox(height: 10.w),
          Container(
            padding: EdgeInsets.all(12.w),
            decoration: BoxDecoration(
              color: AppColors.refreshHeader,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Column(
              children: [
                const _ShippingRow(shortLine: 175),
                SizedBox(height: 12.w),
                const Divider(
                  height: 1,
                  thickness: 1,
                  color: Color(0xFFEFEFF1),
                ),
                SizedBox(height: 12.w),
                const _ShippingRow(shortLine: 81),
                SizedBox(height: 14 + 8.w),
                const _ShippingRow(shortLine: 142),
              ],
            ),
          ),
          SizedBox(height: 10.w),
          Container(
            height: 44,
            padding: EdgeInsets.symmetric(horizontal: 10.w),
            decoration: BoxDecoration(
              color: AppColors.refreshHeader,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Row(
              children: [
                SkeletonBox(width: 24, height: 24.w, radius: 4),
                SizedBox(width: 8.w),
                const Expanded(
                  child: Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: SkeletonBox(width: 160, height: 12, radius: 4),
                  ),
                ),
                SkeletonBox(width: 16, height: 16.w, radius: 4),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ShippingRow extends StatelessWidget {
  const _ShippingRow({required this.shortLine});

  final double shortLine;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      SkeletonBox(width: 34, height: 34.w, radius: 11),
      SizedBox(width: 10.w),
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SkeletonBox(width: double.infinity, height: 10, radius: 4),
            SizedBox(height: 5.w),
            SkeletonBox(width: shortLine, height: 10, radius: 4),
          ],
        ),
      ),
    ],
  );
}

class _DescriptionHeader extends StatelessWidget {
  const _DescriptionHeader({required this.width});

  final double width;

  @override
  Widget build(BuildContext context) => Container(
    height: 48,
    decoration: const BoxDecoration(
      border: Border(bottom: BorderSide(color: Color(0xFFE5E7EB))),
    ),
    child: Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        SkeletonBox(width: width, height: 12, radius: 4),
        SkeletonBox(width: 16, height: 16.w, radius: 4),
      ],
    ),
  );
}
