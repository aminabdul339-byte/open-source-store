import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/scale.dart';
import 'app_button_size.dart';
import 'primary_button.dart';

/// Illustrations from the website's `member-empty` set.
enum EmptyIllustration {
  addresses,
  cart,
  error,
  favorites,
  history,
  messages,
  network,
  orders,
  shipments,
  shops,
  wallet,
  warehouse;

  String get assetPath => 'assets/empty/$name.svg';
}

/// Visual variant of [EmptyState].
enum EmptyStateStyle {
  /// 14 / #8A8F98 caption (most lists).
  standard,

  /// 17 / 500 caption with a 48-high pill action (cart).
  cart,
}

/// Illustration, caption and an optional action. Strings are passed already
/// translated.
class EmptyState extends StatelessWidget {
  const EmptyState({
    super.key,
    required this.illustration,
    required this.caption,
    this.actionLabel,
    this.onAction,
    this.style = EmptyStateStyle.standard,
  });

  final EmptyIllustration illustration;
  final String caption;
  final String? actionLabel;
  final VoidCallback? onAction;
  final EmptyStateStyle style;

  @override
  Widget build(BuildContext context) {
    final cart = style == EmptyStateStyle.cart;
    final primary = Theme.of(context).colorScheme.primary;
    return Padding(
      padding: EdgeInsets.only(top: 56.w),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ExcludeSemantics(
            child: SvgPicture.asset(
              illustration.assetPath,
              width: 176.w,
              theme: SvgTheme(currentColor: primary),
            ),
          ),
          SizedBox(height: 14.w),
          Text(
            caption,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: cart ? 17.sp : 14.sp,
              fontWeight: cart ? FontWeight.w500 : FontWeight.w400,
              color: cart ? AppColors.captionStrong : AppColors.subtle,
            ),
          ),
          if (actionLabel != null && onAction != null) ...[
            SizedBox(height: 22.w),
            ConstrainedBox(
              constraints: BoxConstraints(maxWidth: 280.w),
              child: PrimaryButton(
                label: actionLabel!,
                onPressed: onAction,
                size: AppButtonSize.cart,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
