import 'dart:async';

import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';

import '../../app/router.dart';
import '../../core/session/session_provider.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/scale.dart';
import '../../shared/widgets/app_bottom_sheet.dart';
import '../../shared/widgets/app_button_size.dart';
import '../../shared/widgets/app_header.dart';
import '../../shared/widgets/app_network_image.dart';
import '../../shared/widgets/secondary_button.dart';
import '../../shared/widgets/skeleton_box.dart';
import 'data/purchase_order_models.dart';
import 'data/purchase_order_status.dart';
import 'data/purchase_orders.dart';
import 'widgets/order_actions.dart';
import 'widgets/order_progress_card.dart';
import 'widgets/order_sheets.dart';
import 'widgets/purchase_order_icons.dart';

const _pill = Color(0xFF1677FF);
const _divider = Color(0xFFF3F4F6);

/// Order details (member-center/purchase-orders/[id], mobile layout): the
/// items with their status, the progress card and the order summary.
class PurchaseOrderDetailPage extends ConsumerWidget {
  const PurchaseOrderDetailPage({super.key, required this.orderId});

  /// The server's internal order ID (never the `PO-` display number).
  final String orderId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final signedIn = ref.watch(sessionProvider) is SignedIn;
    final order = signedIn
        ? ref.watch(purchaseOrderDetailProvider(orderId))
        : null;
    return Scaffold(
      backgroundColor: AppColors.pageBackground,
      body: Column(
        children: [
          AppHeader(
            title: 'Order details'.tr(),
            onBack: () {
              if (context.canPop()) {
                context.pop();
              } else {
                const PurchaseOrdersRoute().go(context);
              }
            },
          ),
          Expanded(
            child: switch (order) {
              null => const _DetailSkeleton(),
              AsyncData(:final value) => _Detail(order: value),
              AsyncError() => _LoadError(
                onRetry: () => ref.invalidate(purchaseOrderDetailProvider),
              ),
              _ => const _DetailSkeleton(),
            },
          ),
        ],
      ),
    );
  }
}

class _Detail extends ConsumerStatefulWidget {
  const _Detail({required this.order});

  final PurchaseOrder order;

  @override
  ConsumerState<_Detail> createState() => _DetailState();
}

class _DetailState extends ConsumerState<_Detail> {
  bool _expanded = false;

  PurchaseOrder get _order => widget.order;

  void _openRemark(OrderItem item) => unawaited(
    showAppBottomSheet<void>(
      context,
      builder: (_) => OrderRemarkSheet(orderId: _order.id, item: item),
    ),
  );

  void _openTracking(OrderShipment shipment) => unawaited(
    showAppBottomSheet<void>(
      context,
      builder: (_) => OrderTrackingSheet(shipment: shipment),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final order = _order;
    final progress = orderProgress(order);
    final status = detailStatusText(order);
    return ListView(
      padding: EdgeInsets.fromLTRB(16.w, 16.w, 16.w, 32.w),
      children: [
        _Card(
          shadow: true,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: EdgeInsets.only(bottom: 12.w),
                child: Row(
                  spacing: 8.w,
                  children: [
                    Flexible(
                      child: Text(
                        order.number,
                        style: TextStyle(
                          fontSize: 14.sp,
                          fontWeight: FontWeight.w500,
                          color: AppColors.inkSoft,
                        ),
                        textDirection: TextDirection.ltr,
                      ),
                    ),
                    _CopyButton(text: order.number),
                  ],
                ),
              ),
              for (var i = 0; i < order.items.length; i++)
                _ItemRow(
                  order: order,
                  item: order.items[i],
                  status: status,
                  last: i == order.items.length - 1,
                  onRemark: () => _openRemark(order.items[i]),
                ),
              if (progress != null)
                OrderProgressCard(
                  progress: progress,
                  // The website's /member-center/warehouse.
                  onGoToPacking: () => unawaited(
                    const ForwardingRoute(tab: 'warehouse').push<void>(context),
                  ),
                  onTracking: () {
                    final shipment = progress.shipment;
                    if (shipment != null) _openTracking(shipment);
                  },
                  // The website's /member-center/shipments; the app has no
                  // ALL tab, so Processing.
                  onCheckParcel: () => unawaited(
                    const ForwardingRoute(tab: '1').push<void>(context),
                  ),
                ),
            ],
          ),
        ),
        SizedBox(height: 16.w),
        _Summary(
          order: order,
          expanded: _expanded,
          onToggle: () => setState(() => _expanded = !_expanded),
        ),
      ],
    );
  }
}

class _Card extends StatelessWidget {
  const _Card({required this.child, this.shadow = false});

  final Widget child;
  final bool shadow;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: AppColors.background,
      borderRadius: BorderRadius.circular(12),
      boxShadow: shadow
          ? const [
              BoxShadow(
                color: Color(0x0D000000),
                offset: Offset(0, 1),
                blurRadius: 2,
              ),
            ]
          : null,
    ),
    child: Padding(padding: EdgeInsets.all(16.w), child: child),
  );
}

class _CopyButton extends ConsumerWidget {
  const _CopyButton({required this.text});

  final String text;

  @override
  Widget build(BuildContext context, WidgetRef ref) => Semantics(
    button: true,
    label: 'Copy order number'.tr(),
    excludeSemantics: true,
    child: InkResponse(
      onTap: () => copyOrderText(ref, text),
      radius: 18,
      child: SizedBox.square(
        dimension: 20.w,
        child: Center(
          child: SvgPicture.string(
            orderCopySvg('#CF0C02'),
            width: 16.w,
            height: 16.w,
          ),
        ),
      ),
    ),
  );
}

class _ItemRow extends ConsumerWidget {
  const _ItemRow({
    required this.order,
    required this.item,
    required this.status,
    required this.last,
    required this.onRemark,
  });

  final PurchaseOrder order;
  final OrderItem item;
  final String status;
  final bool last;
  final VoidCallback onRemark;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final variant = item.variantLabel;
    void open() => openOrderItem(
      context,
      ref,
      platform: order.platform,
      item: item,
      useProductId: false,
    );
    return Padding(
      padding: EdgeInsets.only(bottom: last ? 0 : 12.w),
      child: DecoratedBox(
        decoration: BoxDecoration(
          border: last
              ? null
              : const Border(bottom: BorderSide(color: _divider)),
        ),
        child: Padding(
          padding: EdgeInsets.only(bottom: last ? 0 : 12.w),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 12.w,
                children: [
                  GestureDetector(
                    onTap: open,
                    child: AppNetworkImage(
                      url: item.imageUrl,
                      width: 80.w,
                      height: 80.w,
                      radius: 8,
                    ),
                  ),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        GestureDetector(
                          onTap: open,
                          behavior: HitTestBehavior.opaque,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                item.name,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 14.sp,
                                  fontWeight: FontWeight.w500,
                                  height: 1.35,
                                  color: AppColors.inkSoft,
                                ),
                              ),
                              if (variant != null && variant.isNotEmpty)
                                Padding(
                                  padding: const EdgeInsets.only(top: 2),
                                  child: Text(
                                    variant,
                                    style: TextStyle(
                                      fontSize: 12.sp,
                                      color: AppColors.faint,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                        SizedBox(height: 8.w),
                        Row(
                          children: [
                            // The website never sets the line price here.
                            Expanded(
                              child: Text(
                                '-',
                                style: TextStyle(
                                  fontSize: 14.sp,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.primary,
                                ),
                              ),
                            ),
                            Text(
                              'x${item.quantity}',
                              style: TextStyle(
                                fontSize: 14.sp,
                                color: AppColors.inkSoft,
                              ),
                              textDirection: TextDirection.ltr,
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              if (item.hasRemark)
                Padding(
                  padding: EdgeInsets.only(top: 8.w),
                  child: Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: Semantics(
                      button: true,
                      child: Material(
                        color: _divider,
                        borderRadius: BorderRadius.circular(4),
                        clipBehavior: Clip.antiAlias,
                        child: InkWell(
                          onTap: onRemark,
                          child: Padding(
                            padding: EdgeInsets.symmetric(
                              horizontal: 8.w,
                              vertical: 2,
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              spacing: 4.w,
                              children: [
                                SvgPicture.string(
                                  orderRemarkSvg,
                                  width: 12.w,
                                  height: 12.w,
                                ),
                                Text(
                                  'Remark'.tr(),
                                  style: TextStyle(
                                    fontSize: 12.sp,
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              Padding(
                padding: EdgeInsets.only(top: 8.w),
                child: Align(
                  alignment: AlignmentDirectional.centerEnd,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: const Color(0x1A1677FF),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Padding(
                      padding: EdgeInsets.symmetric(
                        horizontal: 10.w,
                        vertical: 4,
                      ),
                      child: Text(
                        status,
                        style: TextStyle(
                          fontSize: 12.sp,
                          fontWeight: FontWeight.w500,
                          color: _pill,
                        ),
                      ),
                    ),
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

class _Summary extends StatelessWidget {
  const _Summary({
    required this.order,
    required this.expanded,
    required this.onToggle,
  });

  final PurchaseOrder order;
  final bool expanded;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    final bill = order.bill;
    String amount(int? cents) => bill == null || cents == null
        ? '-'
        : formatOrderAmount(cents, bill.currency);
    final paidAt = bill?.paidAt;
    return _Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 12.w,
        children: [
          DecoratedBox(
            decoration: const BoxDecoration(
              border: Border(bottom: BorderSide(color: AppColors.border)),
            ),
            child: Padding(
              padding: EdgeInsets.only(bottom: 8.w),
              child: Row(
                spacing: 8.w,
                children: [
                  Flexible(
                    child: Text(
                      order.number,
                      style: TextStyle(
                        fontSize: 12.sp,
                        color: AppColors.inkSoft,
                      ),
                      textDirection: TextDirection.ltr,
                    ),
                  ),
                  _CopyButton(text: order.number),
                ],
              ),
            ),
          ),
          _InfoLine('Creation time'.tr(), formatOrderTime(order.createdAt)),
          _InfoLine(
            'Payment time'.tr(),
            paidAt == null ? '-' : formatOrderTime(paidAt),
          ),
          _InfoLine(
            'Payment Method'.tr(),
            paymentMethodText(bill?.paymentMethod),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Semantics(
                button: true,
                expanded: expanded,
                child: InkWell(
                  onTap: onToggle,
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Order Total'.tr(),
                          style: TextStyle(
                            fontSize: 12.sp,
                            color: AppColors.inkSoft,
                          ),
                        ),
                      ),
                      Text(
                        amount(bill?.totalCents),
                        style: TextStyle(
                          fontSize: 14.sp,
                          fontWeight: FontWeight.w700,
                          color: const Color(0xFFEF4444),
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
              if (expanded)
                Padding(
                  padding: EdgeInsets.only(top: 12.w),
                  child: Column(
                    spacing: 8.w,
                    children: [
                      _InfoLine(
                        'Total price'.tr(),
                        amount(bill?.goodsCents),
                        labelColor: const Color(0xFF6B7280),
                        bold: false,
                      ),
                      _InfoLine(
                        'Freight'.tr(),
                        amount(bill?.shippingCents),
                        labelColor: const Color(0xFF6B7280),
                        bold: false,
                      ),
                      _InfoLine(
                        'Shopping Service Fee'.tr(),
                        amount(bill?.serviceCents),
                        labelColor: const Color(0xFF6B7280),
                        bold: false,
                      ),
                      // The website never sets this fee.
                      _InfoLine(
                        'Value-added Service Fee'.tr(),
                        '-',
                        labelColor: const Color(0xFF6B7280),
                        bold: false,
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _InfoLine extends StatelessWidget {
  const _InfoLine(
    this.label,
    this.value, {
    this.labelColor = AppColors.faint,
    this.bold = true,
  });

  final String label;
  final String value;
  final Color labelColor;
  final bool bold;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(
        child: Text(
          label,
          style: TextStyle(fontSize: 12.sp, color: labelColor),
        ),
      ),
      SizedBox(width: 8.w),
      Text(
        value,
        style: TextStyle(
          fontSize: 12.sp,
          fontWeight: bold ? FontWeight.w700 : FontWeight.w500,
          color: AppColors.inkSoft,
        ),
        textDirection: TextDirection.ltr,
      ),
    ],
  );
}

class _LoadError extends StatelessWidget {
  const _LoadError({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.all(16.w),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Semantics(
          liveRegion: true,
          container: true,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: const Color(0xFFF3F4F6),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Padding(
              padding: EdgeInsets.all(32.w),
              child: Text(
                'The order does not exist or failed to load'.tr(),
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 14.sp,
                  color: const Color(0xFF6B7280),
                ),
              ),
            ),
          ),
        ),
        SizedBox(height: 12.w),
        Center(
          child: SecondaryButton(
            label: 'Try again'.tr(),
            onPressed: onRetry,
            size: AppButtonSize.small,
            expand: false,
          ),
        ),
      ],
    ),
  );
}

class _DetailSkeleton extends StatelessWidget {
  const _DetailSkeleton();

  @override
  Widget build(BuildContext context) => Semantics(
    label: 'Loading more…'.tr(),
    liveRegion: true,
    child: ListView(
      physics: const NeverScrollableScrollPhysics(),
      padding: EdgeInsets.all(16.w),
      children: [
        _Card(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: EdgeInsets.only(bottom: 12.w),
                child: Row(
                  spacing: 8.w,
                  children: const [
                    SkeletonBox(width: 160, height: 16, radius: 4),
                    SkeletonBox(width: 16, height: 16, radius: 4),
                  ],
                ),
              ),
              for (var i = 0; i < 2; i++)
                Padding(
                  padding: EdgeInsets.only(bottom: 12.w),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        spacing: 12.w,
                        children: [
                          SkeletonBox(width: 80, height: 80.w, radius: 8),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              spacing: 8.w,
                              children: [
                                const SizedBox(
                                  width: double.infinity,
                                  child: SkeletonBox(height: 16, radius: 4),
                                ),
                                FractionallySizedBox(
                                  widthFactor: 0.66,
                                  child: const SkeletonBox(
                                    height: 12,
                                    radius: 4,
                                  ),
                                ),
                                const Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    SkeletonBox(
                                      width: 64,
                                      height: 16,
                                      radius: 4,
                                    ),
                                    SkeletonBox(
                                      width: 32,
                                      height: 16,
                                      radius: 4,
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      SizedBox(height: 8.w),
                      const Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          SkeletonBox(width: 64, height: 16, radius: 4),
                          SkeletonBox(width: 64, height: 24, radius: 12),
                        ],
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
        SizedBox(height: 16.w),
        _Card(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 12.w,
            children: [
              const SkeletonBox(width: 176, height: 16, radius: 4),
              for (var i = 0; i < 3; i++)
                const Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    SkeletonBox(width: 64, height: 12, radius: 4),
                    SkeletonBox(width: 128, height: 12, radius: 4),
                  ],
                ),
              const Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  SkeletonBox(width: 64, height: 12, radius: 4),
                  SkeletonBox(width: 80, height: 16, radius: 4),
                ],
              ),
            ],
          ),
        ),
      ],
    ),
  );
}
