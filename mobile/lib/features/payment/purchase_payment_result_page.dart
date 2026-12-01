import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../app/router.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/scale.dart';
import 'widgets/payment_icons.dart';

class PurchasePaymentResultPage extends ConsumerWidget {
  const PurchasePaymentResultPage({
    super.key,
    required this.orderId,
    required this.paid,
  });

  final String orderId;
  final bool paid;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    void home() => const HomeRoute().go(context);
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) home();
      },
      child: Scaffold(
        backgroundColor: AppColors.background,
        body: SafeArea(
          bottom: false,
          child: Column(
            children: [
              Padding(
                padding: EdgeInsetsDirectional.fromSTEB(8.w, 0, 8.w, 6.w),
                child: Align(
                  alignment: AlignmentDirectional.centerEnd,
                  child: IconButton(
                    tooltip: 'Close'.tr(),
                    onPressed: home,
                    constraints: const BoxConstraints.tightFor(
                      width: 44,
                      height: 44,
                    ),
                    icon: SvgPicture.string(
                      resultCloseSvg,
                      width: 20.w,
                      height: 20.w,
                    ),
                  ),
                ),
              ),
              Expanded(
                child: SingleChildScrollView(
                  padding: EdgeInsetsDirectional.fromSTEB(
                    28.w,
                    90.w,
                    28.w,
                    28.w,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Center(child: _ResultMark(paid: paid)),
                      SizedBox(height: 22.w),
                      Text(
                        paid
                            ? 'Your order is successfully placed'.tr()
                            : 'Payment failed. Please try again or use another payment method.'
                                  .tr(),
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: (paid ? 19 : 18).sp,
                          fontWeight: FontWeight.w700,
                          color: paid ? AppColors.ink : const Color(0xFFDC2626),
                          height: paid ? null : 1.4,
                        ),
                      ),
                      SizedBox(height: 44.w),
                      Row(
                        spacing: 12.w,
                        children: [
                          if (paid)
                            Expanded(
                              child: _ResultAction(
                                keepShopping: true,
                                onTap: home,
                              ),
                            ),
                          Expanded(
                            child: _ResultAction(
                              // Replaces the result, so Back never lands in a
                              // paid cashier.
                              onTap: () =>
                                  PurchaseOrderDetailRoute(id: orderId)
                                      .go(context),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ResultAction extends StatelessWidget {
  const _ResultAction({required this.onTap, this.keepShopping = false});

  final VoidCallback onTap;
  final bool keepShopping;

  @override
  Widget build(BuildContext context) => Material(
    color: keepShopping ? AppColors.background : AppColors.primary,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(23),
      side: keepShopping
          ? const BorderSide(color: AppColors.primary, width: 1.5)
          : BorderSide.none,
    ),
    clipBehavior: Clip.antiAlias,
    child: InkWell(
      onTap: onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 46),
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 4),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            spacing: 6.w,
            children: [
              Flexible(
                child: Text(
                  keepShopping ? 'Keep shopping'.tr() : 'View Order'.tr(),
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 14.sp,
                    fontWeight: FontWeight.w600,
                    color: keepShopping
                        ? AppColors.primary
                        : AppColors.onPrimary,
                  ),
                ),
              ),
              if (!keepShopping)
                SvgPicture.string(
                  resultArrowSvg,
                  width: 14.w,
                  height: 14.w,
                  matchTextDirection: true,
                ),
            ],
          ),
        ),
      ),
    ),
  );
}

class _ResultMark extends StatelessWidget {
  const _ResultMark({required this.paid});

  final bool paid;

  static final _scale = TweenSequence<double>([
    TweenSequenceItem(tween: Tween(begin: 0.6, end: 1.08), weight: 70),
    TweenSequenceItem(tween: Tween(begin: 1.08, end: 1), weight: 30),
  ]);

  @override
  Widget build(BuildContext context) {
    final side = 76.w;
    final icon = paid
        ? Image.asset(
            'assets/payment/payment-success.png',
            width: side,
            height: side,
            semanticLabel: 'Payment success'.tr(),
          )
        : Container(
            height: side,
            width: side,
            alignment: Alignment.center,
            decoration: const BoxDecoration(
              color: Color(0xFFFFF0EF),
              shape: BoxShape.circle,
            ),
            child: SvgPicture.string(
              resultFailedSvg,
              width: 44.w,
              height: 44.w,
            ),
          );
    if (MediaQuery.disableAnimationsOf(context)) return icon;
    return TweenAnimationBuilder(
      tween: Tween<double>(begin: 0, end: 1),
      duration: const Duration(milliseconds: 450),
      child: icon,
      builder: (context, value, child) => Opacity(
        opacity: value,
        child: Transform.scale(
          scale: _scale.transform(
            const Cubic(0.2, 0.8, 0.2, 1).transform(value),
          ),
          child: child,
        ),
      ),
    );
  }
}
