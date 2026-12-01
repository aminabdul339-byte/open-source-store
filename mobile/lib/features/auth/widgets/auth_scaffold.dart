import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../../app/env.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/scale.dart';

const _closeIcon =
    '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" '
    'stroke="#222222" stroke-width="2.2" stroke-linecap="round" '
    'stroke-linejoin="round"><path d="M18 6 6 18M6 6l12 12"/></svg>';

const _backIcon =
    '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" '
    'stroke="#222222" stroke-width="2.2" stroke-linecap="round" '
    'stroke-linejoin="round"><path d="m15 18-6-6 6-6"/></svg>';

enum AuthLeading { close, back }

/// Canvas chrome of the auth screens: white page, a 44 high header row with a
/// close (X) or back chevron, the logo, then the scrolling [child].
class AuthScaffold extends ConsumerWidget {
  const AuthScaffold({
    super.key,
    required this.leading,
    required this.onLeading,
    required this.child,
  });

  final AuthLeading leading;
  final VoidCallback onLeading;
  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isClose = leading == AuthLeading.close;
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Column(
        children: [
          SafeArea(
            bottom: false,
            child: Padding(
              padding: EdgeInsetsDirectional.only(start: 8.w, end: 8.w),
              child: Align(
                alignment: AlignmentDirectional.centerStart,
                child: SizedBox(
                  width: 40.w,
                  height: 44,
                  child: Semantics(
                    button: true,
                    label: isClose ? 'Close'.tr() : 'Back'.tr(),
                    excludeSemantics: true,
                    child: InkResponse(
                      onTap: onLeading,
                      radius: 24,
                      child: Center(
                        child: SvgPicture.string(
                          isClose ? _closeIcon : _backIcon,
                          width: 22.w,
                          height: 22.w,
                          matchTextDirection: !isClose,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
          Expanded(
            child: SafeArea(
              top: false,
              child: SingleChildScrollView(
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                padding: EdgeInsetsDirectional.fromSTEB(24.w, 4, 24.w, 40),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Semantics(
                      label: ref.watch(appEnvironmentProvider).appName,
                      image: true,
                      child: Image.asset(
                        'assets/brand/hiobuy-logo.png',
                        height: 40,
                        excludeFromSemantics: true,
                      ),
                    ),
                    const SizedBox(height: 28),
                    child,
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

/// Title (24/700) and optional subtitle (14 #999) of an auth screen.
class AuthTitle extends StatelessWidget {
  const AuthTitle({super.key, required this.title, this.subtitle});

  final String title;
  final String? subtitle;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: subtitle == null ? 20 : 28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Semantics(
            header: true,
            child: Text(
              title,
              style: TextStyle(
                fontSize: 24.sp,
                fontWeight: FontWeight.w700,
                color: const Color(0xFF0F172A),
              ),
            ),
          ),
          if (subtitle != null) ...[
            const SizedBox(height: 8),
            Text(
              subtitle!,
              style: TextStyle(
                fontSize: 14.sp,
                height: 1.5,
                color: AppColors.faint,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
