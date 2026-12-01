import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/scale.dart';

/// The four main tabs, in bar order.
enum AppTab {
  home('home'),
  categories('categories'),
  cart('cart'),
  me('me');

  const AppTab(this._asset);

  final String _asset;

  String get activeIcon => 'assets/tabs/${_asset}_active.svg';
  String get inactiveIcon => 'assets/tabs/${_asset}_inactive.svg';

  String get label => switch (this) {
    AppTab.home => 'Home'.tr(),
    AppTab.categories => 'Categories'.tr(),
    AppTab.cart => 'Cart'.tr(),
    AppTab.me => 'Me'.tr(),
  };
}

/// Bottom tab bar from the canvas: 28px two-tone icons, 11px labels, orange
/// cart badge, and a scale "pop" on the icon that becomes active (skipped
/// when animations are disabled).
class AppTabBar extends StatelessWidget {
  const AppTabBar({
    super.key,
    required this.currentIndex,
    required this.onTap,
    this.cartBadgeCount,
  });

  final int currentIndex;
  final ValueChanged<int> onTap;

  /// Items shown on the cart badge; null or 0 hides it.
  final int? cartBadgeCount;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        color: AppColors.background,
        border: Border(top: BorderSide(color: AppColors.borderHairline)),
      ),
      child: SafeArea(
        top: false,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 52),
          child: Row(
            children: [
              for (final tab in AppTab.values)
                Expanded(
                  child: _TabItem(
                    tab: tab,
                    selected: tab.index == currentIndex,
                    badge: tab == AppTab.cart ? cartBadgeCount : null,
                    onTap: () => onTap(tab.index),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TabItem extends StatelessWidget {
  const _TabItem({
    required this.tab,
    required this.selected,
    required this.badge,
    required this.onTap,
  });

  final AppTab tab;
  final bool selected;
  final int? badge;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final count = badge ?? 0;
    final label = count > 0
        ? 'Cart, {count} items'.tr(namedArgs: {'count': '$count'})
        : tab.label;
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      excludeSemantics: true,
      onTap: onTap,
      child: InkResponse(
        onTap: onTap,
        containedInkWell: true,
        highlightShape: BoxShape.rectangle,
        child: Padding(
          padding: EdgeInsets.symmetric(vertical: 4.w),
          child: Column(
            // Hug the content: `Scaffold.bottomNavigationBar` gives loose
            // constraints up to the screen height, so a max-size Column would
            // fill the whole screen.
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Stack(
                clipBehavior: Clip.none,
                children: [
                  _TabIcon(tab: tab, selected: selected),
                  if (count > 0)
                    PositionedDirectional(
                      top: -3,
                      end: -10,
                      child: _Badge(count: count),
                    ),
                ],
              ),
              SizedBox(height: 2.w),
              Text(
                tab.label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 11.sp,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                  color: selected
                      ? AppColors.primary
                      : AppColors.tabInactiveLabel,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Badge extends StatelessWidget {
  const _Badge({required this.count});

  final int count;

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minWidth: 18, minHeight: 18),
      padding: const EdgeInsets.symmetric(horizontal: 5),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: AppColors.badge,
        border: Border.all(color: AppColors.background, width: 2),
        borderRadius: BorderRadius.circular(9),
      ),
      child: Text(
        count > 99 ? '99+' : '$count',
        style: const TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.w700,
          height: 1.1,
          color: AppColors.onPrimary,
        ),
      ),
    );
  }
}

/// Icon that plays the canvas `tabpop` keyframes when it turns active.
class _TabIcon extends StatefulWidget {
  const _TabIcon({required this.tab, required this.selected});

  final AppTab tab;
  final bool selected;

  @override
  State<_TabIcon> createState() => _TabIconState();
}

class _TabIconState extends State<_TabIcon>
    with SingleTickerProviderStateMixin {
  static const _curve = Cubic(.3, 1.5, .5, 1);

  // scale .72 -> 1.16 (55%) -> .96 (80%) -> 1, each leg eased by the curve.
  static final _pop = TweenSequence<double>([
    TweenSequenceItem(
      tween: Tween(begin: .72, end: 1.16).chain(CurveTween(curve: _curve)),
      weight: 55,
    ),
    TweenSequenceItem(
      tween: Tween(begin: 1.16, end: .96).chain(CurveTween(curve: _curve)),
      weight: 25,
    ),
    TweenSequenceItem(
      tween: Tween(begin: .96, end: 1.0).chain(CurveTween(curve: _curve)),
      weight: 20,
    ),
  ]);

  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 500),
    value: 1,
  );

  @override
  void didUpdateWidget(_TabIcon oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.selected &&
        !oldWidget.selected &&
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
  Widget build(BuildContext context) {
    final side = 28.w;
    final icon = SvgPicture.asset(
      widget.selected ? widget.tab.activeIcon : widget.tab.inactiveIcon,
      width: side,
      height: side,
    );
    return ScaleTransition(scale: _pop.animate(_controller), child: icon);
  }
}
