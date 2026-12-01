import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../../core/currency/display_price.dart';
import '../../../core/currency/exchange_rates.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/scale.dart';
import '../../../shared/widgets/app_button_size.dart';
import '../../../shared/widgets/secondary_button.dart';
import '../../../shared/widgets/skeleton_box.dart';
import '../../payment/widgets/cashier_controls.dart';
import '../../payment/widgets/payment_icons.dart';
import '../data/shipment_format.dart';

const _shipmentRed = Color(0xFFCF1322);

/// An amount in the checkout's own currency; CNY is shown in the display
/// currency like the website's `priceConvert` (display only).
String shipmentAmountLabel(int minor, String currency, CurrencyRate? rate) =>
    currency == 'CNY'
    ? formatCnyReferencePrice(minor, rate)
    : formatShipmentAmount(minor, currency);

/// The amount card of Pay shipping: the due amount, the order numbers and the
/// order amount.
class ShipmentAmountCard extends ConsumerWidget {
  const ShipmentAmountCard({
    super.key,
    required this.totalFen,
    required this.currency,
    required this.orderNumber,
  });

  final int totalFen;
  final String currency;
  final String orderNumber;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final amount = shipmentAmountLabel(
      totalFen,
      currency,
      ref.watch(displayCurrencyProvider),
    );
    Widget row(String label, Widget value) => Padding(
      padding: EdgeInsets.symmetric(vertical: 8.w),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 8.w,
        children: [
          Text(
            label,
            style: TextStyle(fontSize: 13.sp, color: const Color(0xFF666666)),
          ),
          Expanded(child: value),
        ],
      ),
    );
    TextStyle valueStyle() => TextStyle(
      fontSize: 13.sp,
      fontWeight: FontWeight.w600,
      color: const Color(0xFF1A1A1A),
    );
    return Container(
      padding: EdgeInsets.all(12.w),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(10),
        boxShadow: const [BoxShadow(color: Color(0x0F000000), blurRadius: 14)],
      ),
      child: Column(
        children: [
          Container(
            width: double.infinity,
            padding: EdgeInsets.symmetric(vertical: 12.w),
            decoration: const BoxDecoration(
              border: Border(bottom: BorderSide(color: Color(0xFFF3F4F6))),
            ),
            child: Text(
              amount,
              textAlign: TextAlign.center,
              textDirection: TextDirection.ltr,
              style: TextStyle(
                fontSize: 24.sp,
                fontWeight: FontWeight.w700,
                color: _shipmentRed,
              ),
            ),
          ),
          row(
            'Order Number:'.tr(),
            Text(orderNumber, textAlign: TextAlign.end, style: valueStyle()),
          ),
          row(
            'Order Amount:'.tr(),
            Text(
              amount,
              textAlign: TextAlign.end,
              textDirection: TextDirection.ltr,
              style: valueStyle(),
            ),
          ),
        ],
      ),
    );
  }
}

class ShipmentMethodHeading extends StatelessWidget {
  const ShipmentMethodHeading(this.label, {super.key});

  final String label;

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.only(bottom: 10.w),
    child: Text(
      label,
      style: TextStyle(
        fontSize: 15.sp,
        fontWeight: FontWeight.w700,
        color: AppColors.text,
      ),
    ),
  );
}

/// A selectable payment method row (canvas `role=radio`).
class ShipmentMethodCard extends StatelessWidget {
  const ShipmentMethodCard({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
    required this.logo,
    required this.children,
    this.logoColor = AppColors.background,
    this.trailing,
  });

  final String label;
  final bool selected;
  final VoidCallback? onTap;
  final Widget logo;
  final Color logoColor;
  final Widget? trailing;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Semantics(
    label: label,
    checked: selected,
    inMutuallyExclusiveGroup: true,
    child: Material(
      color: selected ? AppColors.background : const Color(0xFFFAFAFA),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(
          color: selected ? AppColors.primary : Colors.transparent,
          width: 1.5,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 74),
          child: Padding(
            padding: EdgeInsets.all(12.w),
            child: Row(
              spacing: 12.w,
              children: [
                Container(
                  width: 44.w,
                  height: 44.w,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: logoColor,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: logo,
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: 2.w,
                    children: children,
                  ),
                ),
                ?trailing,
                Container(
                  width: 20.w,
                  height: 20.w,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: selected ? AppColors.primary : AppColors.background,
                    border: selected
                        ? null
                        : Border.all(color: const Color(0xFFC4C8CE), width: 2),
                  ),
                  child: selected
                      ? SvgPicture.string(
                          paymentCheckSvg,
                          width: 12.w,
                          height: 12.w,
                        )
                      : null,
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

/// Pay shipping's methods: wallet balance (with Top Up) and, when enabled,
/// Stripe.
class ShipmentMethods extends ConsumerWidget {
  const ShipmentMethods({
    super.key,
    required this.balanceFen,
    required this.currency,
    required this.shortfallFen,
    required this.stripeEnabled,
    required this.method,
    required this.onSelect,
    required this.onTopUp,
    required this.header,
  });

  final int balanceFen;
  final String currency;
  final int shortfallFen;
  final bool stripeEnabled;
  final PurchasePayMethod? method;
  final ValueChanged<PurchasePayMethod>? onSelect;
  final VoidCallback? onTopUp;
  final Widget header;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final select = onSelect;
    final display = currency == 'CNY'
        ? ref.watch(displayCurrencyProvider)
        : null;
    return ListView(
      padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 18.w),
      children: [
        header,
        SizedBox(height: 22.w),
        ShipmentMethodHeading('Pay with Balance'.tr()),
        ShipmentMethodCard(
          label: 'Pay with Balance'.tr(),
          selected: method == PurchasePayMethod.balance,
          onTap: select == null
              ? null
              : () => select(PurchasePayMethod.balance),
          logo: Image.asset(
            'assets/payment/balance.png',
            width: 36.w,
            height: 36.w,
          ),
          trailing: OutlinedButton(
            onPressed: onTopUp,
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.text,
              backgroundColor: AppColors.background,
              minimumSize: const Size(0, 32),
              side: const BorderSide(color: AppColors.divider),
              padding: EdgeInsets.symmetric(horizontal: 14.w),
              shape: const StadiumBorder(),
              textStyle: TextStyle(
                fontSize: 12.5.sp,
                fontWeight: FontWeight.w600,
              ),
            ),
            child: Text('Top Up'.tr()),
          ),
          children: [
            Text(
              'Balance {amount}'.tr(
                namedArgs: {
                  'amount': formatShipmentAmount(balanceFen, currency),
                },
              ),
              textDirection: TextDirection.ltr,
              style: TextStyle(
                fontSize: 15.sp,
                fontWeight: FontWeight.w600,
                color: AppColors.captionStrong,
              ),
            ),
            if (display != null && display.code != currency)
              Text(
                '≈ ${formatShipmentAmount(display.fromCnyCents(balanceFen), display.code)}',
                textDirection: TextDirection.ltr,
                style: TextStyle(fontSize: 11.sp, color: AppColors.textMuted),
              ),
            if (shortfallFen > 0)
              Text(
                'Insufficient wallet balance'.tr(
                  namedArgs: {
                    'amount': formatShipmentAmount(shortfallFen, currency),
                  },
                ),
                style: TextStyle(fontSize: 11.5.sp, color: _shipmentRed),
              ),
          ],
        ),
        if (stripeEnabled) ...[
          SizedBox(height: 22.w),
          ShipmentMethodHeading('Online Payment'.tr()),
          ShipmentMethodCard(
            label: 'Stripe',
            selected: method == PurchasePayMethod.stripe,
            onTap: select == null
                ? null
                : () => select(PurchasePayMethod.stripe),
            logoColor: const Color(0xFF635BFF),
            logo: SvgPicture.string(
              stripePaymentSvg,
              width: 22.w,
              height: 22.w,
            ),
            children: [
              Text(
                'Stripe',
                style: TextStyle(
                  fontSize: 14.sp,
                  fontWeight: FontWeight.w700,
                  color: AppColors.text,
                ),
              ),
            ],
          ),
        ],
      ],
    );
  }
}

/// The footer with only Confirm Payment (canvas: no fee lines).
class ShipmentPayFooter extends StatelessWidget {
  const ShipmentPayFooter({
    super.key,
    required this.busy,
    required this.onConfirm,
  });

  final bool busy;
  final VoidCallback? onConfirm;

  @override
  Widget build(BuildContext context) => _FooterSurface(
    child: Semantics(
      button: true,
      enabled: !busy && onConfirm != null,
      label: 'Confirm Payment'.tr(),
      onTap: busy ? null : onConfirm,
      excludeSemantics: true,
      child: FilledButton(
        onPressed: busy ? null : onConfirm,
        style: FilledButton.styleFrom(
          minimumSize: const Size.fromHeight(48),
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          backgroundColor: AppColors.primary,
          foregroundColor: AppColors.onPrimary,
          disabledBackgroundColor: AppColors.primaryDisabled,
          disabledForegroundColor: AppColors.onPrimary,
          textStyle: TextStyle(fontSize: 15.sp, fontWeight: FontWeight.w700),
        ),
        child: busy
            ? SizedBox.square(
                dimension: 20.w,
                child: const CircularProgressIndicator(
                  color: AppColors.onPrimary,
                  strokeWidth: 2,
                ),
              )
            : Text('Confirm Payment'.tr()),
      ),
    ),
  );
}

class _FooterSurface extends StatelessWidget {
  const _FooterSurface({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: const BoxDecoration(
      color: AppColors.background,
      border: Border(top: BorderSide(color: AppColors.divider)),
      boxShadow: [
        BoxShadow(
          color: Color(0x12000000),
          blurRadius: 16,
          offset: Offset(0, -4),
        ),
      ],
    ),
    child: SafeArea(
      top: false,
      minimum: const EdgeInsets.only(bottom: 28),
      child: Padding(
        padding: EdgeInsets.fromLTRB(16.w, 16.w, 16.w, 0),
        child: child,
      ),
    ),
  );
}

/// Placeholder of [ShipmentAmountCard] for the loading [PaymentSkeleton].
class ShipmentAmountCardSkeleton extends StatelessWidget {
  const ShipmentAmountCardSkeleton({super.key});

  @override
  Widget build(BuildContext context) => Container(
    padding: EdgeInsets.all(12.w),
    decoration: BoxDecoration(
      color: AppColors.background,
      borderRadius: BorderRadius.circular(10),
    ),
    child: const Column(
      spacing: 14,
      children: [
        SkeletonBox(width: 160, height: 32, radius: 8),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            SkeletonBox(width: 110, height: 14, radius: 7),
            SkeletonBox(width: 140, height: 14, radius: 7),
          ],
        ),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            SkeletonBox(width: 100, height: 14, radius: 7),
            SkeletonBox(width: 90, height: 14, radius: 7),
          ],
        ),
      ],
    ),
  );
}

/// A centred message with one or two actions (not found, paid, awaiting
/// confirmation).
class ShipmentPayMessage extends StatelessWidget {
  const ShipmentPayMessage({
    super.key,
    required this.message,
    this.action,
    this.onAction,
  });

  final String message;
  final String? action;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 48),
    child: Column(
      spacing: 12.w,
      children: [
        Text(
          message,
          textAlign: TextAlign.center,
          style: TextStyle(color: AppColors.muted, fontSize: 13.sp),
        ),
        if (action != null)
          SecondaryButton(
            label: action!,
            size: AppButtonSize.small,
            expand: false,
            onPressed: onAction,
          ),
      ],
    ),
  );
}
