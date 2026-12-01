import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/scale.dart';
import '../../../shared/widgets/skeleton_box.dart';
import 'cart_icons.dart';
import 'cart_shop_card.dart';

/// Bar above the tab bar: All and either the subtotal with Checkout or
/// "Delete selected" in edit mode.
class CartFooter extends StatelessWidget {
  const CartFooter({
    super.key,
    required this.allSelected,
    required this.onToggleAll,
    required this.subtotal,
    required this.editMode,
    required this.selectedQuantity,
    required this.selectedCount,
    required this.busy,
    this.previewing = false,
    required this.onCheckout,
    required this.onDelete,
  });

  final bool allSelected;
  final VoidCallback onToggleAll;

  /// Formatted total of the selected lines ("—" when a price is unknown).
  final String subtotal;
  final bool editMode;

  /// Units selected (the canvas's "Checkout (n)").
  final int selectedQuantity;

  /// Lines selected (the website's "Delete selected(n)").
  final int selectedCount;
  final bool busy;
  final bool previewing;
  final VoidCallback onCheckout;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final allCheckbox = Semantics(
      button: true,
      checked: allSelected,
      label: 'All'.tr(),
      excludeSemantics: true,
      onTap: onToggleAll,
      child: GestureDetector(
        onTap: onToggleAll,
        behavior: HitTestBehavior.opaque,
        child: SizedBox(
          height: 44,
          child: Row(
            children: [
              CartCheck(
                checked: allSelected,
                onChanged: onToggleAll,
                label: 'All'.tr(),
                width: 26.w,
              ),
              Text(
                'All'.tr(),
                style: TextStyle(fontSize: 13.sp, color: AppColors.inkSoft),
              ),
            ],
          ),
        ),
      ),
    );

    return Container(
      padding: EdgeInsets.fromLTRB(16.w, 10, 16.w, 12),
      decoration: const BoxDecoration(
        color: AppColors.background,
        border: Border(top: BorderSide(color: AppColors.borderHairline)),
      ),
      // Keep the normal row's height in edit mode, even if its subtotal wraps.
      child: IndexedStack(
        index: editMode ? 1 : 0,
        alignment: Alignment.center,
        clipBehavior: Clip.none,
        children: [
          Row(
            children: [
              allCheckbox,
              SizedBox(width: 10.w),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'Subtotal'.tr(),
                      style: TextStyle(fontSize: 12.sp, color: AppColors.muted),
                    ),
                    Text(
                      subtotal,
                      textDirection: TextDirection.ltr,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 18.sp,
                        fontWeight: FontWeight.w700,
                        color: AppColors.primary,
                      ),
                    ),
                  ],
                ),
              ),
              SizedBox(width: 10.w),
              TickerMode(
                enabled: !editMode,
                child: _ActionPill(
                  label: '${'Checkout'.tr()} ($selectedQuantity)',
                  loading: previewing,
                  onTap: busy || selectedCount == 0 ? null : onCheckout,
                ),
              ),
            ],
          ),
          if (editMode)
            Row(
              children: [
                allCheckbox,
                const Spacer(),
                _ActionPill(
                  label: '${'Delete selected'.tr()}($selectedCount)',
                  icon: SvgPicture.string(cartTrashSvg, width: 16, height: 16),
                  onTap: busy || selectedCount == 0 ? null : onDelete,
                ),
              ],
            ),
        ],
      ),
    );
  }
}

class _ActionPill extends StatelessWidget {
  const _ActionPill({
    required this.label,
    required this.onTap,
    this.icon,
    this.loading = false,
  });

  final String label;
  final VoidCallback? onTap;
  final Widget? icon;
  final bool loading;

  @override
  Widget build(BuildContext context) {
    final callback = loading ? null : onTap;
    return ConstrainedBox(
      // Keep long translated labels within the action area.
      constraints: BoxConstraints(maxWidth: 220.w),
      child: Semantics(
        button: true,
        enabled: callback != null,
        label: label,
        excludeSemantics: true,
        onTap: callback,
        child: Material(
          color: callback == null
              ? AppColors.primaryDisabled
              : AppColors.primary,
          borderRadius: BorderRadius.circular(23),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: callback,
            child: Container(
              height: 46,
              padding: EdgeInsets.symmetric(horizontal: 18.w),
              alignment: Alignment.center,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: loading
                    ? const SizedBox.square(
                        dimension: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: AppColors.onPrimary,
                        ),
                      )
                    : Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (icon != null) ...[icon!, SizedBox(width: 6.w)],
                          Text(
                            label,
                            maxLines: 1,
                            style: TextStyle(
                              fontSize: 14.sp,
                              fontWeight: FontWeight.w600,
                              color: AppColors.onPrimary,
                            ),
                          ),
                        ],
                      ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// First-load placeholder of the shop cards (canvas view=loading).
class CartListSkeleton extends StatelessWidget {
  const CartListSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        for (var shop = 0; shop < 2; shop++) ...[
          if (shop > 0) SizedBox(height: 12.w),
          Container(
            padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 12.w),
            decoration: BoxDecoration(
              color: AppColors.background,
              borderRadius: BorderRadius.circular(18),
            ),
            child: Column(
              children: [
                Row(
                  children: [
                    SizedBox(width: 6.w),
                    SkeletonBox(width: 20, height: 20.w, radius: 10),
                    SizedBox(width: 14.w),
                    SkeletonBox(width: 18, height: 18.w, radius: 5),
                    SizedBox(width: 8.w),
                    SkeletonBox(width: 140, height: 12, radius: 4),
                  ],
                ),
                for (var item = 0; item < 2; item++) ...[
                  SizedBox(height: 12.w),
                  Row(
                    children: [
                      SizedBox(width: 6.w),
                      SkeletonBox(width: 20, height: 20.w, radius: 10),
                      SizedBox(width: 16.w),
                      SkeletonBox(width: 84, height: 84.w, radius: 12),
                      SizedBox(width: 10.w),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const SkeletonBox(height: 12, radius: 4),
                            const SizedBox(height: 8),
                            SkeletonBox(width: 90, height: 12, radius: 4),
                            const SizedBox(height: 14),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                SkeletonBox(width: 56, height: 16, radius: 4),
                                SkeletonBox(width: 96, height: 30, radius: 15),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ],
      ],
    );
  }
}
