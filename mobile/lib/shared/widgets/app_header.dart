import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/scale.dart';

const _chevron =
    '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" '
    'stroke="#222222" stroke-width="2.2" stroke-linecap="round" '
    'stroke-linejoin="round"><path d="m15 18-6-6 6-6"/></svg>';

/// White page header: back chevron (40x44), centred 16/600 title, optional
/// [trailing] widget, bottom hairline. Sits below the status bar; place it at
/// the top of a `Column`, not in `Scaffold.appBar`.
class AppHeader extends StatelessWidget {
  const AppHeader({
    super.key,
    required this.title,
    this.trailing,
    this.onBack,
    this.showBack = true,
    this.showDivider = true,
  });

  final String title;
  final Widget? trailing;

  /// Overrides the default back behaviour (pop, else go home).
  final VoidCallback? onBack;
  final bool showBack;

  /// The bottom hairline; some canvases (Shop) have none.
  final bool showDivider;

  static void _defaultBack(BuildContext context) {
    final router = GoRouter.maybeOf(context);
    if (router != null) {
      if (router.canPop()) {
        router.pop();
      } else {
        router.go('/');
      }
      return;
    }
    Navigator.maybeOf(context)?.maybePop();
  }

  @override
  Widget build(BuildContext context) {
    final side = 40.w;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.background,
        border: showDivider
            ? const Border(bottom: BorderSide(color: AppColors.borderHairline))
            : null,
      ),
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: EdgeInsetsDirectional.only(
            start: 8.w,
            end: 8.w,
            bottom: 6.w,
          ),
          child: Row(
            children: [
              SizedBox(
                width: side,
                height: 44,
                child: showBack
                    ? Semantics(
                        button: true,
                        label: 'Back'.tr(),
                        excludeSemantics: true,
                        child: InkResponse(
                          onTap: onBack ?? () => _defaultBack(context),
                          radius: 24,
                          child: Center(
                            child: SvgPicture.string(
                              _chevron,
                              width: 22.w,
                              height: 22.w,
                              matchTextDirection: true,
                            ),
                          ),
                        ),
                      )
                    : null,
              ),
              SizedBox(width: 4.w),
              Expanded(
                child: Text(
                  title,
                  textAlign: TextAlign.center,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 16.sp,
                    fontWeight: FontWeight.w600,
                    color: AppColors.ink,
                  ),
                ),
              ),
              SizedBox(width: 4.w),
              ConstrainedBox(
                constraints: BoxConstraints(minWidth: side),
                child: trailing,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
