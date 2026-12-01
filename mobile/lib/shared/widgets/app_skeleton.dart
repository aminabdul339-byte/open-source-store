import 'package:flutter/material.dart';
import 'package:skeletonizer/skeletonizer.dart';

import '../../core/theme/app_colors.dart';

/// Skeletonizer configured with the canvas shimmer. The only place that sets
/// the effect, so screens using skeletons generated from real layouts match
/// the hand-built `SkeletonBox` ones.
class AppSkeleton extends StatelessWidget {
  const AppSkeleton({super.key, required this.enabled, required this.child});

  final bool enabled;
  final Widget child;

  static const _shimmer = ShimmerEffect(
    baseColor: AppColors.skeletonBase,
    highlightColor: AppColors.skeletonHighlight,
    duration: Duration(milliseconds: 1200),
  );

  static const _still = SolidColorEffect(color: AppColors.skeletonBase);

  @override
  Widget build(BuildContext context) {
    return Skeletonizer(
      enabled: enabled,
      effect: MediaQuery.disableAnimationsOf(context) ? _still : _shimmer,
      containersColor: AppColors.background,
      child: child,
    );
  }
}
