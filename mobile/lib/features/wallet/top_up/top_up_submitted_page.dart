import 'dart:math' as math;

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/scale.dart';
import '../../../shared/widgets/app_button_size.dart';
import '../../../shared/widgets/primary_button.dart';
import 'top_up_navigation.dart';

class TopUpSubmittedPage extends StatelessWidget {
  const TopUpSubmittedPage({
    super.key,
    required this.amountLabel,
    this.purchase,
    this.checkout,
  });

  final String amountLabel;
  final String? purchase;
  final String? checkout;

  @override
  Widget build(BuildContext context) {
    void done() {
      final router = GoRouter.of(context);
      if (router.canPop()) {
        router.pop();
      } else {
        router.go(topUpOrigin(purchase: purchase, checkout: checkout));
      }
    }

    final top = math.max(0.0, 200.w - MediaQuery.paddingOf(context).top);
    return PopScope(
      canPop: GoRouter.of(context).canPop(),
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) done();
      },
      child: Scaffold(
        backgroundColor: AppColors.background,
        body: SafeArea(
          child: SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(28.w, top, 28.w, 28.w),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Center(child: _SubmittedMark()),
                SizedBox(height: 22.w),
                Text(
                  'Application submitted'.tr(),
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 19.sp,
                    fontWeight: FontWeight.w700,
                    color: AppColors.ink,
                  ),
                ),
                SizedBox(height: 8.w),
                Center(
                  child: ConstrainedBox(
                    constraints: BoxConstraints(maxWidth: 280.w),
                    child: Text(
                      '{amount} will be added to your balance after our team confirms the transfer.'
                          .tr(namedArgs: {'amount': amountLabel}),
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 13.sp,
                        height: 1.6,
                        color: AppColors.muted,
                      ),
                    ),
                  ),
                ),
                SizedBox(height: 36.w),
                PrimaryButton(
                  label: 'Done'.tr(),
                  size: AppButtonSize.transfer,
                  onPressed: done,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SubmittedMark extends StatelessWidget {
  const _SubmittedMark();

  static final _scale = TweenSequence([
    TweenSequenceItem(tween: Tween(begin: 0.6, end: 1.08), weight: 70),
    TweenSequenceItem(tween: Tween(begin: 1.08, end: 1.0), weight: 30),
  ]);

  @override
  Widget build(BuildContext context) {
    final mark = Container(
      width: 76.w,
      height: 76.w,
      alignment: Alignment.center,
      decoration: const BoxDecoration(
        shape: BoxShape.circle,
        color: Color(0xFFFFF4E5),
      ),
      child: SvgPicture.string(_clockSvg, width: 42.w, height: 42.w),
    );
    if (MediaQuery.disableAnimationsOf(context)) return mark;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 450),
      curve: const Cubic(0.2, 0.8, 0.2, 1),
      child: mark,
      builder: (_, value, child) => Opacity(
        opacity: value,
        child: Transform.scale(scale: _scale.transform(value), child: child),
      ),
    );
  }
}

const _clockSvg =
    '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24">'
    '<circle cx="12" cy="12" r="9.5" fill="#FF8A3D"/>'
    '<path d="M12 7v5.2l3.2 2" fill="none" stroke="#FFFFFF" stroke-width="2.2" stroke-linecap="round" stroke-linejoin="round"/></svg>';
