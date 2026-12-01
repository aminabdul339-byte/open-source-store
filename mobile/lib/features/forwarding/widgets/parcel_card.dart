import 'dart:math' as math;

import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/scale.dart';
import '../../../gen/api.dart';
import '../../../shared/widgets/app_network_image.dart';
import '../data/forwarding_models.dart';
import 'forwarding_controls.dart';
import 'forwarding_icons.dart';
import 'forwarding_photo.dart';

/// QC photos shown before the "+N" tile (`QC_PREVIEW_LIMIT`).
const qcPreviewLimit = 2;

const _valueInk = Color(0xFF111827);
const _blue = Color(0xFF1677FF);

/// One parcel of the Warehouse tab (the website's mobile card in
/// `warehouse/page-client.tsx`): number + copy + date, the goods, weight,
/// dimension, attributes, remaining storage and the QC photos. A parcel the
/// server marks eligible has a round check.
class ParcelCard extends ConsumerStatefulWidget {
  const ParcelCard({
    super.key,
    required this.parcel,
    required this.selected,
    required this.onToggle,
    required this.onOpen,
  });

  final Package parcel;
  final bool selected;
  final VoidCallback onToggle;
  final VoidCallback onOpen;

  @override
  ConsumerState<ParcelCard> createState() => _ParcelCardState();
}

class _ParcelCardState extends ConsumerState<ParcelCard> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final parcel = widget.parcel;
    final number = parcel.domesticTrackingNumber.isNotEmpty
        ? parcel.domesticTrackingNumber
        : parcel.publicId;
    final goods = parcel.goodsItems;
    final shown = _expanded ? goods : goods.take(1).toList();
    final weight = formatKg(parcel.weightGrams);
    final dimension = formatDimensionCm(
      parcel.lengthMm,
      parcel.widthMm,
      parcel.heightMm,
    );
    final qc = photoUrls(parcel.photos);
    final days = parcel.freeStorageRemainingDays;
    return ForwardingCard(
      onTap: widget.onOpen,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 16.w,
        children: [
          Row(
            children: [
              if (parcel.eligible) ...[
                RoundCheck(
                  selected: widget.selected,
                  onTap: widget.onToggle,
                  label: 'Select parcel'.tr(),
                ),
                SizedBox(width: 6.w),
              ],
              // The number and its copy button take everything left of the
              // date (a Flexible + Spacer pair split it in half and wrapped
              // long numbers); one line, the copy button copies it whole.
              Expanded(
                child: Row(
                  children: [
                    Flexible(
                      child: Text(
                        number,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        textDirection: TextDirection.ltr,
                        style: TextStyle(
                          fontSize: 13.sp,
                          fontWeight: FontWeight.w500,
                          color: AppColors.ink,
                        ),
                      ),
                    ),
                    CopyIconButton(
                      label: 'Copy parcel number'.tr(),
                      onTap: () => copyForwardingText(
                        ref,
                        number,
                        success: 'Successfully copied to clipboard'.tr(),
                        failure: 'Failed to copy to clipboard'.tr(),
                      ),
                    ),
                  ],
                ),
              ),
              SizedBox(width: 8.w),
              LtrText(
                formatListTime(parcel.createdAt),
                style: TextStyle(
                  fontSize: 11.sp,
                  color: const Color(0xFF9CA3AF),
                ),
              ),
            ],
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 14.w,
            children: [
              if (goods.isEmpty)
                _GoodsRow(
                  imageUrl: null,
                  name: parcel.productName?.isNotEmpty == true
                      ? parcel.productName!
                      : 'Parcel'.tr(),
                  quantity: null,
                  primary: true,
                )
              else
                for (var i = 0; i < shown.length; i++)
                  _GoodsRow(
                    imageUrl: shown[i].imageUrl,
                    name: shown[i].name.isNotEmpty
                        ? shown[i].name
                        : 'Unnamed product'.tr(),
                    quantity: shown[i].quantity,
                    primary: i == 0,
                  ),
              if (goods.length > 1)
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: _ExpandButton(
                    expanded: _expanded,
                    onTap: () => setState(() => _expanded = !_expanded),
                  ),
                ),
            ],
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 10.w,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                children: [
                  Expanded(
                    flex: 2,
                    child: Text.rich(
                      TextSpan(
                        text: '${'Weight:'.tr()} ',
                        style: TextStyle(
                          fontSize: 11.5.sp,
                          color: AppColors.muted,
                        ),
                        children: [
                          if (weight == null)
                            TextSpan(
                              text: '—',
                              style: TextStyle(
                                fontSize: 13.sp,
                                color: _valueInk,
                              ),
                            )
                          else ...[
                            TextSpan(
                              text: weight,
                              style: TextStyle(
                                fontSize: 13.sp,
                                fontWeight: FontWeight.w700,
                                color: _valueInk,
                              ),
                            ),
                            TextSpan(
                              text: ' KG',
                              style: TextStyle(
                                fontSize: 13.sp,
                                color: _valueInk,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                  SizedBox(width: 12.w),
                  Expanded(
                    flex: 3,
                    child: Text.rich(
                      TextSpan(
                        text: '${'Dimension:'.tr()} ',
                        style: TextStyle(
                          fontSize: 11.5.sp,
                          color: AppColors.muted,
                        ),
                        children: [
                          TextSpan(
                            text: dimension ?? '—',
                            style: TextStyle(
                              fontSize: 11.5.sp,
                              color: _valueInk,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
              if (parcel.cargoAttributes.isEmpty)
                Text(
                  '—',
                  style: TextStyle(fontSize: 13.sp, color: AppColors.muted),
                )
              else
                Wrap(
                  spacing: 8.w,
                  runSpacing: 8.w,
                  children: [
                    for (final attribute in parcel.cargoAttributes)
                      Container(
                        padding: EdgeInsets.symmetric(
                          horizontal: 8.w,
                          vertical: 4.w,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0x14CF0C02),
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Text(
                          attribute,
                          style: TextStyle(
                            fontSize: 11.5.sp,
                            color: AppColors.primary,
                          ),
                        ),
                      ),
                  ],
                ),
            ],
          ),
          if (days != null)
            Row(
              spacing: 8.w,
              children: [
                SvgPicture.string(
                  forwardingClockSvg,
                  width: 16.w,
                  height: 16.w,
                ),
                Flexible(
                  child: Text(
                    'Remaining Storage {days} days'.tr(
                      namedArgs: {'days': '$days'},
                    ),
                    style: TextStyle(
                      fontSize: 13.sp,
                      color: const Color(0xFF2563EB),
                    ),
                  ),
                ),
              ],
            ),
          if (qc.isNotEmpty)
            Row(
              spacing: 8.w,
              children: [
                Text(
                  'Standard QC'.tr(),
                  style: TextStyle(fontSize: 11.5.sp, color: AppColors.muted),
                ),
                Flexible(
                  child: Row(
                    spacing: 4.w,
                    children: [
                      for (var i = 0; i < qc.length && i < qcPreviewLimit; i++)
                        ForwardingPhoto(
                          url: qc[i],
                          side: 40.w,
                          onTap: () =>
                              previewForwardingPhotos(context, ref, qc, i),
                        ),
                      if (qc.length > qcPreviewLimit)
                        _MoreTile(
                          count: qc.length - qcPreviewLimit,
                          onTap: () => previewForwardingPhotos(
                            context,
                            ref,
                            qc,
                            qcPreviewLimit,
                          ),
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

class _GoodsRow extends StatelessWidget {
  const _GoodsRow({
    required this.imageUrl,
    required this.name,
    required this.quantity,
    required this.primary,
  });

  final String? imageUrl;
  final String name;
  final int? quantity;
  final bool primary;

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    spacing: 14.w,
    children: [
      DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(6),
          border: Border.all(color: const Color(0xFFE5E7EB)),
        ),
        child: AppNetworkImage(
          url: imageUrl == null ? null : fixedImageUrl(imageUrl!),
          width: 94.w,
          height: 94.w,
          radius: 5,
        ),
      ),
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 8.w,
          children: [
            Text(
              name,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 13.5.sp,
                height: 1.4,
                fontWeight: primary ? FontWeight.w700 : FontWeight.w400,
                color: AppColors.captionStrong,
              ),
            ),
            if (quantity != null)
              LtrText(
                'x$quantity',
                style: TextStyle(fontSize: 11.5.sp, color: AppColors.muted),
              ),
          ],
        ),
      ),
    ],
  );
}

/// The website's `fixImageUrl`: spaces escaped, trimmed.
String fixedImageUrl(String url) => url.replaceAll(' ', '%20').trim();

class _ExpandButton extends StatelessWidget {
  const _ExpandButton({required this.expanded, required this.onTap});

  final bool expanded;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    expanded: expanded,
    child: GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 4.w),
        decoration: BoxDecoration(
          color: const Color(0x1A1677FF),
          borderRadius: BorderRadius.circular(4),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          spacing: 4.w,
          children: [
            Text(
              expanded ? 'Collapse'.tr() : 'Multiple items'.tr(),
              style: TextStyle(fontSize: 11.5.sp, color: _blue),
            ),
            Transform.rotate(
              angle: expanded ? math.pi : 0,
              child: SvgPicture.string(
                forwardingChevronDownSvg,
                width: 12.w,
                height: 12.w,
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

class _MoreTile extends StatelessWidget {
  const _MoreTile({required this.count, required this.onTap});

  final int count;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => GestureDetector(
    onTap: onTap,
    behavior: HitTestBehavior.opaque,
    child: CustomPaint(
      painter: _DashedBorder(),
      child: SizedBox.square(
        dimension: 40.w,
        child: Center(
          child: LtrText(
            '+$count',
            style: TextStyle(
              fontSize: 11.5.sp,
              fontWeight: FontWeight.w500,
              color: AppColors.primary,
            ),
          ),
        ),
      ),
    ),
  );
}

/// A 1 px dashed rounded border (`border: 1px dashed #D1D5DB`).
class _DashedBorder extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()
      ..addRRect(
        RRect.fromRectAndRadius(
          (Offset.zero & size).deflate(0.5),
          const Radius.circular(4),
        ),
      );
    final paint = Paint()
      ..color = const Color(0xFFD1D5DB)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    for (final metric in path.computeMetrics()) {
      var distance = 0.0;
      while (distance < metric.length) {
        canvas.drawPath(metric.extractPath(distance, distance + 3), paint);
        distance += 6;
      }
    }
  }

  @override
  bool shouldRepaint(_DashedBorder oldDelegate) => false;
}
