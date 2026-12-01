import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/scale.dart';
import '../../../shared/widgets/app_network_image.dart';
import '../../../shared/widgets/skeleton_box.dart';
import '../data/purchase_order_models.dart';
import '../data/purchase_order_status.dart';
import 'order_actions.dart';
import 'purchase_order_icons.dart';

/// One order of the list (purchase-order-card.tsx, mobile layout): number and
/// time, the items, the status text and the expandable Order Total with
/// Pay now and Order details.
class PurchaseOrderCard extends ConsumerStatefulWidget {
  const PurchaseOrderCard({
    super.key,
    required this.order,
    required this.onDetails,
    required this.onPay,
  });

  final PurchaseOrder order;
  final VoidCallback onDetails;
  final VoidCallback onPay;

  @override
  ConsumerState<PurchaseOrderCard> createState() => _PurchaseOrderCardState();
}

class _PurchaseOrderCardState extends ConsumerState<PurchaseOrderCard> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final order = widget.order;
    final bill = order.bill;
    return Material(
      color: AppColors.background,
      borderRadius: BorderRadius.circular(12),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: widget.onDetails,
        child: Padding(
          padding: EdgeInsets.all(12.w),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 14.w,
            children: [
              _Heading(order: order),
              for (final item in order.items)
                _OrderLine(order: order, item: item),
              Align(
                alignment: AlignmentDirectional.centerEnd,
                child: Text(
                  listStatusText(order),
                  style: TextStyle(
                    fontSize: 14.sp,
                    fontWeight: FontWeight.w500,
                    color: AppColors.primary,
                  ),
                ),
              ),
              DecoratedBox(
                decoration: const BoxDecoration(
                  border: Border(top: BorderSide(color: Color(0xFFF3F4F6))),
                ),
                child: Padding(
                  padding: EdgeInsets.only(top: 12.w),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _TotalRow(
                        total: bill == null
                            ? '—'
                            : formatOrderAmount(bill.totalCents, bill.currency),
                        expanded: _expanded,
                        onTap: () => setState(() => _expanded = !_expanded),
                      ),
                      // The breakdown opens under its total, above the buttons.
                      if (bill != null && _expanded)
                        Padding(
                          padding: EdgeInsets.only(top: 10.w),
                          child: Column(
                            spacing: 8.w,
                            children: [
                              _AmountLine(
                                'Total price'.tr(),
                                formatOrderAmount(
                                  bill.goodsCents,
                                  bill.currency,
                                ),
                              ),
                              _AmountLine(
                                'Freight (Warehouse)'.tr(),
                                formatOrderAmount(
                                  bill.shippingCents,
                                  bill.currency,
                                ),
                              ),
                              _AmountLine(
                                'Value-added Fees'.tr(),
                                formatOrderAmount(
                                  bill.serviceCents,
                                  bill.currency,
                                ),
                              ),
                            ],
                          ),
                        ),
                      SizedBox(height: (bill != null && _expanded ? 12 : 8).w),
                      Align(
                        alignment: AlignmentDirectional.centerEnd,
                        child: Wrap(
                          spacing: 8.w,
                          runSpacing: 8.w,
                          children: [
                            if (order.payable)
                              _PillButton(
                                label: 'Pay now'.tr(),
                                onTap: widget.onPay,
                              ),
                            _PillButton(
                              label: 'Order details'.tr(),
                              onTap: widget.onDetails,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Heading extends ConsumerWidget {
  const _Heading({required this.order});

  final PurchaseOrder order;

  @override
  Widget build(BuildContext context, WidgetRef ref) => Row(
    children: [
      Expanded(
        child: Row(
          spacing: 8.w,
          children: [
            Flexible(
              child: Text(
                order.number,
                style: TextStyle(
                  fontSize: 13.sp,
                  fontWeight: FontWeight.w500,
                  color: AppColors.inkSoft,
                ),
                textDirection: TextDirection.ltr,
              ),
            ),
            Semantics(
              button: true,
              label: 'Copy order number'.tr(),
              excludeSemantics: true,
              child: InkResponse(
                onTap: () => copyOrderText(ref, order.number),
                radius: 18,
                child: SizedBox.square(
                  dimension: 20.w,
                  child: Center(
                    child: SvgPicture.string(
                      orderCopySvg('#9CA3AF'),
                      width: 16.w,
                      height: 16.w,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
      SizedBox(width: 8.w),
      Text(
        formatOrderTime(order.createdAt),
        style: TextStyle(fontSize: 11.sp, color: AppColors.faint),
        textDirection: TextDirection.ltr,
      ),
    ],
  );
}

class _OrderLine extends ConsumerWidget {
  const _OrderLine({required this.order, required this.item});

  final PurchaseOrder order;
  final OrderItem item;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final variant = item.variantLabel;
    return InkWell(
      onTap: () => openOrderItem(
        context,
        ref,
        platform: order.platform,
        item: item,
        useProductId: true,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 12.w,
        children: [
          DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(6),
              border: Border.all(color: AppColors.divider),
            ),
            child: AppNetworkImage(
              url: item.imageUrl,
              width: 80.w,
              height: 80.w,
              radius: 5,
            ),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.name,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 14.sp,
                    height: 1.35,
                    color: AppColors.inkSoft,
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.only(top: 2),
                  child: Text(
                    variant == null || variant.isEmpty ? item.sku : variant,
                    style: TextStyle(fontSize: 12.sp, color: AppColors.faint),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Align(
                    alignment: AlignmentDirectional.centerEnd,
                    child: Text(
                      'x${item.quantity}',
                      style: TextStyle(
                        fontSize: 12.sp,
                        color: AppColors.textSecondary,
                      ),
                      textDirection: TextDirection.ltr,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _TotalRow extends StatelessWidget {
  const _TotalRow({
    required this.total,
    required this.expanded,
    required this.onTap,
  });

  final String total;
  final bool expanded;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    expanded: expanded,
    child: InkWell(
      onTap: onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 32),
        child: Row(
          children: [
            Expanded(
              child: Text(
                'Order Total:'.tr(),
                style: TextStyle(
                  fontSize: 14.sp,
                  color: AppColors.textSecondary,
                ),
              ),
            ),
            Text(
              total,
              style: TextStyle(
                fontSize: 14.sp,
                fontWeight: FontWeight.w700,
                color: AppColors.primary,
              ),
              textDirection: TextDirection.ltr,
            ),
            SizedBox(width: 4.w),
            AnimatedRotation(
              turns: expanded ? 0.5 : 0,
              duration: MediaQuery.disableAnimationsOf(context)
                  ? Duration.zero
                  : const Duration(milliseconds: 200),
              child: SvgPicture.string(
                orderChevronDownSvg,
                width: 16.w,
                height: 16.w,
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

class _AmountLine extends StatelessWidget {
  const _AmountLine(this.label, this.value);

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(
        child: Text(
          label,
          style: TextStyle(fontSize: 12.sp, color: AppColors.faint),
        ),
      ),
      SizedBox(width: 8.w),
      Text(
        value,
        style: TextStyle(
          fontSize: 12.sp,
          fontWeight: FontWeight.w700,
          color: AppColors.inkSoft,
        ),
        textDirection: TextDirection.ltr,
      ),
    ],
  );
}

class _PillButton extends StatelessWidget {
  const _PillButton({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
    color: AppColors.primary,
    borderRadius: BorderRadius.circular(16),
    clipBehavior: Clip.antiAlias,
    child: InkWell(
      onTap: onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 32),
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: 16.w),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                label,
                style: TextStyle(
                  fontSize: 12.sp,
                  fontWeight: FontWeight.w500,
                  color: AppColors.onPrimary,
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

/// Three card-shaped placeholders (the canvas first-load state).
class PurchaseOrdersSkeleton extends StatelessWidget {
  const PurchaseOrdersSkeleton({super.key});

  @override
  Widget build(BuildContext context) => Semantics(
    container: true,
    label: 'Loading more…'.tr(),
    child: Column(
      spacing: 12.w,
      children: [
        for (var i = 0; i < 3; i++)
          DecoratedBox(
            decoration: BoxDecoration(
              color: AppColors.background,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Padding(
              padding: EdgeInsets.all(12.w),
              child: Column(
                spacing: 14.w,
                children: [
                  Row(
                    spacing: 12.w,
                    children: const [
                      SkeletonBox(width: 128, height: 16, radius: 4),
                      SkeletonBox(width: 112, height: 12, radius: 4),
                    ],
                  ),
                  Row(
                    spacing: 12.w,
                    children: [
                      SkeletonBox(width: 64, height: 64.w, radius: 8),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          spacing: 8.w,
                          children: [
                            FractionallySizedBox(
                              widthFactor: 0.75,
                              child: const SkeletonBox(height: 16, radius: 4),
                            ),
                            FractionallySizedBox(
                              widthFactor: 0.33,
                              child: const SkeletonBox(height: 12, radius: 4),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
      ],
    ),
  );
}
