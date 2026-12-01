import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/scale.dart';

/// "Our Service": the website's six blocks (`src/assets/home/s1-s6.svg`).
/// Titles are the site's; the descriptions are the canvas wording.
class ServiceSection extends StatelessWidget {
  const ServiceSection({super.key});

  @override
  Widget build(BuildContext context) {
    final blocks = [
      (
        icon: 'assets/home/s1.svg',
        title: 'Professional Purchasing'.tr(),
        text: 'One-stop shopping on 1688, Taobao and Weidian; DIY orders supported'
            .tr(),
      ),
      (
        icon: 'assets/home/s2.svg',
        title: 'Forwarding Service'.tr(),
        text: 'Send items to our warehouse; combine them and ship safely'.tr(),
      ),
      (
        icon: 'assets/home/s3.svg',
        title: 'Full After-Sales'.tr(),
        text: 'Track storage, inspection and shipping progress in real time'
            .tr(),
      ),
      (
        icon: 'assets/home/s4.svg',
        title: 'Storage Service'.tr(),
        text: 'Up to 120 days storage, first 90 days free; ship orders together'
            .tr(),
      ),
      (
        icon: 'assets/home/s5.svg',
        title: 'Free QC & Inspection'.tr(),
        text: 'Quality check on arrival, with inspection photos'.tr(),
      ),
      (
        icon: 'assets/home/s6.svg',
        title: 'Packing & Reinforcement'.tr(),
        text: 'Cost-effective packing by item size; extra protection for fragile items'
            .tr(),
      ),
    ];
    return Material(
      color: AppColors.background,
      borderRadius: BorderRadius.circular(18),
      child: Padding(
        padding: EdgeInsets.fromLTRB(12.w, 16.w, 12.w, 12.w),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const _SectionTitle(),
            SizedBox(height: 12.w),
            for (var i = 0; i < blocks.length; i += 2) ...[
              if (i > 0) SizedBox(height: 8.w),
              IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(child: _ServiceBlock(blocks[i])),
                    SizedBox(width: 8.w),
                    Expanded(child: _ServiceBlock(blocks[i + 1])),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle();

  @override
  Widget build(BuildContext context) {
    Widget rule({required bool fadeOutward}) => Container(
      width: 18.w,
      height: 2,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(1),
        gradient: LinearGradient(
          colors: fadeOutward
              ? const [Colors.transparent, AppColors.primary]
              : const [AppColors.primary, Colors.transparent],
        ),
      ),
    );
    return Semantics(
      header: true,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          rule(fadeOutward: true),
          SizedBox(width: 10.w),
          Flexible(
            child: Text(
              'Our Service'.tr(),
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 16.sp,
                fontWeight: FontWeight.w700,
                color: AppColors.ink,
              ),
            ),
          ),
          SizedBox(width: 10.w),
          rule(fadeOutward: false),
        ],
      ),
    );
  }
}

class _ServiceBlock extends StatelessWidget {
  const _ServiceBlock(this.block);

  final ({String icon, String title, String text}) block;

  @override
  Widget build(BuildContext context) {
    final primary = Theme.of(context).colorScheme.primary;
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(14),
        gradient: const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFFFFF6F3), Color(0xFFFAFAFB)],
          stops: [0, 0.7],
        ),
      ),
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 14.w),
        child: Column(
          children: [
            Container(
              width: 40.w,
              height: 40.w,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: AppColors.background,
                borderRadius: BorderRadius.circular(12),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x14CF0C02),
                    blurRadius: 6,
                    offset: Offset(0, 2),
                  ),
                ],
              ),
              child: ExcludeSemantics(
                child: SvgPicture.asset(
                  block.icon,
                  width: 26.w,
                  height: 26.w,
                  theme: SvgTheme(currentColor: primary),
                ),
              ),
            ),
            SizedBox(height: 10.w),
            Text(
              block.title,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 12.5.sp,
                height: 1.3,
                fontWeight: FontWeight.w600,
                color: AppColors.ink,
              ),
            ),
            SizedBox(height: 6.w),
            Text(
              block.text,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 10.5.sp,
                height: 1.45,
                color: AppColors.subtle,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
