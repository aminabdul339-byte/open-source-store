import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/scale.dart';
import '../../../shared/widgets/skeleton_box.dart';
import 'search_icons.dart';

/// First-load skeleton: six cards in two columns (canvas `initial`).
class SearchGridSkeleton extends StatelessWidget {
  const SearchGridSkeleton({super.key});

  static const _secondLine = [0.62, 0.48, 0.70, 0.54, 0.66, 0.44];

  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      label: 'Loading more…'.tr(),
      child: Column(
        children: [
          for (var row = 0; row < 3; row++)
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
        AspectRatio(
          aspectRatio: 1,
          child: const SkeletonBox(height: double.infinity, radius: 14),
        ),
        SizedBox(height: 10.w),
        SizedBox(
          height: 17,
          child: Row(
            children: [
              const SkeletonBox(width: 15, height: 15, radius: 3),
              SizedBox(width: 4.w),
              const Expanded(child: SkeletonBox(height: 11, radius: 4)),
            ],
          ),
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

/// "No products found" with the neutral magnifier.
class SearchEmptyState extends StatelessWidget {
  const SearchEmptyState({super.key});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(top: 72.w),
      child: Column(
        children: [
          ExcludeSemantics(
            child: SvgPicture.string(
              searchEmptyIcon,
              width: 120.w,
              height: 120.w,
            ),
          ),
          SizedBox(height: 16.w),
          Text(
            'No products found'.tr(),
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 14.sp, color: AppColors.subtle),
          ),
        ],
      ),
    );
  }
}
