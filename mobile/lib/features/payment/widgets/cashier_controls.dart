import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../../core/currency/exchange_rates.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/scale.dart';
import '../../me/data/me_summary.dart';
import '../data/purchase_payment_repository.dart';
import 'payment_icons.dart';

enum PurchasePayMethod { balance, stripe }

class CashierMethods extends ConsumerWidget {
  const CashierMethods({
    super.key,
    required this.wallet,
    required this.shortfall,
    required this.stripeEnabled,
    required this.method,
    required this.onSelect,
    required this.onTopUp,
  });

  final MeWallet wallet;
  final int shortfall;
  final bool stripeEnabled;
  final PurchasePayMethod? method;
  final ValueChanged<PurchasePayMethod>? onSelect;
  final VoidCallback? onTopUp;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selection = onSelect;
    final display = wallet.currency == 'CNY'
        ? ref.watch(displayCurrencyProvider)
        : null;
    final walletAmount = formatPaymentAmount(
      wallet.balanceMinor,
      wallet.currency,
    );
    return ListView(
      padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 18.w),
      children: [
        _MethodHeading('Pay with Balance'.tr()),
        _MethodCard(
          label: 'Pay with Balance'.tr(),
          selected: method == PurchasePayMethod.balance,
          onTap: selection == null
              ? null
              : () => selection(PurchasePayMethod.balance),
          logo: Image.asset(
            'assets/payment/balance.png',
            width: 36.w,
            height: 36.w,
          ),
          trailing: _TopUpButton(onTap: onTopUp),
          children: [
            Text(
              walletAmount,
              textDirection: TextDirection.ltr,
              style: TextStyle(
                fontSize: 15.sp,
                color: const Color(0xFF374151),
                fontWeight: FontWeight.w600,
              ),
            ),
            if (display != null && display.code != wallet.currency)
              Text(
                '≈ ${formatPaymentAmount(display.fromCnyCents(wallet.balanceMinor), display.code)}',
                textDirection: TextDirection.ltr,
                style: TextStyle(color: AppColors.textMuted, fontSize: 11.sp),
              ),
            if (shortfall > 0)
              Text(
                'Not enough to cover this order'.tr(),
                style: TextStyle(fontSize: 11.sp, color: AppColors.primary),
              ),
          ],
        ),
        if (stripeEnabled) ...[
          SizedBox(height: 22.w),
          _MethodHeading('Online Payment'.tr()),
          _MethodCard(
            label: 'Stripe',
            selected: method == PurchasePayMethod.stripe,
            onTap: selection == null
                ? null
                : () => selection(PurchasePayMethod.stripe),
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
                  color: AppColors.text,
                  fontWeight: FontWeight.w700,
                ),
              ),
              Text(
                'Card payment, opens a secure Stripe page'.tr(),
                style: TextStyle(fontSize: 11.sp, color: AppColors.subtle),
              ),
            ],
          ),
        ],
      ],
    );
  }
}

class _MethodHeading extends StatelessWidget {
  const _MethodHeading(this.label);

  final String label;

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.only(bottom: 10.w),
    child: Text(
      label,
      style: TextStyle(
        color: AppColors.text,
        fontSize: 15.sp,
        fontWeight: FontWeight.w700,
      ),
    ),
  );
}

class _MethodCard extends StatelessWidget {
  const _MethodCard({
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
      color: AppColors.background,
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

class _TopUpButton extends StatelessWidget {
  const _TopUpButton({required this.onTap});

  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => OutlinedButton(
    onPressed: onTap,
    style: OutlinedButton.styleFrom(
      foregroundColor: AppColors.text,
      backgroundColor: AppColors.background,
      minimumSize: const Size(0, 32),
      side: const BorderSide(color: AppColors.divider),
      padding: EdgeInsets.symmetric(horizontal: 14.w),
      textStyle: TextStyle(fontSize: 12.5.sp, fontWeight: FontWeight.w600),
    ),
    child: Text('Top Up'.tr()),
  );
}

class PaymentFooter extends StatelessWidget {
  const PaymentFooter({
    super.key,
    required this.bill,
    required this.selected,
    required this.busy,
    required this.onConfirm,
  });

  final PurchaseBill bill;
  final bool selected;
  final bool busy;
  final VoidCallback? onConfirm;

  @override
  Widget build(BuildContext context) {
    final due = formatPaymentAmount(bill.dueCents, bill.currency);
    // Same as the website: no fee field in the API.
    final fee = formatPaymentAmount(0, bill.currency);
    return _FooterSurface(
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 2.w,
          children: [
            Text.rich(
              TextSpan(
                children: [
                  TextSpan(
                    text: "${'Actual Payable:'.tr()}  ",
                    style: TextStyle(color: AppColors.faint, fontSize: 12.sp),
                  ),
                  TextSpan(
                    text: due,
                    style: TextStyle(
                      color: const Color(0xFFCF1322),
                      fontSize: 20.sp,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
            DefaultTextStyle(
              style: TextStyle(
                color: const Color(0xFF666666),
                fontSize: 11.5.sp,
              ),
              child: Wrap(
                spacing: 10.w,
                children: [
                  Text("${'Payable'.tr()} $due"),
                  Text("${'Transaction Fee'.tr()} $fee"),
                ],
              ),
            ),
          ],
        ),
        Semantics(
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
              backgroundColor: selected
                  ? AppColors.primary
                  : AppColors.primaryDisabled,
              foregroundColor: AppColors.onPrimary,
              disabledBackgroundColor: AppColors.primaryDisabled,
              disabledForegroundColor: AppColors.onPrimary,
              textStyle: TextStyle(
                fontSize: 15.sp,
                fontWeight: FontWeight.w700,
              ),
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
      ],
    );
  }
}

class _FooterSurface extends StatelessWidget {
  const _FooterSurface({required this.children});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: const BoxDecoration(
      color: AppColors.background,
      borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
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
        padding: EdgeInsetsDirectional.fromSTEB(16.w, 14.w, 16.w, 0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 12.w,
          children: children,
        ),
      ),
    ),
  );
}

class PaymentProcessing extends StatefulWidget {
  const PaymentProcessing({super.key});

  @override
  State<PaymentProcessing> createState() => _PaymentProcessingState();
}

class _PaymentProcessingState extends State<PaymentProcessing>
    with SingleTickerProviderStateMixin {
  late final _rotation = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _rotation.stop();
    } else if (!_rotation.isAnimating) {
      _rotation.repeat();
    }
  }

  @override
  void dispose() {
    _rotation.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Center(
    child: Semantics(
      liveRegion: true,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        spacing: 14.w,
        children: [
          RotationTransition(
            turns: _rotation,
            child: SvgPicture.string(
              paymentProgressSvg,
              width: 34.w,
              height: 34.w,
            ),
          ),
          Text(
            'Processing'.tr(),
            style: TextStyle(fontSize: 14.sp, color: const Color(0xFF4A4F57)),
          ),
          SizedBox(
            width: 240.w,
            child: Text(
              'Confirming your card payment. This usually takes a few seconds.'
                  .tr(),
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 11.5.sp,
                height: 1.5,
                color: const Color(0xFF9CA3AF),
              ),
            ),
          ),
        ],
      ),
    ),
  );
}
