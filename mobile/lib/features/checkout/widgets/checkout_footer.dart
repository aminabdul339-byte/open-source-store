import 'dart:async';

import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../../app/router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/scale.dart';
import '../../../shared/widgets/app_button_size.dart';
import '../../../shared/widgets/primary_button.dart';
import '../../../shared/widgets/skeleton_box.dart';
import 'checkout_icons.dart';

class CheckoutFooter extends StatelessWidget {
  const CheckoutFooter({
    super.key,
    required this.agreed,
    required this.attention,
    required this.total,
    required this.busy,
    required this.onSubmit,
    required this.onAgree,
  });

  final bool agreed;
  final int attention;
  final String total;
  final bool busy;
  final VoidCallback onSubmit;
  final VoidCallback onAgree;

  @override
  Widget build(BuildContext context) => _FooterSurface(
    children: [
      _AgreementRow(
        agreed: agreed,
        attention: attention,
        onAgree: busy ? null : onAgree,
      ),
      Row(
        spacing: 12.w,
        children: [
          Expanded(child: _Total(total)),
          PrimaryButton(
            label: 'Submit Order'.tr(),
            size: AppButtonSize.checkout,
            loading: busy,
            onPressed: onSubmit,
            expand: false,
          ),
        ],
      ),
    ],
  );
}

class _FooterSurface extends StatelessWidget {
  const _FooterSurface({required this.children});

  final List<Widget> children;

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
    child: SafeArea(
      top: false,
      minimum: const EdgeInsets.only(bottom: 28),
      child: Padding(
        padding: EdgeInsetsDirectional.fromSTEB(16.w, 12.w, 16.w, 0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          spacing: 10.w,
          children: children,
        ),
      ),
    ),
  );
}

class _AgreementRow extends StatefulWidget {
  const _AgreementRow({
    required this.agreed,
    required this.attention,
    required this.onAgree,
  });

  final bool agreed;
  final int attention;
  final VoidCallback? onAgree;

  @override
  State<_AgreementRow> createState() => _AgreementRowState();
}

class _AgreementRowState extends State<_AgreementRow>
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

  late final _toggle = TapGestureRecognizer()
    ..onTap = () => widget.onAgree?.call();
  late final _disclaimer = _agreementLink('purchasing-agent-disclaimer');
  late final _prohibited = _agreementLink('prohibited-items');

  TapGestureRecognizer _agreementLink(String slug) =>
      TapGestureRecognizer()
        ..onTap = () =>
            unawaited(AgreementRoute(slug: slug).push<void>(context));

  @override
  void didUpdateWidget(covariant _AgreementRow oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.attention > oldWidget.attention &&
        !MediaQuery.disableAnimationsOf(context)) {
      unawaited(_animation.forward(from: 0));
    }
  }

  @override
  void dispose() {
    _animation.dispose();
    _toggle.dispose();
    _disclaimer.dispose();
    _prohibited.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final agreed = widget.agreed;
    final alert = widget.attention > 0;
    const linkStyle = TextStyle(color: AppColors.primary);
    return AnimatedBuilder(
      animation: _animation,
      builder: (context, child) => Transform.translate(
        offset: Offset(_shake.evaluate(_animation), 0),
        child: child,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 8.w,
        children: [
          Semantics(
            label: 'I agree to the purchasing agent terms'.tr(),
            checked: agreed,
            onTap: widget.onAgree,
            excludeSemantics: true,
            child: InkWell(
              onTap: widget.onAgree,
              child: SizedBox.square(
                dimension: 22.w,
                child: Center(
                  child: Container(
                    width: 16.w,
                    height: 16.w,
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
                            width: 11.w,
                            height: 11.w,
                          )
                        : null,
                  ),
                ),
              ),
            ),
          ),
          Expanded(
            child: Text.rich(
              TextSpan(
                children: [
                  TextSpan(
                    text: "${'I agree to'.tr()} ",
                    recognizer: widget.onAgree == null ? null : _toggle,
                  ),
                  TextSpan(
                    text: '《Purchasing Agent Disclaimer》'.tr(),
                    style: linkStyle,
                    recognizer: widget.onAgree == null ? null : _disclaimer,
                  ),
                  const TextSpan(text: ' '),
                  TextSpan(
                    text: '《Prohibited Items》'.tr(),
                    style: linkStyle,
                    recognizer: widget.onAgree == null ? null : _prohibited,
                  ),
                ],
              ),
              style: TextStyle(
                fontSize: 11.5.sp,
                height: 1.5,
                color: alert ? AppColors.primary : const Color(0xFF4A4F57),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Total extends StatelessWidget {
  const _Total(this.amount);

  final String amount;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      mainAxisSize: MainAxisSize.min,
      children: [
        Tooltip(
          message: 'Products, domestic shipping and service fee. International shipping is quoted and paid when you ship from the warehouse.'
              .tr(),
          triggerMode: TooltipTriggerMode.tap,
          constraints: BoxConstraints(maxWidth: 220.w),
          decoration: BoxDecoration(
            color: AppColors.ink,
            borderRadius: BorderRadius.circular(12),
          ),
          padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 10.w),
          textStyle: TextStyle(
            color: AppColors.background,
            fontSize: 11.5.sp,
            height: 1.5,
          ),
          preferBelow: false,
          child: Semantics(
            button: true,
            label: 'About the total'.tr(),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              spacing: 5.w,
              children: [
                Flexible(
                  child: Text(
                    amount,
                    textDirection: TextDirection.ltr,
                    style: TextStyle(
                      fontSize: 18.sp,
                      fontWeight: FontWeight.w700,
                      color: AppColors.orange,
                    ),
                  ),
                ),
                SvgPicture.string(checkoutHelpSvg, width: 15.w, height: 15.w),
              ],
            ),
          ),
        ),
        Text(
          'Excl. Int’l Freight'.tr(),
          textAlign: TextAlign.end,
          style: TextStyle(fontSize: 11.sp, color: AppColors.subtle),
        ),
      ],
    );
  }
}

class CheckoutFooterSkeleton extends StatelessWidget {
  const CheckoutFooterSkeleton({super.key});

  @override
  Widget build(BuildContext context) => _FooterSurface(
    children: [
      SizedBox(
        height: 22,
        child: Row(
          spacing: 8.w,
          children: const [
            SkeletonBox(width: 16, height: 16, radius: 4),
            SkeletonBox(width: 240, height: 11, radius: 4),
          ],
        ),
      ),
      Row(
        spacing: 12.w,
        children: [
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              spacing: 6,
              children: [
                SkeletonBox(width: 96, height: 18, radius: 4),
                SkeletonBox(width: 80, height: 10, radius: 4),
              ],
            ),
          ),
          PrimaryButton(
            label: 'Submit Order'.tr(),
            size: AppButtonSize.checkout,
            onPressed: null,
            expand: false,
          ),
        ],
      ),
    ],
  );
}
