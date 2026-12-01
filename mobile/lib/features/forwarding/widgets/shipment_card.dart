import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/scale.dart';
import '../../../gen/api.dart';
import '../data/forwarding_models.dart';
import 'forwarding_controls.dart';
import 'forwarding_icons.dart';
import 'forwarding_photo.dart';

/// Packing photos shown on a card (`packPictures.slice(0, 5)`).
const packingPhotoLimit = 5;

const _bodyInk = AppColors.textSecondary;
const _orange = Color(0xFFFF6A00);

/// One shipment of the Parcel tabs (the website's mobile card in
/// `shipments/page-client.tsx`): number, status, shipping type, weight,
/// dimension, packing photos, Total Freight (never while Processing), the In
/// Transit banner and Pay (Pending payment only). Tapping the card opens the
/// shipment (the site's Details button).
class ShipmentCard extends ConsumerWidget {
  const ShipmentCard({
    super.key,
    required this.shipment,
    required this.onOpen,
    required this.onTrack,
    required this.onPay,
    this.paying = false,
    this.payDisabled = false,
  });

  final Shipment$Response shipment;
  final VoidCallback onOpen;
  final VoidCallback onTrack;
  final VoidCallback onPay;

  /// This card's checkout is being created (spinner on Pay).
  final bool paying;

  /// Some card's checkout is being created: no second Pay.
  final bool payDisabled;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final stage = shipmentStage(shipment);
    final processing = stage == 1;
    final weight = processing ? null : formatKg(shipment.finalWeightGrams);
    final dimension = formatDimensionCm(
      shipment.finalLengthMm,
      shipment.finalWidthMm,
      shipment.finalHeightMm,
    );
    final photos = photoUrls(shipment.photos);
    final trackingNumber = shipment.trackingNumber ?? '';
    final line = shipment.shippingMethod?.routeName;
    final bodyStyle = TextStyle(fontSize: 11.5.sp, color: _bodyInk);
    return ForwardingCard(
      onTap: onOpen,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 10.w,
        children: [
          Row(
            spacing: 8.w,
            children: [
              Expanded(
                child: Row(
                  spacing: 6.w,
                  children: [
                    Flexible(
                      child: LtrText(
                        shipment.publicId,
                        style: TextStyle(
                          fontSize: 13.sp,
                          fontWeight: FontWeight.w500,
                          color: AppColors.ink,
                        ),
                      ),
                    ),
                    CopyIconButton(
                      label: 'Copy order number'.tr(),
                      onTap: () => copyForwardingText(
                        ref,
                        shipment.publicId,
                        success: 'Copied to clipboard'.tr(),
                        failure: 'Copy failed'.tr(),
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 4.w),
                decoration: BoxDecoration(
                  color: const Color(0x14CF0C02),
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Text(
                  shipmentStatusLabel(shipment),
                  style: TextStyle(
                    fontSize: 11.5.sp,
                    fontWeight: FontWeight.w500,
                    color: AppColors.primary,
                  ),
                ),
              ),
            ],
          ),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 12.w,
            children: [
              Text('${'Shipping Type'.tr()}:', style: bodyStyle),
              Expanded(
                child: Text(
                  line == null || line.isEmpty ? '-' : line,
                  textAlign: TextAlign.end,
                  style: bodyStyle,
                ),
              ),
            ],
          ),
          Text(
            '${'Weight:'.tr()} ${weight == null ? '-' : '$weight KG'}',
            style: bodyStyle,
          ),
          Text('${'Dimension:'.tr()} ${dimension ?? '-'}', style: bodyStyle),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Packing Photos'.tr(),
                style: TextStyle(fontSize: 11.5.sp, color: AppColors.muted),
              ),
              SizedBox(height: 8.w),
              if (photos.isEmpty)
                Text('-', style: TextStyle(fontSize: 13.sp))
              else
                Wrap(
                  spacing: 4.w,
                  runSpacing: 4.w,
                  children: [
                    for (
                      var i = 0;
                      i < photos.length && i < packingPhotoLimit;
                      i++
                    )
                      ForwardingPhoto(
                        url: photos[i],
                        side: 48.w,
                        onTap: () =>
                            previewForwardingPhotos(context, ref, photos, i),
                      ),
                  ],
                ),
            ],
          ),
          // The hairline only heads the freight row; Processing has none.
          if (!processing)
            Container(
              padding: EdgeInsets.only(top: 10.w),
              decoration: const BoxDecoration(
                border: Border(top: BorderSide(color: Color(0xFFF3F3F5))),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.end,
                spacing: 8.w,
                children: [
                  Text(
                    'Total Freight:'.tr(),
                    style: TextStyle(fontSize: 13.sp, color: _bodyInk),
                  ),
                  Flexible(
                    child: LtrText(
                      shipmentFreight(shipment),
                      style: TextStyle(
                        fontSize: 14.sp,
                        fontWeight: FontWeight.w600,
                        color: AppColors.primary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          if (stage > 2 && trackingNumber.isNotEmpty)
            Semantics(
              button: true,
              label: 'In Transit'.tr(),
              excludeSemantics: true,
              onTap: onTrack,
              child: GestureDetector(
                onTap: onTrack,
                behavior: HitTestBehavior.opaque,
                child: Container(
                  padding: EdgeInsets.all(12.w),
                  decoration: BoxDecoration(
                    color: const Color(0x1AFF6A00),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    spacing: 12.w,
                    children: [
                      SvgPicture.string(
                        forwardingTruckSvg,
                        width: 20.w,
                        height: 20.w,
                      ),
                      Expanded(
                        child: Text(
                          'In Transit'.tr(),
                          style: TextStyle(
                            fontSize: 13.sp,
                            fontWeight: FontWeight.w500,
                            color: _orange,
                          ),
                        ),
                      ),
                      SvgPicture.string(
                        forwardingArrowRightSvg,
                        width: 16.w,
                        height: 16.w,
                        matchTextDirection: true,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          if (stage == 2)
            Align(
              alignment: AlignmentDirectional.centerEnd,
              child: _ActionButton(
                label: 'Pay'.tr(),
                filled: true,
                horizontal: 22,
                loading: paying,
                onTap: payDisabled ? null : onPay,
              ),
            ),
        ],
      ),
    );
  }
}

class _ActionButton extends StatelessWidget {
  const _ActionButton({
    required this.label,
    required this.filled,
    required this.horizontal,
    required this.onTap,
    this.loading = false,
  });

  final String label;
  final bool filled;
  final double horizontal;
  final VoidCallback? onTap;
  final bool loading;

  @override
  Widget build(BuildContext context) {
    final enabled = onTap != null && !loading;
    final fg = filled ? AppColors.onPrimary : AppColors.primary;
    return Semantics(
      button: true,
      enabled: enabled,
      label: label,
      excludeSemantics: true,
      onTap: enabled ? onTap : null,
      child: Material(
        color: filled
            ? (enabled ? AppColors.primary : AppColors.primaryDisabled)
            : Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
          side: filled
              ? BorderSide.none
              : const BorderSide(color: AppColors.primary),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: enabled ? onTap : null,
          child: Container(
            height: 40,
            padding: EdgeInsets.symmetric(horizontal: horizontal.w),
            alignment: Alignment.center,
            child: loading
                ? SizedBox(
                    width: 18.w,
                    height: 18.w,
                    child: CircularProgressIndicator(strokeWidth: 2, color: fg),
                  )
                : Text(
                    label,
                    style: TextStyle(
                      fontSize: 13.5.sp,
                      fontWeight: FontWeight.w500,
                      color: fg,
                    ),
                  ),
          ),
        ),
      ),
    );
  }
}
