import 'dart:math' as math;

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/scale.dart';
import 'product_icons.dart';
import 'product_round_button.dart';

const double _toolbarHeight = 44;
const _lightStatusBarIcons = SystemUiOverlayStyle(
  statusBarBrightness: Brightness.dark,
  statusBarIconBrightness: Brightness.light,
);
const _darkStatusBarIcons = SystemUiOverlayStyle(
  statusBarBrightness: Brightness.light,
  statusBarIconBrightness: Brightness.dark,
);

class ProductScrollView extends StatefulWidget {
  const ProductScrollView({
    super.key,
    required this.title,
    required this.child,
    required this.onBack,
    required this.onShare,
  });

  final String title;
  final Widget child;
  final VoidCallback onBack;
  final VoidCallback onShare;

  @override
  State<ProductScrollView> createState() => _ProductScrollViewState();
}

class _ProductScrollViewState extends State<ProductScrollView> {
  final _controller = ScrollController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final topInset = MediaQuery.paddingOf(context).top;
    final fadeDistance = math.max(
      1.0,
      MediaQuery.sizeOf(context).width - (topInset + _toolbarHeight),
    );
    final backLabel = 'Back'.tr();
    final shareLabel = 'Share'.tr();

    return Stack(
      fit: StackFit.expand,
      children: [
        SingleChildScrollView(controller: _controller, child: widget.child),
        Positioned(
          top: 0,
          left: 0,
          right: 0,
          child: AnimatedBuilder(
            animation: _controller,
            builder: (context, _) {
              final offset = _controller.hasClients ? _controller.offset : 0.0;
              final progress = (offset / fadeDistance).clamp(0.0, 1.0);
              final showBar = progress >= 0.5;

              return AnnotatedRegion<SystemUiOverlayStyle>(
                value: showBar ? _darkStatusBarIcons : _lightStatusBarIcons,
                child: Stack(
                  children: [
                    _FadingActions(
                      active: showBar,
                      opacity: showBar ? 2 * progress - 1 : 0,
                      child: DecoratedBox(
                        key: const Key('product-top-bar'),
                        decoration: const BoxDecoration(
                          color: AppColors.background,
                          border: Border(
                            bottom: BorderSide(
                              color: AppColors.ruleSubtle,
                              width: 0,
                            ),
                          ),
                        ),
                        child: Padding(
                          padding: EdgeInsetsDirectional.only(
                            top: topInset,
                            // Keep the icon centers aligned with the round buttons.
                            start: 32.w - _toolbarHeight / 2,
                            end: 32.w - _toolbarHeight / 2,
                          ),
                          child: Row(
                            spacing: 4.w,
                            children: [
                              _BarButton(
                                label: backLabel,
                                icon: backChevronSvg,
                                onTap: widget.onBack,
                                matchTextDirection: true,
                              ),
                              Expanded(
                                child: Semantics(
                                  container: true,
                                  header: true,
                                  child: Text(
                                    widget.title,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      fontSize: 15.sp,
                                      fontWeight: FontWeight.w600,
                                      color: AppColors.ink,
                                    ),
                                  ),
                                ),
                              ),
                              _BarButton(
                                label: shareLabel,
                                icon: shareSvg,
                                onTap: widget.onShare,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    PositionedDirectional(
                      top: topInset + 3.w,
                      start: 12.w,
                      end: 12.w,
                      child: _FadingActions(
                        active: !showBar,
                        opacity: showBar ? 0 : 1 - 2 * progress,
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            ProductRoundButton(
                              label: backLabel,
                              icon: backChevronSvg,
                              onTap: widget.onBack,
                              matchTextDirection: true,
                            ),
                            ProductRoundButton(
                              label: shareLabel,
                              icon: shareSvg,
                              onTap: widget.onShare,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

class _FadingActions extends StatelessWidget {
  const _FadingActions({
    required this.active,
    required this.opacity,
    required this.child,
  });

  final bool active;
  final double opacity;
  final Widget child;

  @override
  Widget build(BuildContext context) => IgnorePointer(
    ignoring: !active,
    child: ExcludeSemantics(
      excluding: !active,
      child: Opacity(
        opacity: opacity,
        alwaysIncludeSemantics: true,
        child: child,
      ),
    ),
  );
}

class _BarButton extends StatelessWidget {
  const _BarButton({
    required this.label,
    required this.icon,
    required this.onTap,
    this.matchTextDirection = false,
  });

  final String label;
  final String icon;
  final VoidCallback onTap;
  final bool matchTextDirection;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: label,
    onTap: onTap,
    excludeSemantics: true,
    child: GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: SizedBox.square(
        dimension: _toolbarHeight,
        child: Center(
          child: svgIcon(
            icon,
            size: 20.w,
            matchTextDirection: matchTextDirection,
          ),
        ),
      ),
    ),
  );
}
