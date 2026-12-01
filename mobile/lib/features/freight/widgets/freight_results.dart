import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/scale.dart';
import '../../../gen/shipping_estimates/models/estimate_quotes_item.dart';
import '../../../shared/widgets/skeleton_box.dart';
import '../data/freight_logic.dart';
import 'freight_icons.dart';

const _heading = Color(0xFF111827);

/// "Available Lines · n" with the price sort toggle, the quote cards and the
/// server's disclaimer under them.
class FreightResults extends StatelessWidget {
  const FreightResults({
    super.key,
    required this.quotes,
    required this.disclaimer,
    required this.ascending,
    required this.onToggleSort,
    required this.priceLabel,
    required this.onOpen,
  });

  /// In server order; sorted here by `priceUsdFen`.
  final List<EstimateQuotesItem> quotes;
  final String disclaimer;
  final bool ascending;
  final VoidCallback onToggleSort;
  final String Function(int usdFen) priceLabel;
  final ValueChanged<EstimateQuotesItem> onOpen;

  @override
  Widget build(BuildContext context) {
    final lowest = lowestPriceUsdFen(quotes);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 10.w,
      children: [
        Padding(
          padding: EdgeInsets.fromLTRB(2.w, 4.w, 2.w, 0),
          child: Row(
            spacing: 8.w,
            children: [
              Expanded(
                child: Semantics(
                  header: true,
                  child: Text.rich(
                    TextSpan(
                      children: [
                        TextSpan(text: 'Available Lines'.tr()),
                        TextSpan(
                          text: ' · ${quotes.length}',
                          style: const TextStyle(
                            fontWeight: FontWeight.w500,
                            color: AppColors.subtle,
                          ),
                        ),
                      ],
                    ),
                    style: TextStyle(
                      fontSize: 15.sp,
                      fontWeight: FontWeight.w700,
                      color: _heading,
                    ),
                  ),
                ),
              ),
              _SortButton(ascending: ascending, onTap: onToggleSort),
            ],
          ),
        ),
        for (final quote in sortQuotesByPrice(quotes, ascending: ascending))
          _QuoteCard(
            quote: quote,
            lowest: quote.priceUsdFen == lowest,
            price: priceLabel(quote.priceUsdFen),
            onOpen: () => onOpen(quote),
          ),
        Padding(
          padding: EdgeInsets.fromLTRB(2.w, 2.w, 2.w, 0),
          child: Text(
            disclaimer,
            style: TextStyle(
              fontSize: 11.5.sp,
              height: 1.6,
              color: AppColors.subtle,
            ),
          ),
        ),
      ],
    );
  }
}

class _SortButton extends StatelessWidget {
  const _SortButton({required this.ascending, required this.onTap});

  final bool ascending;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final label = ascending
        ? 'Price: Low to High'.tr()
        : 'Price: High to Low'.tr();
    return Semantics(
      button: true,
      label: '${'Sort by Price'.tr()}, $label',
      excludeSemantics: true,
      onTap: onTap,
      child: Material(
        color: AppColors.background,
        shape: const StadiumBorder(side: BorderSide(color: AppColors.divider)),
        child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: onTap,
          child: Container(
            constraints: const BoxConstraints(minHeight: 32),
            padding: EdgeInsets.symmetric(horizontal: 12.w),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              spacing: 6.w,
              children: [
                SvgPicture.string(freightSortIcon, width: 14.w, height: 14.w),
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 12.sp,
                    fontWeight: FontWeight.w500,
                    color: AppColors.captionStrong,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Badge extends StatelessWidget {
  const _Badge({
    required this.text,
    required this.background,
    required this.color,
  });

  final String text;
  final Color background;
  final Color color;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: background,
      borderRadius: BorderRadius.circular(4),
    ),
    child: Padding(
      padding: EdgeInsets.symmetric(horizontal: 6.w, vertical: 2.w),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 11.sp,
          fontWeight: FontWeight.w600,
          color: color,
        ),
      ),
    ),
  );
}

class _QuoteCard extends StatelessWidget {
  const _QuoteCard({
    required this.quote,
    required this.lowest,
    required this.price,
    required this.onOpen,
  });

  final EstimateQuotesItem quote;
  final bool lowest;
  final String price;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final eta = quote.eta?.trim() ?? '';
    final note = quote.note?.trim() ?? '';
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: lowest ? const Color(0xFFFFD6D2) : Colors.transparent,
          width: 1.5,
        ),
      ),
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 14.w),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 10.w,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 12.w,
              children: [
                Container(
                  width: 40.w,
                  height: 40.w,
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFE9DB),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  alignment: Alignment.center,
                  child: ExcludeSemantics(
                    child: SvgPicture.string(
                      freightPlaneIcon,
                      width: 22.w,
                      height: 22.w,
                    ),
                  ),
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Wrap(
                        spacing: 6.w,
                        runSpacing: 4.w,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Text(
                            quote.name,
                            style: TextStyle(
                              fontSize: 14.sp,
                              fontWeight: FontWeight.w600,
                              color: _heading,
                            ),
                          ),
                          if (lowest)
                            _Badge(
                              text: 'Lowest price'.tr(),
                              background: const Color(0xFFECFDF3),
                              color: const Color(0xFF067647),
                            ),
                          if (quote.partial)
                            _Badge(
                              text: 'Partial'.tr(),
                              background: const Color(0xFFFFF7EC),
                              color: const Color(0xFFB54708),
                            ),
                        ],
                      ),
                      if (eta.isNotEmpty) ...[
                        SizedBox(height: 4.w),
                        Row(
                          spacing: 5.w,
                          children: [
                            ExcludeSemantics(
                              child: SvgPicture.string(
                                freightClockIcon,
                                width: 13.w,
                                height: 13.w,
                              ),
                            ),
                            Expanded(
                              child: Text(
                                eta,
                                style: TextStyle(
                                  fontSize: 12.sp,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      price,
                      style: TextStyle(
                        fontSize: 17.sp,
                        fontWeight: FontWeight.w700,
                        color: AppColors.primary,
                      ),
                    ),
                    Text(
                      'Ref. {price}'.tr(
                        namedArgs: {
                          'price': formatReferencePrice(quote.referencePrice),
                        },
                      ),
                      style: TextStyle(
                        fontSize: 11.sp,
                        color: AppColors.subtle,
                      ),
                    ),
                  ],
                ),
              ],
            ),
            if (note.isNotEmpty)
              DecoratedBox(
                decoration: BoxDecoration(
                  color: AppColors.pageBackground,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Padding(
                  padding: EdgeInsets.symmetric(
                    horizontal: 10.w,
                    vertical: 8.w,
                  ),
                  child: Text(
                    note,
                    style: TextStyle(
                      fontSize: 12.sp,
                      height: 1.5,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ),
              ),
            DecoratedBox(
              decoration: const BoxDecoration(
                border: Border(
                  top: BorderSide(color: AppColors.borderHairline),
                ),
              ),
              child: Align(
                alignment: AlignmentDirectional.centerEnd,
                child: Semantics(
                  button: true,
                  label: '${'Details'.tr()}: ${quote.name}',
                  excludeSemantics: true,
                  onTap: onOpen,
                  child: InkWell(
                    onTap: onOpen,
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(minHeight: 42),
                      child: Center(
                        widthFactor: 1,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          spacing: 2.w,
                          children: [
                            Text(
                              'Details'.tr(),
                              style: TextStyle(
                                fontSize: 13.sp,
                                fontWeight: FontWeight.w600,
                                color: AppColors.primary,
                              ),
                            ),
                            SvgPicture.string(
                              freightChevronRightIcon,
                              width: 14.w,
                              height: 14.w,
                              matchTextDirection: true,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The searching skeleton (canvas `loading`).
class FreightResultsSkeleton extends StatelessWidget {
  const FreightResultsSkeleton({super.key});

  @override
  Widget build(BuildContext context) => Semantics(
    container: true,
    label: 'Searching'.tr(),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 10.w,
      children: [
        Padding(
          padding: EdgeInsets.fromLTRB(2.w, 4.w, 2.w, 0),
          child: Align(
            alignment: AlignmentDirectional.centerStart,
            child: const SkeletonBox(width: 150, height: 18, radius: 8),
          ),
        ),
        for (var i = 0; i < 3; i++)
          DecoratedBox(
            decoration: BoxDecoration(
              color: AppColors.background,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 14.w),
              child: Row(
                spacing: 12.w,
                children: [
                  SkeletonBox(width: 40, height: 40, radius: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      spacing: 8.w,
                      children: const [
                        FractionallySizedBox(
                          widthFactor: 0.7,
                          child: SkeletonBox(height: 14),
                        ),
                        FractionallySizedBox(
                          widthFactor: 0.45,
                          child: SkeletonBox(height: 11),
                        ),
                      ],
                    ),
                  ),
                  const SkeletonBox(width: 70, height: 18),
                ],
              ),
            ),
          ),
      ],
    ),
  );
}

/// "No shipping routes available" (canvas `empty`).
class FreightEmpty extends StatelessWidget {
  const FreightEmpty({super.key});

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: AppColors.background,
      borderRadius: BorderRadius.circular(16),
    ),
    child: Padding(
      padding: EdgeInsets.symmetric(horizontal: 20.w, vertical: 28.w),
      child: Column(
        spacing: 10.w,
        children: [
          Container(
            width: 56.w,
            height: 56.w,
            decoration: const BoxDecoration(
              color: AppColors.pageBackground,
              shape: BoxShape.circle,
            ),
            alignment: Alignment.center,
            child: ExcludeSemantics(
              child: SvgPicture.string(
                freightBoxIcon,
                width: 26.w,
                height: 26.w,
              ),
            ),
          ),
          Text(
            'No shipping routes available'.tr(),
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 14.sp,
              fontWeight: FontWeight.w600,
              color: _heading,
            ),
          ),
          Text(
            'Try another product type or destination, or contact us for a quote.'
                .tr(),
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 12.5.sp,
              height: 1.5,
              color: AppColors.muted,
            ),
          ),
        ],
      ),
    ),
  );
}

/// The failure card: a message and "Try again" (canvas `error`).
class FreightFailure extends StatelessWidget {
  const FreightFailure({
    super.key,
    required this.message,
    required this.onRetry,
  });

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => Semantics(
    liveRegion: true,
    container: true,
    child: DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 20.w),
        child: Column(
          spacing: 12.w,
          children: [
            Text(
              message,
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 13.5.sp, color: AppColors.muted),
            ),
            Semantics(
              button: true,
              label: 'Try again'.tr(),
              excludeSemantics: true,
              onTap: onRetry,
              child: Material(
                color: AppColors.background,
                shape: const StadiumBorder(
                  side: BorderSide(color: AppColors.divider),
                ),
                child: InkWell(
                  customBorder: const StadiumBorder(),
                  onTap: onRetry,
                  child: Container(
                    constraints: const BoxConstraints(minHeight: 36),
                    padding: EdgeInsets.symmetric(horizontal: 18.w),
                    alignment: Alignment.center,
                    child: Text(
                      'Try again'.tr(),
                      style: TextStyle(
                        fontSize: 13.sp,
                        fontWeight: FontWeight.w600,
                        color: AppColors.ink,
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
