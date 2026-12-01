import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/scale.dart';
import 'product_icons.dart';

/// Bottom action bar (canvas ProductDetail2): wishlist heart, cart with its
/// badge, and the joined Add To Cart | Buy Now buttons.
class ProductBottomBar extends StatelessWidget {
  const ProductBottomBar({
    super.key,
    required this.favorite,
    required this.cartCount,
    required this.onFavorite,
    required this.onCart,
    required this.onAddToCart,
    required this.onBuyNow,
  });

  final bool favorite;
  final int? cartCount;
  final VoidCallback onFavorite;
  final VoidCallback onCart;
  final VoidCallback onAddToCart;
  final VoidCallback onBuyNow;

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.paddingOf(context).bottom;
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.background,
        boxShadow: [
          BoxShadow(
            color: Color(0x14000000),
            blurRadius: 16,
            offset: Offset(0, -4),
          ),
        ],
      ),
      padding: EdgeInsetsDirectional.fromSTEB(
        6.w,
        8.w,
        12.w,
        bottom > 0 ? bottom - 6 : 8,
      ),
      child: Row(
        children: [
          _IconButton(
            label: 'Add to wishlist'.tr(),
            selected: favorite,
            onTap: onFavorite,
            child: svgIcon(heartSvg(filled: favorite), size: 22.w),
          ),
          SizedBox(width: 2.w),
          _IconButton(
            label: 'Cart'.tr(),
            onTap: onCart,
            badge: cartCount,
            child: svgIcon(cartBagSvg, size: 22.w),
          ),
          SizedBox(width: 6.w),
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(22),
              child: SizedBox(
                height: 44,
                child: Row(
                  children: [
                    Expanded(
                      child: _Cta(
                        label: 'Add To Cart'.tr(),
                        colors: const [Color(0xFFFFA53D), Color(0xFFFF6A00)],
                        onTap: onAddToCart,
                      ),
                    ),
                    Expanded(
                      child: _Cta(
                        label: 'Buy Now'.tr(),
                        colors: const [Color(0xFFF2390F), AppColors.primary],
                        onTap: onBuyNow,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _IconButton extends StatelessWidget {
  const _IconButton({
    required this.label,
    required this.onTap,
    required this.child,
    this.selected = false,
    this.badge,
  });

  final String label;
  final VoidCallback onTap;
  final Widget child;
  final bool selected;
  final int? badge;

  @override
  Widget build(BuildContext context) {
    final count = badge ?? 0;
    return Semantics(
      button: true,
      selected: selected,
      label: count > 0 ? '$label, $count' : label,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: SizedBox(
          width: 52.w,
          height: 46,
          child: Stack(
            alignment: Alignment.center,
            children: [
              child,
              if (count > 0)
                PositionedDirectional(
                  top: 4,
                  start: 29.w,
                  child: Container(
                    constraints: BoxConstraints(minWidth: 16.w),
                    height: 16,
                    padding: EdgeInsets.symmetric(horizontal: 4.w),
                    decoration: BoxDecoration(
                      color: AppColors.primary,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: Colors.white, width: 1.5),
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      count > 99 ? '99+' : '$count',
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
        ),
      ),
    );
  }
}

class _Cta extends StatelessWidget {
  const _Cta({required this.label, required this.colors, required this.onTap});

  final String label;
  final List<Color> colors;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: label,
      excludeSemantics: true,
      child: GestureDetector(
        onTap: onTap,
        child: DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: colors,
              begin: AlignmentDirectional.centerStart,
              end: AlignmentDirectional.centerEnd,
            ),
          ),
          child: Center(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 14.sp,
                fontWeight: FontWeight.w600,
                color: Colors.white,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
