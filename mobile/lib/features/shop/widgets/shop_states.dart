import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../../core/theme/scale.dart';
import '../../../core/theme/app_colors.dart';
import '../../../shared/widgets/empty_state.dart';
import '../../../shared/widgets/skeleton_box.dart';

/// First-load skeleton: four cards in two columns (canvas `loading`).
class ShopGridSkeleton extends StatelessWidget {
  const ShopGridSkeleton({super.key});

  static const _secondLine = [0.62, 0.48, 0.70, 0.54];

  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      label: 'Loading more…'.tr(),
      child: Column(
        children: [
          for (var row = 0; row < 2; row++)
            Padding(
              padding: EdgeInsets.only(bottom: 16.w),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(child: _Card(secondLine: _secondLine[row * 2])),
                  SizedBox(width: 10.w),
                  Expanded(child: _Card(secondLine: _secondLine[row * 2 + 1])),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _Card extends StatelessWidget {
  const _Card({required this.secondLine});

  final double secondLine;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const AspectRatio(
          aspectRatio: 1,
          child: SkeletonBox(height: double.infinity, radius: 14),
        ),
        SizedBox(height: 10.w),
        const SizedBox(
          height: 17,
          child: Center(child: SkeletonBox(height: 11, radius: 4)),
        ),
        SizedBox(
          height: 17,
          child: Align(
            alignment: AlignmentDirectional.centerStart,
            child: FractionallySizedBox(
              widthFactor: secondLine,
              child: const SkeletonBox(height: 11, radius: 4),
            ),
          ),
        ),
        SizedBox(height: 6.w),
        const SkeletonBox(width: 56, height: 16, radius: 4),
      ],
    );
  }
}

/// "No products found" with the shops illustration (canvas `empty`).
class ShopEmptyState extends StatelessWidget {
  const ShopEmptyState({super.key});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(40.w, 54.w, 40.w, 0),
      child: Column(
        children: [
          ExcludeSemantics(
            child: SvgPicture.asset(
              EmptyIllustration.shops.assetPath,
              width: 176.w,
              theme: SvgTheme(
                currentColor: Theme.of(context).colorScheme.primary,
              ),
            ),
          ),
          SizedBox(height: 14.w),
          Text(
            'No products found'.tr(),
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 15.sp,
              fontWeight: FontWeight.w600,
              color: AppColors.inkSoft,
            ),
          ),
        ],
      ),
    );
  }
}
