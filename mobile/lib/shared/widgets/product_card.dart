import 'package:flutter/material.dart';

import '../../core/currency/display_price.dart';
import '../../core/currency/exchange_rates.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/scale.dart';
import 'app_network_image.dart';
import 'platform_logo.dart';

/// A product tile of the two-column grids (search results, shop products):
/// square image (radius 14), the title (2 lines max, with the platform logo
/// inline when [platform] is given) and the price in the display currency.
class ProductCard extends StatelessWidget {
  const ProductCard({
    super.key,
    required this.title,
    required this.imageUrl,
    required this.priceCnyCents,
    required this.rate,
    required this.onTap,
    this.platform,
  });

  final String title;
  final String? imageUrl;

  /// CNY reference price in fen; no price line when null.
  final int? priceCnyCents;

  /// Display currency; null until the exchange rates have loaded.
  final CurrencyRate? rate;
  final VoidCallback onTap;

  /// Marketplace of the logo shown before the title; null hides the logo.
  final String? platform;

  @override
  Widget build(BuildContext context) {
    final price = priceCnyCents;
    final platform = this.platform;
    return Semantics(
      button: true,
      label: title,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AspectRatio(
              aspectRatio: 1,
              child: AppNetworkImage(url: imageUrl, radius: 14),
            ),
            SizedBox(height: 8.w),
            Text.rich(
              TextSpan(
                children: [
                  if (platform != null)
                    WidgetSpan(
                      alignment: PlaceholderAlignment.middle,
                      child: Padding(
                        padding: EdgeInsetsDirectional.only(end: 4.w),
                        child: PlatformLogo(
                          platform: platform,
                          size: 15,
                          radius: 3,
                        ),
                      ),
                    ),
                  TextSpan(text: title),
                ],
              ),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 12.sp,
                height: 17 / 12,
                color: AppColors.ink,
              ),
            ),
            if (price != null) ...[
              SizedBox(height: 4.w),
              Directionality(
                textDirection: TextDirection.ltr,
                child: Text(
                  formatCnyReferencePrice(price, rate),
                  style: TextStyle(
                    fontSize: 15.sp,
                    fontWeight: FontWeight.w700,
                    color: AppColors.primary,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
