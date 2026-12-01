import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/scale.dart';
import '../../../shared/widgets/platform_logo.dart';
import '../../../shared/widgets/skeleton_box.dart';
import '../data/checkout_draft.dart';
import 'checkout_icons.dart';
import 'checkout_photo.dart';

class CheckoutShopCard extends StatefulWidget {
  const CheckoutShopCard({
    super.key,
    required this.shop,
    required this.quote,
    required this.remarks,
    required this.onNotes,
    required this.onProduct,
  });

  final CheckoutShop shop;
  final CheckoutQuote quote;
  final Map<CheckoutLine, CheckoutRemark> remarks;
  final ValueChanged<CheckoutLine>? onNotes;
  final ValueChanged<CheckoutLine> onProduct;

  @override
  State<CheckoutShopCard> createState() => _CheckoutShopCardState();
}

class _CheckoutShopCardState extends State<CheckoutShopCard> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final shop = widget.shop;
    final amounts = shop.amounts;
    final name = shop.name;
    final format = widget.quote.format;
    return _ShopSurface(
      children: [
        _ShopHeading(
          children: [
            PlatformLogo(platform: shop.platform),
            SizedBox(width: 8.w),
            Expanded(
              child: Text(
                name == null || name.isEmpty
                    ? switch (shop.platform) {
                        '1688' => '1688'.tr(),
                        'taobao' => 'Taobao'.tr(),
                        'weidian' => 'Weidian'.tr(),
                        _ => 'Unknown Shop'.tr(),
                      }
                    : name,
                style: TextStyle(fontSize: 13.sp, fontWeight: FontWeight.w600),
              ),
            ),
          ],
        ),
        for (final line in shop.lines)
          _ShopLine(
            line: line,
            unit: widget.quote.unitPrice(line),
            note: widget.remarks[line],
            onNotes: widget.onNotes == null
                ? null
                : () => widget.onNotes!(line),
            onTap: line.item == null ? null : () => widget.onProduct(line),
          ),
        Semantics(
          expanded: _expanded,
          button: true,
          child: InkWell(
            onTap: () => setState(() => _expanded = !_expanded),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 46),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      'Order Amount'.tr(),
                      style: TextStyle(
                        fontSize: 12.5.sp,
                        color: AppColors.inkSoft,
                      ),
                    ),
                  ),
                  Text(
                    format(amounts.totalCents),
                    style: _priceStyle(),
                    textDirection: TextDirection.ltr,
                  ),
                  SizedBox(width: 6.w),
                  AnimatedRotation(
                    turns: _expanded ? 0.5 : 0,
                    duration: MediaQuery.disableAnimationsOf(context)
                        ? Duration.zero
                        : const Duration(milliseconds: 200),
                    child: SvgPicture.string(
                      checkoutExpandSvg,
                      width: 16.w,
                      height: 16.w,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        if (_expanded)
          Padding(
            padding: EdgeInsets.only(bottom: 12.w),
            child: Column(
              spacing: 6.w,
              children: [
                _AmountRow(
                  'Total Product Price'.tr(),
                  format(amounts.goodsCents),
                ),
                _AmountRow(
                  'Domestic Shipping Fee'.tr(),
                  format(amounts.shippingCents),
                ),
                _AmountRow(
                  'Purchase Service Fee'.tr(),
                  amounts.serviceCents == null
                      ? '—'
                      : format(amounts.serviceCents!),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

TextStyle _priceStyle() => TextStyle(
  color: AppColors.primary,
  fontSize: 14.sp,
  fontWeight: FontWeight.w700,
);

class _ShopSurface extends StatelessWidget {
  const _ShopSurface({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Material(
    color: AppColors.background,
    borderRadius: BorderRadius.circular(16),
    child: Padding(
      padding: EdgeInsets.symmetric(horizontal: 14.w),
      child: Column(children: children),
    ),
  );
}

class _ShopHeading extends StatelessWidget {
  const _ShopHeading({required this.children, this.padding = 12});

  final List<Widget> children;
  final double padding;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: const BoxDecoration(
      border: Border(bottom: BorderSide(color: AppColors.borderHairline)),
    ),
    child: Padding(
      padding: EdgeInsets.symmetric(vertical: padding.w),
      child: Row(children: children),
    ),
  );
}

class _AmountRow extends StatelessWidget {
  const _AmountRow(this.label, this.amount);

  final String label;
  final String amount;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(
        child: Text(
          label,
          style: TextStyle(color: AppColors.faint, fontSize: 12.sp),
        ),
      ),
      SizedBox(width: 6.w),
      Text(
        amount,
        style: TextStyle(fontSize: 12.sp),
        textDirection: TextDirection.ltr,
      ),
    ],
  );
}

class _ShopLine extends StatelessWidget {
  const _ShopLine({
    required this.line,
    required this.unit,
    required this.note,
    required this.onNotes,
    required this.onTap,
  });

  final CheckoutLine line;
  final String unit;
  final CheckoutRemark? note;
  final VoidCallback? onNotes;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final item = line.item;
    final note = this.note;
    final photo = note?.photoIds.firstOrNull;
    return DecoratedBox(
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: Color(0xFFF5F5F7))),
      ),
      child: Padding(
        padding: EdgeInsets.symmetric(vertical: 12.w),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            CheckoutItemImage(url: item?.image, side: 84.w, radius: 12),
            SizedBox(width: 10.w),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 5.w,
                children: [
                  InkWell(
                    onTap: onTap,
                    child: Text(
                      line.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 12.5.sp, height: 1.35),
                    ),
                  ),
                  Text(
                    item?.spec ?? line.sku,
                    style: TextStyle(fontSize: 11.5.sp, color: AppColors.faint),
                  ),
                  Material(
                    color: const Color(0xFFF3F3F5),
                    borderRadius: BorderRadius.circular(8),
                    child: InkWell(
                      onTap: onNotes,
                      borderRadius: BorderRadius.circular(8),
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(minHeight: 26),
                        child: Padding(
                          padding: EdgeInsets.symmetric(
                            horizontal: 8.w,
                            vertical: 3,
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            spacing: 5.w,
                            children: [
                              SvgPicture.string(
                                checkoutNoteSvg,
                                width: 14.w,
                                height: 14.w,
                              ),
                              Flexible(
                                child: Text(
                                  'Product Notes'.tr(),
                                  style: TextStyle(
                                    fontSize: 11.5.sp,
                                    color: const Color(0xFF666666),
                                  ),
                                ),
                              ),
                              if (note != null && note.text.isNotEmpty)
                                Flexible(
                                  child: ConstrainedBox(
                                    constraints: BoxConstraints(maxWidth: 80.w),
                                    child: Text(
                                      note.text,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 11.5.sp,
                                        color: AppColors.faint,
                                      ),
                                    ),
                                  ),
                                ),
                              if (photo != null)
                                CheckoutPhoto(id: photo, side: 18.w, radius: 5),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                  Padding(
                    padding: EdgeInsets.only(top: 2.w),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            unit,
                            style: _priceStyle(),
                            textDirection: TextDirection.ltr,
                          ),
                        ),
                        Text(
                          'x ${line.quantity}',
                          textDirection: TextDirection.ltr,
                          style: TextStyle(
                            fontSize: 12.sp,
                            fontWeight: FontWeight.w500,
                            color: AppColors.inkSoft,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class CheckoutSkeleton extends StatelessWidget {
  const CheckoutSkeleton({super.key});

  @override
  Widget build(BuildContext context) => Semantics(
    label: 'Loading order'.tr(),
    liveRegion: true,
    child: ListView(
      padding: EdgeInsetsDirectional.fromSTEB(12.w, 12.w, 12.w, 16.w),
      physics: const NeverScrollableScrollPhysics(),
      children: [
        _ShopSurface(
          children: [
            _ShopHeading(
              padding: 14,
              children: [
                SkeletonBox(width: 18, height: 18.w, radius: 5),
                SizedBox(width: 8.w),
                const SkeletonBox(width: 128, height: 14, radius: 4),
              ],
            ),
            Padding(
              padding: EdgeInsets.only(top: 12.w, bottom: 14.w),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SkeletonBox(width: 84, height: 84.w, radius: 12),
                  SizedBox(width: 10.w),
                  Expanded(
                    child: Padding(
                      padding: EdgeInsets.only(top: 4.w),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        spacing: 10.w,
                        children: [
                          const SizedBox(
                            width: double.infinity,
                            child: SkeletonBox(height: 12, radius: 4),
                          ),
                          for (final width in [0.66, 0.40])
                            FractionallySizedBox(
                              widthFactor: width,
                              child: const SkeletonBox(height: 12, radius: 4),
                            ),
                        ],
                      ),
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
