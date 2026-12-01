import 'dart:async';

import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../../app/router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/scale.dart';
import '../../../shared/widgets/app_spinner.dart';
import '../../checkout/widgets/checkout_icons.dart';

/// The bottom bar: agreement strip, CNY total and the two actions.
class FillBuyFooter extends StatelessWidget {
  const FillBuyFooter({
    super.key,
    required this.agreed,
    required this.attention,
    required this.total,
    required this.busyCart,
    required this.busy,
    required this.onAgree,
    required this.onCart,
    required this.onSubmit,
  });

  final bool agreed;

  /// Bumped on each refused Submit: shakes the strip.
  final int attention;
  final String total;
  final bool busyCart;
  final bool busy;
  final VoidCallback onAgree;
  final VoidCallback onCart;
  final VoidCallback onSubmit;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: const BoxDecoration(
      color: AppColors.background,
      boxShadow: [
        BoxShadow(
          color: Color(0x12000000),
          blurRadius: 16,
          offset: Offset(0, -4),
        ),
      ],
    ),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        _AgreementStrip(agreed: agreed, attention: attention, onAgree: onAgree),
        SafeArea(
          top: false,
          minimum: const EdgeInsets.only(bottom: 26),
          child: Padding(
            padding: EdgeInsetsDirectional.fromSTEB(16.w, 10.w, 16.w, 0),
            child: Row(
              spacing: 10.w,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'CNY $total',
                        textDirection: TextDirection.ltr,
                        style: TextStyle(
                          fontSize: 18.sp,
                          fontWeight: FontWeight.w700,
                          color: AppColors.primary,
                        ),
                      ),
                      Text(
                        'Total amount to be paid (international shipping fees are not included)'
                            .tr(),
                        style: TextStyle(
                          fontSize: 10.5.sp,
                          height: 1.35,
                          color: AppColors.subtle,
                        ),
                      ),
                    ],
                  ),
                ),
                _ActionButton(
                  label: 'Add to Cart'.tr(),
                  filled: false,
                  loading: busyCart,
                  onPressed: busy ? null : onCart,
                ),
                _ActionButton(
                  label: 'Submit'.tr(),
                  filled: true,
                  loading: false,
                  onPressed: busy ? null : onSubmit,
                ),
              ],
            ),
          ),
        ),
      ],
    ),
  );
}

class _ActionButton extends StatelessWidget {
  const _ActionButton({
    required this.label,
    required this.filled,
    required this.loading,
    required this.onPressed,
  });

  final String label;
  final bool filled;
  final bool loading;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final color = filled ? AppColors.onPrimary : AppColors.primary;
    final callback = loading ? null : onPressed;
    return Semantics(
      button: true,
      enabled: callback != null,
      label: label,
      excludeSemantics: true,
      onTap: callback,
      child: Material(
        color: filled
            ? (callback == null ? AppColors.primaryDisabled : AppColors.primary)
            : AppColors.background,
        shape: StadiumBorder(
          side: filled
              ? BorderSide.none
              : BorderSide(
                  color: callback == null
                      ? AppColors.primaryDisabled
                      : AppColors.primary,
                ),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: callback,
          child: Container(
            height: 44,
            constraints: BoxConstraints(minWidth: filled ? 76.w : 0),
            padding: EdgeInsets.symmetric(horizontal: filled ? 20.w : 16.w),
            alignment: Alignment.center,
            child: loading
                ? const AppSpinner(size: 18)
                : Text(
                    label,
                    maxLines: 1,
                    style: TextStyle(
                      fontSize: 14.sp,
                      fontWeight: FontWeight.w600,
                      color: color,
                    ),
                  ),
          ),
        ),
      ),
    );
  }
}

class _AgreementStrip extends StatefulWidget {
  const _AgreementStrip({
    required this.agreed,
    required this.attention,
    required this.onAgree,
  });

  final bool agreed;
  final int attention;
  final VoidCallback onAgree;

  @override
  State<_AgreementStrip> createState() => _AgreementStripState();
}

class _AgreementStripState extends State<_AgreementStrip>
    with SingleTickerProviderStateMixin {
  late final _animation = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 400),
  );
  static final _shake = TweenSequence<double>([
    for (final (start, end) in [
      (0.0, -6.0),
      (-6.0, 6.0),
      (6.0, -4.0),
      (-4.0, 4.0),
      (4.0, 0.0),
    ])
      TweenSequenceItem(
        tween: Tween(begin: start, end: end),
        weight: 1,
      ),
  ]).chain(CurveTween(curve: Curves.easeInOut));

  late final _prohibited = _link('prohibited-items');
  late final _disclaimer = _link('purchasing-agent-disclaimer');

  TapGestureRecognizer _link(String slug) =>
      TapGestureRecognizer()
        ..onTap = () =>
            unawaited(AgreementRoute(slug: slug).push<void>(context));

  @override
  void didUpdateWidget(covariant _AgreementStrip oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.attention > oldWidget.attention &&
        !MediaQuery.disableAnimationsOf(context)) {
      unawaited(_animation.forward(from: 0));
    }
  }

  @override
  void dispose() {
    _animation.dispose();
    _prohibited.dispose();
    _disclaimer.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final agreed = widget.agreed;
    final alert = widget.attention > 0 && !agreed;
    const link = TextStyle(
      color: AppColors.primary,
      decoration: TextDecoration.underline,
      decorationColor: AppColors.primary,
    );
    return AnimatedBuilder(
      animation: _animation,
      builder: (context, child) => Transform.translate(
        offset: Offset(_shake.evaluate(_animation), 0),
        child: child,
      ),
      child: Container(
        width: double.infinity,
        color: const Color(0xFFFFF4EC),
        padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 10),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 8.w,
          children: [
            Semantics(
              label: 'I have read and accepted'.tr(),
              checked: agreed,
              onTap: widget.onAgree,
              excludeSemantics: true,
              child: InkWell(
                onTap: widget.onAgree,
                child: Padding(
                  padding: const EdgeInsets.only(top: 1),
                  child: Container(
                    width: 18,
                    height: 18,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: agreed ? AppColors.primary : AppColors.background,
                      borderRadius: BorderRadius.circular(4),
                      border: agreed
                          ? null
                          : Border.all(
                              color: alert
                                  ? AppColors.primary
                                  : const Color(0xFFB4B8BF),
                              width: 1.5,
                            ),
                    ),
                    child: agreed
                        ? SvgPicture.string(
                            checkoutCheckSvg,
                            width: 11,
                            height: 11,
                          )
                        : null,
                  ),
                ),
              ),
            ),
            Expanded(
              child: Text.rich(
                TextSpan(
                  children: [
                    TextSpan(text: 'I have read and accepted'.tr()),
                    const TextSpan(text: ' '),
                    TextSpan(
                      text: "'Prohibited Items Declaration'".tr(),
                      style: link,
                      recognizer: _prohibited,
                    ),
                    const TextSpan(text: ' '),
                    TextSpan(
                      text: "'Disclaimer'".tr(),
                      style: link,
                      recognizer: _disclaimer,
                    ),
                  ],
                ),
                style: TextStyle(
                  fontSize: 11.5.sp,
                  height: 1.5,
                  color: AppColors.inkSoft,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
