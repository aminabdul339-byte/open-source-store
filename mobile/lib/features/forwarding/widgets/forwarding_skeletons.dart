import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/scale.dart';
import '../../../shared/widgets/skeleton_box.dart';

Widget _card({required double gap, required List<Widget> children}) =>
    DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Padding(
        padding: EdgeInsets.all(16.w),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: gap.w,
          children: children,
        ),
      ),
    );

/// The Warehouse tab while its first page loads (three parcel cards).
class WarehouseSkeleton extends StatelessWidget {
  const WarehouseSkeleton({super.key});

  @override
  Widget build(BuildContext context) => Semantics(
    container: true,
    label: 'Loading more…'.tr(),
    child: Column(
      spacing: 10.w,
      children: [
        for (var i = 0; i < 3; i++)
          _card(
            gap: 14,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: const [
                  SkeletonBox(width: 160, height: 14, radius: 7),
                  SkeletonBox(width: 90, height: 12, radius: 6),
                ],
              ),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 10.w,
                children: [
                  const SkeletonBox(width: 64, height: 64, radius: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      spacing: 8.w,
                      children: [
                        const SkeletonBox(height: 14, radius: 7),
                        FractionallySizedBox(
                          widthFactor: 0.6,
                          child: const SkeletonBox(height: 12, radius: 6),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
      ],
    ),
  );
}

/// A Parcel tab while its first page loads (two shipment cards).
class ShipmentsSkeleton extends StatelessWidget {
  const ShipmentsSkeleton({super.key});

  @override
  Widget build(BuildContext context) => Semantics(
    container: true,
    label: 'Loading more…'.tr(),
    child: Column(
      spacing: 14.w,
      children: [
        for (var i = 0; i < 2; i++)
          _card(
            gap: 12,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: const [
                  SkeletonBox(width: 150, height: 14, radius: 7),
                  SkeletonBox(width: 64, height: 20, radius: 5),
                ],
              ),
              const Align(
                alignment: AlignmentDirectional.centerStart,
                child: SkeletonBox(width: 190, height: 11, radius: 6),
              ),
              const Align(
                alignment: AlignmentDirectional.centerStart,
                child: SkeletonBox(width: 130, height: 11, radius: 6),
              ),
              const Align(
                alignment: AlignmentDirectional.centerStart,
                child: SkeletonBox(width: 160, height: 11, radius: 6),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 8.w,
                children: [
                  const SkeletonBox(width: 96, height: 11, radius: 6),
                  Row(
                    spacing: 4.w,
                    children: const [
                      SkeletonBox(width: 48, height: 48, radius: 5),
                      SkeletonBox(width: 48, height: 48, radius: 5),
                    ],
                  ),
                ],
              ),
              Container(
                padding: EdgeInsets.only(top: 10.w),
                decoration: const BoxDecoration(
                  border: Border(top: BorderSide(color: Color(0xFFF3F3F5))),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  spacing: 10.w,
                  children: const [
                    SkeletonBox(width: 80, height: 14, radius: 7),
                    SkeletonBox(width: 76, height: 32, radius: 8),
                  ],
                ),
              ),
            ],
          ),
      ],
    ),
  );
}
