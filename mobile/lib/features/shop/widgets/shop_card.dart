import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/scale.dart';
import '../../../shared/widgets/platform_logo.dart';
import '../../search/data/search_query.dart';

const _shopCardBackground = Color(0xFFFFF7F0);
const _favoriteBorder = Color(0xFFD7D7D7);
const _favoritedBackground = Color(0xFFFFF1EF);

/// The shop block of the Shop page: platform logo tile, shop name, the
/// platform's "{platform} store" line and the subscription button.
class ShopCard extends StatelessWidget {
  const ShopCard({
    super.key,
    required this.platform,
    required this.shopName,
    required this.favorited,
    required this.popCount,
    required this.onToggle,
  });

  /// The route's `platform` value (any case).
  final String platform;

  /// Name from the route; blank shows "Shop", like the website.
  final String shopName;
  final bool favorited;

  /// Grows with each tap that changes the subscription (plays the heart pop).
  final int popCount;
  final VoidCallback onToggle;

  /// Brand name of a known marketplace; null for any other platform.
  static String? _brand(String platform) {
    final key = platform.trim().toLowerCase();
    for (final channel in SearchChannel.values) {
      if (channel.apiValue == key) return channel.label;
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final brand = _brand(platform);
    final name = shopName.trim();
    return Container(
      margin: EdgeInsetsDirectional.fromSTEB(16.w, 8.w, 16.w, 0),
      padding: EdgeInsets.all(14.w),
      decoration: BoxDecoration(
        color: _shopCardBackground,
        borderRadius: BorderRadius.circular(16.w),
      ),
      child: Row(
        children: [
          DecoratedBox(
            decoration: BoxDecoration(
              color: AppColors.orange,
              borderRadius: BorderRadius.circular(12.w),
            ),
            child: PlatformLogo(platform: platform, size: 48, radius: 12),
          ),
          SizedBox(width: 12.w),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name.isEmpty ? 'Shop'.tr() : name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 16.sp,
                    fontWeight: FontWeight.w700,
                    color: AppColors.ink,
                  ),
                ),
                if (brand != null) ...[
                  SizedBox(height: 2.w),
                  Text(
                    '{platform} store'.tr(namedArgs: {'platform': brand}),
                    style: TextStyle(fontSize: 12.sp, color: AppColors.muted),
                  ),
                ],
              ],
            ),
          ),
          SizedBox(width: 12.w),
          _FavoriteButton(
            favorited: favorited,
            popCount: popCount,
            onTap: onToggle,
          ),
        ],
      ),
    );
  }
}

String _heart({required bool filled}) =>
    '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24">'
    '<path d="M12 20.5s-8.5-5-8.5-11A4.8 4.8 0 0 1 12 6.6a4.8 4.8 0 0 1 '
    '8.5 2.9c0 6-8.5 11-8.5 11z" '
    'fill="${filled ? '#CF0C02' : 'none'}" '
    'stroke="${filled ? '#CF0C02' : '#333333'}" stroke-width="2"/></svg>';

class _FavoriteButton extends StatelessWidget {
  const _FavoriteButton({
    required this.favorited,
    required this.popCount,
    required this.onTap,
  });

  final bool favorited;
  final int popCount;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = favorited ? AppColors.primary : AppColors.inkSoft;
    return Semantics(
      button: true,
      toggled: favorited,
      excludeSemantics: true,
      label: favorited ? 'Favorited'.tr() : 'Add to Favorites'.tr(),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Container(
          height: 34,
          padding: EdgeInsets.symmetric(horizontal: 12.w),
          decoration: BoxDecoration(
            color: favorited ? _favoritedBackground : AppColors.background,
            borderRadius: BorderRadius.circular(17),
            border: Border.all(
              color: favorited ? AppColors.primary : _favoriteBorder,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              _HeartPop(
                popCount: popCount,
                child: SvgPicture.string(
                  _heart(filled: favorited),
                  width: 16.w,
                  height: 16.w,
                ),
              ),
              SizedBox(width: 6.w),
              Text(
                favorited ? 'Favorited'.tr() : 'Add to Favorites'.tr(),
                style: TextStyle(
                  fontSize: 12.sp,
                  fontWeight: FontWeight.w600,
                  color: color,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The canvas `heartpop`: 1 -> 1.3 -> 1 over 350 ms each time [popCount]
/// changes (not on the first build; off with reduced motion).
class _HeartPop extends StatefulWidget {
  const _HeartPop({required this.popCount, required this.child});

  final int popCount;
  final Widget child;

  @override
  State<_HeartPop> createState() => _HeartPopState();
}

class _HeartPopState extends State<_HeartPop>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 350),
  );
  late final Animation<double> _scale = TweenSequence<double>([
    TweenSequenceItem(tween: Tween(begin: 1, end: 1.3), weight: 40),
    TweenSequenceItem(tween: Tween(begin: 1.3, end: 1), weight: 60),
  ]).animate(CurvedAnimation(parent: _controller, curve: Curves.easeOut));

  @override
  void didUpdateWidget(_HeartPop old) {
    super.didUpdateWidget(old);
    if (old.popCount != widget.popCount &&
        !MediaQuery.disableAnimationsOf(context)) {
      _controller.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      ScaleTransition(scale: _scale, child: widget.child);
}
