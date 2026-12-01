import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/scale.dart';
import '../../../gen/addresses/models/address_response.dart';
import '../../../shared/widgets/skeleton_box.dart';
import '../data/address_display.dart';
import 'address_icons.dart';

class AddressCard extends StatelessWidget {
  const AddressCard({
    super.key,
    required this.address,
    required this.onEdit,
    required this.onDelete,
  });

  final Address$Response address;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) {
    final lines = formatAddressLines(address);
    final primary = Theme.of(context).colorScheme.primary;
    return _CardSurface(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 8.w,
            runSpacing: 4.w,
            children: [
              Text(
                address.name,
                style: TextStyle(
                  fontSize: 14.sp,
                  fontWeight: FontWeight.w700,
                  color: AppColors.inkSoft,
                ),
              ),
              Text(
                '${address.phoneCode} ${address.phone}'.trim(),
                textDirection: TextDirection.ltr,
                style: TextStyle(fontSize: 12.sp, color: AppColors.faint),
              ),
              if (address.isDefault)
                Container(
                  padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 2),
                  decoration: BoxDecoration(
                    color: primary.withValues(alpha: 0.10),
                    borderRadius: BorderRadius.circular(10.w),
                  ),
                  child: Text(
                    'Default'.tr(),
                    style: TextStyle(
                      fontSize: 10.sp,
                      fontWeight: FontWeight.w500,
                      color: primary,
                    ),
                  ),
                ),
            ],
          ),
          SizedBox(height: 8.w),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 2.w,
            children: [
              for (final line in lines)
                Text(
                  line,
                  style: TextStyle(
                    fontSize: 14.sp,
                    height: 20 / 14,
                    color: const Color(0xFF666666),
                  ),
                ),
            ],
          ),
          SizedBox(height: 12.w),
          _Actions(
            children: [
              _CardAction(
                label: 'Edit'.tr(),
                icon: addressEditIcon,
                background: const Color(0xFFF1F5F9),
                foreground: const Color(0xFF334155),
                onPressed: onEdit,
              ),
              _CardAction(
                label: 'Delete'.tr(),
                icon: addressDeleteIcon,
                background: const Color(0xFFFFF1F0),
                foreground: const Color(0xFFCF1322),
                onPressed: onDelete,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _CardAction extends StatelessWidget {
  const _CardAction({
    required this.label,
    required this.icon,
    required this.background,
    required this.foreground,
    required this.onPressed,
  });

  final String label;
  final String icon;
  final Color background;
  final Color foreground;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => TextButton(
    onPressed: onPressed,
    style: TextButton.styleFrom(
      backgroundColor: background,
      foregroundColor: foreground,
      disabledBackgroundColor: background.withValues(alpha: 0.5),
      disabledForegroundColor: foreground.withValues(alpha: 0.5),
      minimumSize: const Size(0, 32),
      padding: EdgeInsets.symmetric(horizontal: 12.w),
      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6.w)),
      textStyle: TextStyle(fontSize: 12.sp, fontWeight: FontWeight.w500),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      spacing: 6.w,
      children: [
        Opacity(
          opacity: onPressed == null ? 0.5 : 1,
          child: SvgPicture.string(icon, width: 14.w, height: 14.w),
        ),
        Flexible(child: Text(label)),
      ],
    ),
  );
}

class AddressCardsSkeleton extends StatelessWidget {
  const AddressCardsSkeleton({super.key});

  @override
  Widget build(BuildContext context) => Column(
    spacing: 12.w,
    children: List.generate(4, (_) => const _AddressCardSkeleton()),
  );
}

class _AddressCardSkeleton extends StatelessWidget {
  const _AddressCardSkeleton();

  @override
  Widget build(BuildContext context) => _CardSurface(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          spacing: 8.w,
          children: const [
            SkeletonBox(width: 112, height: 16),
            SkeletonBox(width: 96, height: 12),
            SkeletonBox(width: 48, height: 16, radius: 8),
          ],
        ),
        SizedBox(height: 12.w),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 8.w,
          children: const [
            SkeletonBox(height: 12),
            FractionallySizedBox(
              widthFactor: 0.8,
              child: SkeletonBox(height: 12),
            ),
            FractionallySizedBox(
              widthFactor: 0.66,
              child: SkeletonBox(height: 12),
            ),
          ],
        ),
        SizedBox(height: 16.w),
        const _Actions(
          children: [
            SkeletonBox(width: 64, height: 32),
            SkeletonBox(width: 64, height: 32),
          ],
        ),
      ],
    ),
  );
}

class _CardSurface extends StatelessWidget {
  const _CardSurface({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => Container(
    padding: EdgeInsets.all(16.w),
    decoration: BoxDecoration(
      color: AppColors.background,
      borderRadius: BorderRadius.circular(10.w),
    ),
    child: child,
  );
}

class _Actions extends StatelessWidget {
  const _Actions({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: EdgeInsets.only(top: 12.w),
    decoration: const BoxDecoration(
      border: Border(top: BorderSide(color: AppColors.border)),
    ),
    child: Wrap(
      alignment: WrapAlignment.end,
      spacing: 8.w,
      runSpacing: 8.w,
      children: children,
    ),
  );
}
