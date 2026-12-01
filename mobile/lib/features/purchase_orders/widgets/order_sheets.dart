import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/scale.dart';
import '../data/purchase_order_models.dart';
import '../data/purchase_orders.dart';
import 'order_actions.dart';
import 'purchase_order_icons.dart';

const _sheetTitle = Color(0xFF1A1A1A);
const _timeline = Color(0xFFE5E7EB);
const _mutedText = Color(0xFF6B7280);

class _SheetHeader extends StatelessWidget {
  const _SheetHeader({required this.title, this.centered = false});

  final String title;
  final bool centered;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      if (centered) SizedBox(width: 36.w),
      Expanded(
        child: Text(
          title,
          textAlign: centered ? TextAlign.center : TextAlign.start,
          style: TextStyle(
            fontSize: 16.sp,
            fontWeight: FontWeight.w700,
            color: _sheetTitle,
          ),
        ),
      ),
      Semantics(
        button: true,
        label: 'Close'.tr(),
        excludeSemantics: true,
        child: InkResponse(
          onTap: () => Navigator.of(context).maybePop(),
          radius: 20,
          child: SizedBox.square(
            dimension: 36.w,
            child: Center(
              child: SvgPicture.string(
                orderCloseSvg,
                width: 18.w,
                height: 18.w,
              ),
            ),
          ),
        ),
      ),
    ],
  );
}

/// The read-only remark of an order line: its text and photos
/// (`Product Remark`).
class OrderRemarkSheet extends StatelessWidget {
  const OrderRemarkSheet({
    super.key,
    required this.orderId,
    required this.item,
  });

  final String orderId;
  final OrderItem item;

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    padding: EdgeInsetsDirectional.fromSTEB(20.w, 0, 20.w, 16.w),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _SheetHeader(title: 'Product Remark'.tr()),
        SizedBox(height: 8.w),
        Semantics(
          label: 'Product Remark'.tr(),
          readOnly: true,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 100),
            child: InputDecorator(
              isEmpty: item.remark.isEmpty,
              decoration: InputDecoration(
                hintText: 'Please enter your requirements for this product'
                    .tr(),
                hintStyle: TextStyle(fontSize: 14.sp, color: AppColors.faint),
                contentPadding: EdgeInsets.symmetric(
                  horizontal: 12.w,
                  vertical: 8,
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                  borderSide: const BorderSide(color: AppColors.divider),
                ),
              ),
              child: Text(
                item.remark,
                style: TextStyle(fontSize: 14.sp, color: AppColors.ink),
              ),
            ),
          ),
        ),
        if (item.attachmentIds.isNotEmpty) ...[
          SizedBox(height: 12.w),
          Wrap(
            spacing: 8.w,
            runSpacing: 8.w,
            children: [
              for (final id in item.attachmentIds)
                OrderAttachmentImage(orderId: orderId, attachmentId: id),
            ],
          ),
        ],
      ],
    ),
  );
}

/// A remark photo, read with the session.
class OrderAttachmentImage extends ConsumerWidget {
  const OrderAttachmentImage({
    super.key,
    required this.orderId,
    required this.attachmentId,
  });

  final String orderId;
  final String attachmentId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final side = 80.w;
    final bytes = ref
        .watch(purchaseOrderAttachmentProvider(orderId, attachmentId))
        .value;
    const fallback = ColoredBox(color: AppColors.placeholderSurface);
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppColors.divider),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(7),
        child: SizedBox.square(
          dimension: side - 2,
          child: bytes == null
              ? fallback
              : Image.memory(
                  bytes,
                  fit: BoxFit.cover,
                  cacheWidth: (side * MediaQuery.devicePixelRatioOf(context))
                      .round(),
                  errorBuilder: (_, _, _) => fallback,
                ),
        ),
      ),
    );
  }
}

final _eventTime = DateFormat('MM/dd/yyyy, HH:mm:ss', 'en');

String _formatEvent(String at) {
  final time = DateTime.tryParse(at);
  return time == null ? at : _eventTime.format(time.toLocal());
}

/// The carrier events of an international shipment (`Tracking`).
class OrderTrackingSheet extends ConsumerWidget {
  const OrderTrackingSheet({super.key, required this.shipment});

  final OrderShipment shipment;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final number = shipment.trackingNumber?.isNotEmpty == true
        ? shipment.trackingNumber!
        : shipment.publicId;
    // Newest first.
    final events = shipment.events.reversed.toList();
    return SingleChildScrollView(
      padding: EdgeInsetsDirectional.fromSTEB(20.w, 0, 20.w, 12.w),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _SheetHeader(title: 'Tracking'.tr(), centered: true),
          SizedBox(height: 12.w),
          Wrap(
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 8.w,
            children: [
              Text(
                'International tracking no:'.tr(),
                style: TextStyle(
                  fontSize: 14.sp,
                  color: AppColors.textSecondary,
                ),
              ),
              Text(
                number.isEmpty ? '—' : number,
                style: TextStyle(
                  fontSize: 16.sp,
                  fontWeight: FontWeight.w600,
                  color: AppColors.text,
                ),
                textDirection: TextDirection.ltr,
              ),
              if (number.isNotEmpty)
                Semantics(
                  button: true,
                  label: 'Copy tracking number'.tr(),
                  excludeSemantics: true,
                  child: InkResponse(
                    onTap: () => copyOrderText(ref, number),
                    radius: 18,
                    child: Padding(
                      padding: const EdgeInsets.all(4),
                      child: SvgPicture.string(
                        orderCopySvg('#6B7280'),
                        width: 16.w,
                        height: 16.w,
                      ),
                    ),
                  ),
                ),
            ],
          ),
          SizedBox(height: 14.w),
          if (events.isEmpty)
            Text(
              'No logistics information available at the moment'.tr(),
              style: TextStyle(fontSize: 14.sp, color: AppColors.subtle),
            )
          else
            _Timeline(events: events),
        ],
      ),
    );
  }
}

class _Timeline extends StatelessWidget {
  const _Timeline({required this.events});

  final List<TrackingEvent> events;

  @override
  Widget build(BuildContext context) => Stack(
    children: [
      if (events.length > 1)
        PositionedDirectional(
          start: 9.w,
          top: 12,
          bottom: 12,
          child: const SizedBox(width: 2, child: ColoredBox(color: _timeline)),
        ),
      Padding(
        padding: EdgeInsetsDirectional.only(start: 4.w),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (var i = 0; i < events.length; i++)
              Padding(
                padding: EdgeInsets.only(
                  bottom: i == events.length - 1 ? 0 : 24,
                ),
                child: _EventRow(event: events[i], latest: i == 0),
              ),
          ],
        ),
      ),
    ],
  );
}

class _EventRow extends StatelessWidget {
  const _EventRow({required this.event, required this.latest});

  final TrackingEvent event;
  final bool latest;

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    spacing: 12.w,
    children: [
      Padding(
        padding: const EdgeInsets.only(top: 8),
        child: Container(
          width: 12,
          height: 12,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: latest ? AppColors.primary : AppColors.background,
            border: Border.all(
              width: 2,
              color: latest ? AppColors.primary : const Color(0xFFD1D5DB),
            ),
          ),
        ),
      ),
      Expanded(
        child: Padding(
          padding: const EdgeInsets.only(top: 2),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 4,
            children: [
              Text(
                event.text,
                style: TextStyle(
                  fontSize: 14.sp,
                  fontWeight: latest ? FontWeight.w500 : FontWeight.w400,
                  color: latest ? AppColors.primary : _mutedText,
                ),
              ),
              Text(
                _formatEvent(event.at),
                style: TextStyle(fontSize: 12.sp, color: _mutedText),
                textDirection: TextDirection.ltr,
              ),
            ],
          ),
        ),
      ),
    ],
  );
}
