import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/scale.dart';
import 'search_icons.dart';

const _chevron =
    '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" '
    'stroke="#222222" stroke-width="2.2" stroke-linecap="round" '
    'stroke-linejoin="round"><path d="m15 18-6-6 6-6"/></svg>';

/// Header of the search boards: back chevron and the red-outlined pill.
/// [startInset] is 4 on the Search page and 12 on the results (canvas
/// padding `50px 12px 8px 4px` / `50px 12px 8px`).
class SearchHeader extends StatelessWidget {
  const SearchHeader({super.key, required this.pill, this.startInset = 12});

  final Widget pill;
  final double startInset;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsetsDirectional.fromSTEB(
        startInset.w,
        MediaQuery.paddingOf(context).top + 3,
        12.w,
        8.w,
      ),
      child: Row(
        children: [
          Semantics(
            button: true,
            label: 'Back'.tr(),
            excludeSemantics: true,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () {
                final router = GoRouter.maybeOf(context);
                if (router != null && !router.canPop()) {
                  router.go('/');
                } else {
                  Navigator.maybeOf(context)?.maybePop();
                }
              },
              child: SizedBox(
                width: 40.w,
                height: 44,
                child: Center(
                  child: SvgPicture.string(
                    _chevron,
                    width: 22.w,
                    height: 22.w,
                    matchTextDirection: true,
                  ),
                ),
              ),
            ),
          ),
          SizedBox(width: 4.w),
          Expanded(child: pill),
        ],
      ),
    );
  }
}

/// The pill: red 1.5 outline, 44 high, radius 22, holding [children].
class SearchPill extends StatelessWidget {
  const SearchPill({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 44,
      padding: EdgeInsetsDirectional.only(start: 14.w, end: 3.w),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: AppColors.primary, width: 1.5),
      ),
      child: Row(children: children),
    );
  }
}

/// Camera button of the pill (34 x 34).
class SearchCameraButton extends StatelessWidget {
  const SearchCameraButton({super.key, required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'Upload image to search'.tr(),
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: SizedBox(
          width: 34,
          height: 34,
          child: Center(
            child: SvgPicture.string(
              searchCameraIcon,
              width: 20.w,
              height: 20.w,
            ),
          ),
        ),
      ),
    );
  }
}

/// Red "Search" button of the pill (34 high, radius 17).
class SearchSubmitButton extends StatelessWidget {
  const SearchSubmitButton({super.key, required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'Search'.tr(),
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Container(
          height: 34,
          alignment: Alignment.center,
          padding: EdgeInsets.symmetric(horizontal: 14.w),
          decoration: BoxDecoration(
            color: AppColors.primary,
            borderRadius: BorderRadius.circular(17),
          ),
          child: Text(
            'Search'.tr(),
            style: TextStyle(
              fontSize: 13.sp,
              fontWeight: FontWeight.w700,
              color: AppColors.onPrimary,
            ),
          ),
        ),
      ),
    );
  }
}

/// Results header pill: [text] (or the [placeholder] when empty) is
/// display-only and opens the Search page; the camera and the Search button
/// open image search / the Search page.
class SearchDisplayPill extends StatelessWidget {
  const SearchDisplayPill({
    super.key,
    required this.text,
    required this.placeholder,
    required this.onEdit,
    required this.onCamera,
  });

  final String text;
  final String placeholder;
  final VoidCallback onEdit;
  final VoidCallback onCamera;

  @override
  Widget build(BuildContext context) {
    final empty = text.isEmpty;
    return SearchPill(
      children: [
        Expanded(
          child: Semantics(
            button: true,
            label: empty ? placeholder : text,
            excludeSemantics: true,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: onEdit,
              child: SizedBox(
                height: double.infinity,
                child: Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: Text(
                    empty ? placeholder : text,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 14.sp,
                      color: empty ? AppColors.subtle : AppColors.ink,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
        SizedBox(width: 6.w),
        SearchCameraButton(onTap: onCamera),
        SizedBox(width: 6.w),
        SearchSubmitButton(onTap: onEdit),
      ],
    );
  }
}
