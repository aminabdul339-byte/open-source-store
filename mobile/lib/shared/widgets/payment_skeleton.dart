import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/scale.dart';
import 'skeleton_box.dart';

/// Loading canvas shared by the three payment pages (purchase order cashier,
/// shipment checkout, wallet top-up method): a heading and one payment-method
/// card (icon and two lines, no selection mark). [header] goes above them,
/// e.g. the shipment checkout's amount card placeholder.
class PaymentSkeleton extends StatelessWidget {
  const PaymentSkeleton({super.key, this.header});

  final Widget? header;

  @override
  Widget build(BuildContext context) => Semantics(
    label: 'Loading payment'.tr(),
    liveRegion: true,
    child: ListView(
      physics: const NeverScrollableScrollPhysics(),
      padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 18.w),
      children: [
        if (header case final header?) ...[header, SizedBox(height: 22.w)],
        const Align(
          alignment: AlignmentDirectional.centerStart,
          child: SkeletonBox(width: 130, height: 16, radius: 4),
        ),
        SizedBox(height: 12.w),
        Container(
          constraints: const BoxConstraints(minHeight: 74),
          padding: EdgeInsets.all(12.w),
          decoration: BoxDecoration(
            color: AppColors.background,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Row(
            spacing: 12.w,
            children: [
              SkeletonBox(width: 44, height: 44.w, radius: 10),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 8,
                  children: [
                    SkeletonBox(width: 96, height: 14, radius: 4),
                    SkeletonBox(width: 160, height: 10, radius: 4),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}
