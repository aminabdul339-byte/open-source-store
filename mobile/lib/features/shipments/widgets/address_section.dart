import 'dart:math' show sqrt2;

import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/scale.dart';
import '../../../gen/addresses/models/address_response.dart';
import '../../../shared/widgets/skeleton_box.dart';
import '../../addresses/data/address_display.dart';
import 'shipment_icons.dart';

/// The website's `addressIsAddressComplete`.
bool isShippingAddressComplete(Address$Response address) =>
    address.city.trim().isNotEmpty &&
    (address.addressLine1.trim().isNotEmpty ||
        (address.addressLine2?.trim().isNotEmpty ?? false)) &&
    address.name.trim().isNotEmpty &&
    address.phone.trim().isNotEmpty;

String addressPhone(Address$Response address) =>
    '${address.phoneCode} ${address.phone}'.trim();

const addressWarningBackground = Color(0xFFFFF7E6);
const addressWarningInk = Color(0xFF9A5B00);

/// The selected address, or the entry point for a first address.
class ShippingAddressSection extends StatelessWidget {
  const ShippingAddressSection({
    super.key,
    required this.address,
    required this.onChange,
    required this.onAdd,
    required this.onEdit,
  }) : loading = false;

  const ShippingAddressSection.loading({super.key})
    : loading = true,
      address = null,
      onChange = null,
      onAdd = null,
      onEdit = null;

  final bool loading;
  final Address$Response? address;
  final VoidCallback? onChange;
  final VoidCallback? onAdd;
  final VoidCallback? onEdit;

  @override
  Widget build(BuildContext context) {
    final address = this.address;
    final incomplete = address != null && !isShippingAddressComplete(address);
    return Material(
      color: AppColors.background,
      borderRadius: BorderRadius.circular(14.w),
      clipBehavior: Clip.antiAlias,
      child: loading
          ? const _AddressSkeleton()
          : InkWell(
              onTap: address == null ? onAdd : onChange,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _AddressCardRow(address: address, incomplete: incomplete),
                  if (incomplete) _AddressWarning(onEdit: onEdit!),
                  SizedBox(
                    height: 3.w,
                    child: CustomPaint(painter: _AirmailPainter(Scale.factor)),
                  ),
                ],
              ),
            ),
    );
  }
}

class _AddressCardRow extends StatelessWidget {
  const _AddressCardRow({required this.address, required this.incomplete});

  final Address$Response? address;
  final bool incomplete;

  @override
  Widget build(BuildContext context) {
    final address = this.address;
    final icon = Container(
      width: 36.w,
      height: 36.w,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: address == null ? AppColors.primary : const Color(0x14CF0C02),
      ),
      child: SvgPicture.string(
        address == null ? plusSvg('#FFFFFF') : pinRedSvg,
        width: 18.w,
        height: 18.w,
      ),
    );
    return Padding(
      padding: EdgeInsetsDirectional.fromSTEB(
        16.w,
        address == null ? 18.w : 16.w,
        12.w,
        address == null ? 18.w : (incomplete ? 12.w : 16.w),
      ),
      child: Stack(
        children: [
          Row(
            spacing: 12.w,
            children: [
              if (address == null)
                icon
              else
                SizedBox(width: 36.w, height: 38.w),
              Expanded(
                child: address == null
                    ? Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        spacing: 3.w,
                        children: [
                          Text(
                            'Add shipping address'.tr(),
                            style: TextStyle(
                              fontSize: 15.sp,
                              fontWeight: FontWeight.w600,
                              color: AppColors.text,
                            ),
                          ),
                          Text(
                            'Shipping options appear once an address is set'
                                .tr(),
                            style: TextStyle(
                              fontSize: 12.sp,
                              color: AppColors.muted,
                            ),
                          ),
                        ],
                      )
                    : ShippingAddressSummary(address: address),
              ),
              SvgPicture.string(
                chevronRightSvg('#B0B4BB'),
                width: 18.w,
                height: 18.w,
                matchTextDirection: true,
              ),
            ],
          ),
          if (address != null)
            PositionedDirectional(start: 0, top: 2.w, child: icon),
        ],
      ),
    );
  }
}

/// Address identity and formatted destination used by the card and picker.
class ShippingAddressSummary extends StatelessWidget {
  const ShippingAddressSummary({
    super.key,
    required this.address,
    this.inSheet = false,
  });

  final Address$Response address;
  final bool inSheet;

  @override
  Widget build(BuildContext context) {
    final lines = formatAddressLines(address);
    final phone = addressPhone(address);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: (inSheet ? 4 : 5).w,
      children: [
        Row(
          spacing: 8.w,
          crossAxisAlignment: CrossAxisAlignment.baseline,
          textBaseline: TextBaseline.alphabetic,
          children: [
            Flexible(
              child: Text(
                address.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: (inSheet ? 14 : 15).sp,
                  fontWeight: FontWeight.w600,
                  color: AppColors.text,
                ),
              ),
            ),
            if (phone.isNotEmpty)
              Flexible(
                flex: 2,
                child: Text(
                  phone,
                  textDirection: TextDirection.ltr,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: (inSheet ? 12 : 12.5).sp,
                    color: AppColors.muted,
                  ),
                ),
              ),
          ],
        ),
        Text(
          lines.isEmpty ? 'Incomplete address'.tr() : lines.join(', '),
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: (inSheet ? 12 : 12.5).sp,
            height: 1.5,
            color: AppColors.textSecondary,
          ),
        ),
      ],
    );
  }
}

class _AddressWarning extends StatelessWidget {
  const _AddressWarning({required this.onEdit});

  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsetsDirectional.fromSTEB(16.w, 0, 16.w, 14.w),
    child: DecoratedBox(
      decoration: BoxDecoration(
        color: addressWarningBackground,
        borderRadius: BorderRadius.circular(8.w),
      ),
      child: Padding(
        padding: EdgeInsetsDirectional.fromSTEB(10.w, 0, 4.w, 0),
        child: Row(
          spacing: 8.w,
          children: [
            SvgPicture.string(warningTriangleSvg, width: 15.w, height: 15.w),
            Expanded(
              child: Padding(
                padding: EdgeInsets.symmetric(vertical: 8.w),
                child: Text(
                  'Please complete the shipping address to avoid delays in shipment'
                      .tr(),
                  style: TextStyle(
                    fontSize: 12.sp,
                    height: 1.45,
                    color: addressWarningInk,
                  ),
                ),
              ),
            ),
            TextButton(
              onPressed: onEdit,
              style: TextButton.styleFrom(
                foregroundColor: addressWarningInk,
                minimumSize: const Size(44, 44),
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                visualDensity: VisualDensity.standard,
                padding: EdgeInsets.symmetric(horizontal: 4.w),
                textStyle: TextStyle(
                  fontSize: 12.sp,
                  fontWeight: FontWeight.w600,
                  decoration: TextDecoration.underline,
                ),
              ),
              child: Text('Edit'.tr()),
            ),
          ],
        ),
      ),
    ),
  );
}

class _AddressSkeleton extends StatelessWidget {
  const _AddressSkeleton();

  @override
  Widget build(BuildContext context) => Semantics(
    label: 'Loading'.tr(),
    liveRegion: true,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: EdgeInsetsDirectional.fromSTEB(16.w, 16.w, 12.w, 16.w),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 12.w,
            children: [
              Padding(
                padding: EdgeInsets.only(top: 2.w),
                child: SkeletonBox(width: 36, height: 36.w, radius: 18.w),
              ),
              Expanded(
                child: Padding(
                  padding: EdgeInsets.only(top: 2.w),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: 8.w,
                    children: const [
                      Row(
                        children: [
                          Flexible(child: SkeletonBox(width: 96, height: 15)),
                          SizedBox(width: 8),
                          Flexible(child: SkeletonBox(width: 84, height: 15)),
                        ],
                      ),
                      FractionallySizedBox(
                        widthFactor: 1,
                        child: SkeletonBox(height: 12),
                      ),
                      FractionallySizedBox(
                        widthFactor: .62,
                        child: SkeletonBox(height: 12),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
        SizedBox(
          height: 3.w,
          child: const ColoredBox(color: AppColors.skeletonBase),
        ),
      ],
    ),
  );
}

class _AirmailPainter extends CustomPainter {
  const _AirmailPainter(this.scale);

  final double scale;

  @override
  void paint(Canvas canvas, Size size) {
    final stripe = 10 * sqrt2 * scale;
    final period = 30 * sqrt2 * scale;
    final paint = Paint();
    canvas.save();
    canvas.clipRect(Offset.zero & size);
    for (var start = 0.0; start < size.width + size.height; start += period) {
      for (final (offset, color) in [
        (0.0, AppColors.primary),
        (period / 2, AppColors.lightOrange),
      ]) {
        final x = start + offset;
        final path = Path()
          ..moveTo(x, 0)
          ..lineTo(x + stripe, 0)
          ..lineTo(x + stripe - size.height, size.height)
          ..lineTo(x - size.height, size.height)
          ..close();
        canvas.drawPath(path, paint..color = color);
      }
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_AirmailPainter oldDelegate) => scale != oldDelegate.scale;
}
