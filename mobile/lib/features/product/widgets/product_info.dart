import 'dart:math' as math;

import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter/material.dart';

import '../../../core/currency/exchange_rates.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/scale.dart';
import '../../../shared/widgets/platform_logo.dart';
import '../data/product_detail.dart';
import '../data/product_price.dart';
import '../data/product_repository.dart';
import 'product_icons.dart';

/// Title, price, the purchase / shipping card and the shop row (canvas
/// ProductDetail2, below the thumbnails).
class ProductInfo extends StatelessWidget {
  const ProductInfo({
    super.key,
    required this.product,
    required this.rate,
    required this.quote,
    required this.quoteLoading,
    required this.warehouseName,
    required this.onEstimate,
    required this.onOpenShop,
  });

  final ProductDetail product;
  final CurrencyRate? rate;

  /// Display-only freight preview; null when unavailable.
  final ProductQuote? quote;
  final bool quoteLoading;
  final String warehouseName;
  final VoidCallback onEstimate;

  /// Null when the shop row is not tappable (Taobao, or no shop id).
  final VoidCallback? onOpenShop;

  @override
  Widget build(BuildContext context) {
    final price = product.displayPriceCnyCents;
    return Padding(
      padding: EdgeInsetsDirectional.fromSTEB(16.w, 16.w, 16.w, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            product.title,
            style: TextStyle(
              fontSize: 15.sp,
              height: 1.4,
              fontWeight: FontWeight.w700,
              color: AppColors.inkSoft,
            ),
          ),
          SizedBox(height: 10.w),
          _Price(cents: price, rate: rate),
          SizedBox(height: 10.w),
          _ShippingCard(
            quote: quote,
            loading: quoteLoading,
            warehouseName: warehouseName,
            onEstimate: onEstimate,
          ),
          SizedBox(height: 10.w),
          _ShopRow(product: product, onTap: onOpenShop),
        ],
      ),
    );
  }
}

class _Price extends StatelessWidget {
  const _Price({required this.cents, required this.rate});

  final int? cents;
  final CurrencyRate? rate;

  @override
  Widget build(BuildContext context) {
    if (cents == null) {
      return Text(
        '-',
        style: TextStyle(
          fontSize: 24.sp,
          fontWeight: FontWeight.w700,
          color: AppColors.primary,
        ),
      );
    }
    final price = ProductPriceText.of(cents!, rate);
    return Directionality(
      textDirection: TextDirection.ltr,
      child: Align(
        alignment: AlignmentDirectional.centerStart,
        child: Text.rich(
          TextSpan(
            children: [
              if (price.prefix != null)
                TextSpan(
                  text: '${price.prefix} ',
                  style: TextStyle(fontSize: 15.sp),
                ),
              TextSpan(
                text: price.amount,
                style: TextStyle(fontSize: 24.sp),
              ),
            ],
          ),
          style: const TextStyle(
            fontWeight: FontWeight.w700,
            color: AppColors.primary,
          ),
        ),
      ),
    );
  }
}

class _ShippingCard extends StatelessWidget {
  const _ShippingCard({
    required this.quote,
    required this.loading,
    required this.warehouseName,
    required this.onEstimate,
  });

  final ProductQuote? quote;
  final bool loading;
  final String warehouseName;
  final VoidCallback onEstimate;

  @override
  Widget build(BuildContext context) {
    const freightLineHeight = 1.2;
    final base = TextStyle(fontSize: 12.sp, color: AppColors.inkSoft);
    final bold = base.copyWith(fontWeight: FontWeight.w600);
    final chevrons = svgIcon(
      doubleChevronSvg,
      size: 14.w,
      matchTextDirection: true,
    );
    final freight = quote == null
        ? '—'
        : formatCnyPlain(quote!.shippingCnyCents);
    final freightTextSize = MediaQuery.textScalerOf(context).scale(12.sp);
    return Container(
      padding: EdgeInsets.all(12.w),
      decoration: BoxDecoration(
        color: AppColors.refreshHeader,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              _Tile(color: const Color(0xFFFFF4E5), icon: purchaseHoursSvg),
              SizedBox(width: 10.w),
              Expanded(
                child: Text(
                  'After payment, our team will purchase for you 09:00–18:00 (UTC+8)'
                      .tr(),
                  style: base.copyWith(height: 1.45),
                ),
              ),
            ],
          ),
          SizedBox(height: 12.w),
          const Divider(height: 1, thickness: 1, color: Color(0xFFEFEFF1)),
          SizedBox(height: 12.w),
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SizedBox(
                  width: 34.w,
                  child: Column(
                    children: [
                      _Tile(
                        color: const Color(0xFFFFF1EF),
                        icon: domesticTruckSvg,
                        badge: '1',
                        badgeColor: AppColors.primary,
                      ),
                      Expanded(
                        child: Container(
                          constraints: const BoxConstraints(minHeight: 14),
                          margin: EdgeInsets.symmetric(vertical: 4.w),
                          child: CustomPaint(painter: _DashedLine()),
                        ),
                      ),
                      _Tile(
                        color: const Color(0xFFFFF4E5),
                        icon: internationalSvg,
                        badge: '2',
                        badgeColor: AppColors.orange,
                      ),
                    ],
                  ),
                ),
                SizedBox(width: 10.w),
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      ConstrainedBox(
                        constraints: BoxConstraints(minHeight: 34.w),
                        child: Wrap(
                          crossAxisAlignment: WrapCrossAlignment.center,
                          spacing: 6.w,
                          runSpacing: 4.w,
                          children: [
                            Text('Seller'.tr(), style: bold),
                            chevrons,
                            Text('Shipping'.tr(), style: base),
                            Container(
                              key: const Key('product-freight-chip'),
                              // Reserve the same space before the amount is known
                              // so the shipping row wraps the same way.
                              // A minimum: long amounts widen the chip rather
                              // than shrink.
                              constraints: BoxConstraints(
                                minWidth: 18.w + 3.5 * freightTextSize,
                              ),
                              height: math.max(
                                20.w,
                                freightLineHeight * freightTextSize + 4.w,
                              ),
                              padding: EdgeInsets.symmetric(horizontal: 8.w),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(6),
                                border: Border.all(
                                  color: const Color(0xFFE6E8EB),
                                ),
                              ),
                              // widthFactor 1: an `alignment` would stretch the chip across
                              // the Wrap's full width.
                              child: Center(
                                widthFactor: 1,
                                child: loading
                                    ? SizedBox.square(
                                        dimension: 10.w,
                                        child: const CircularProgressIndicator(
                                          strokeWidth: 1.5,
                                        ),
                                      )
                                    : Text(
                                        freight,
                                        textDirection: TextDirection.ltr,
                                        style: bold.copyWith(
                                          height: freightLineHeight,
                                        ),
                                      ),
                              ),
                            ),
                            Text('(CNY) ${'and up,'.tr()}', style: base),
                          ],
                        ),
                      ),
                      SizedBox(height: 16.w),
                      ConstrainedBox(
                        constraints: BoxConstraints(minHeight: 34.w),
                        child: Wrap(
                          crossAxisAlignment: WrapCrossAlignment.center,
                          spacing: 6.w,
                          runSpacing: 4.w,
                          children: [
                            if (warehouseName.isNotEmpty)
                              Text(warehouseName, style: bold),
                            chevrons,
                            Text('Your Address,'.tr(), style: base),
                            GestureDetector(
                              onTap: onEstimate,
                              child: Text(
                                'Estimate international shipping fee'.tr(),
                                style: bold.copyWith(color: AppColors.primary),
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
        ],
      ),
    );
  }
}

class _Tile extends StatelessWidget {
  const _Tile({
    required this.color,
    required this.icon,
    this.badge,
    this.badgeColor,
  });

  final Color color;
  final String icon;
  final String? badge;
  final Color? badgeColor;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 34.w,
      height: 34.w,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Container(
            width: 34.w,
            height: 34.w,
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(11),
            ),
            alignment: Alignment.center,
            child: svgIcon(icon, size: 24.w),
          ),
          if (badge != null)
            PositionedDirectional(
              top: -5,
              start: -5,
              child: Container(
                width: 16.w,
                height: 16.w,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: badgeColor,
                  border: Border.all(color: AppColors.refreshHeader, width: 2),
                ),
                alignment: Alignment.center,
                child: Text(
                  badge!,
                  style: TextStyle(
                    fontSize: 9.sp,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                    height: 1,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _DashedLine extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color(0xFFE0C4BF)
      ..strokeWidth = 1.5;
    final x = size.width / 2;
    for (var y = 0.0; y < size.height; y += 5) {
      canvas.drawLine(
        Offset(x, y),
        Offset(x, (y + 3).clamp(0, size.height)),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(_DashedLine oldDelegate) => false;
}

class _ShopRow extends StatelessWidget {
  const _ShopRow({required this.product, required this.onTap});

  final ProductDetail product;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final row = Container(
      height: 44,
      padding: EdgeInsets.symmetric(horizontal: 10.w),
      decoration: BoxDecoration(
        color: AppColors.refreshHeader,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        children: [
          PlatformLogo(platform: product.channel, size: 24, radius: 4),
          SizedBox(width: 8.w),
          Expanded(
            child: Text(
              product.shop.name ?? '',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 14.sp,
                fontWeight: FontWeight.w700,
                color: AppColors.inkSoft,
              ),
            ),
          ),
          if (onTap != null)
            svgIcon(chevronRightSvg, size: 16.w, matchTextDirection: true),
        ],
      ),
    );
    if (onTap == null) return row;
    return Semantics(
      button: true,
      label: product.shop.name,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: row,
      ),
    );
  }
}
