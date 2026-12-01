import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../../core/api/api_failure.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/scale.dart';
import '../../../gen/account/models/me.dart';
import '../../../shared/widgets/error_state.dart';
import '../../../shared/widgets/skeleton_box.dart';
import 'me_icons.dart';

const _headerBackground = Color(0xFFFFF1E8);
const _memberText = Color(0xFF7C2D12);

const _headerArt =
    '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 220 200">'
    '<circle cx="120" cy="100" r="90" fill="#FFE1D0"/>'
    '<circle cx="60" cy="40" r="26" fill="#FFD3BA"/></svg>';

const _personIcon =
    '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" '
    'stroke="#CF0C02" stroke-width="1.9" stroke-linecap="round" '
    'stroke-linejoin="round"><circle cx="12" cy="8" r="4"/>'
    '<path d="M4 20c0-4 3.6-6.5 8-6.5s8 2.5 8 6.5"/></svg>';

/// Pale orange header of the signed-in Me tab. The wallet card below it
/// overlaps its last 50 px (the canvas's `margin-top: -50`), see
/// [headerOverlap].
const headerOverlap = 50.0;

class MeHeaderFrame extends StatelessWidget {
  const MeHeaderFrame({super.key, required this.child, required this.actions});

  final Widget child;

  /// Settings button.
  final Widget actions;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: _headerBackground,
      child: Stack(
        children: [
          PositionedDirectional(
            end: -60,
            top: -30,
            child: SvgPicture.string(_headerArt, width: 220, height: 200),
          ),
          SafeArea(
            bottom: false,
            child: Padding(
              // The canvas has 70 below the profile; the last 50 are drawn
              // behind the wallet card ([MeWalletOverlap]).
              padding: EdgeInsetsDirectional.fromSTEB(16.w, 4, 16.w, 20),
              child: Column(
                children: [
                  Align(
                    alignment: AlignmentDirectional.centerEnd,
                    child: actions,
                  ),
                  child,
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Places [child] over the last [headerOverlap] px of the header's colour.
class MeWalletOverlap extends StatelessWidget {
  const MeWalletOverlap({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Stack(
      // Let the wallet card's shadow fall below the stack.
      clipBehavior: Clip.none,
      children: [
        const PositionedDirectional(
          start: 0,
          end: 0,
          top: 0,
          height: headerOverlap,
          child: ColoredBox(color: _headerBackground),
        ),
        Padding(
          padding: EdgeInsetsDirectional.symmetric(horizontal: 16.w),
          child: child,
        ),
      ],
    );
  }
}

/// Settings gear with a 44 × 44 touch target.
class MeHeaderActions extends StatelessWidget {
  const MeHeaderActions({
    super.key,
    required this.onSettings,
    this.settingsKey = const ValueKey('me-settings'),
  });

  final VoidCallback onSettings;
  final Key settingsKey;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'Settings'.tr(),
      excludeSemantics: true,
      onTap: onSettings,
      child: GestureDetector(
        key: settingsKey,
        onTap: onSettings,
        behavior: HitTestBehavior.opaque,
        child: SizedBox(
          width: 44,
          height: 44,
          child: Center(
            child: SvgPicture.string(settingsSvg, width: 24, height: 24),
          ),
        ),
      ),
    );
  }
}

/// The signed-in Me header shown above the scrolled content.
class MeCompactHeader extends StatelessWidget {
  const MeCompactHeader({
    super.key,
    required this.name,
    required this.onSettings,
  });

  final String? name;
  final VoidCallback onSettings;

  @override
  Widget build(BuildContext context) {
    final name = this.name;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarBrightness: Brightness.light,
        statusBarIconBrightness: Brightness.dark,
      ),
      child: ColoredBox(
        color: _headerBackground,
        child: SafeArea(
          bottom: false,
          child: Padding(
            padding: EdgeInsetsDirectional.symmetric(horizontal: 16.w),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 48),
              child: Row(
                spacing: 8.w,
                children: [
                  Expanded(
                    child: name == null
                        ? const SizedBox.shrink()
                        : Text(
                            name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 16.sp,
                              fontWeight: FontWeight.w700,
                              color: AppColors.ink,
                            ),
                          ),
                  ),
                  MeHeaderActions(
                    settingsKey: const ValueKey('me-settings-compact'),
                    onSettings: onSettings,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class MeAvatar extends StatelessWidget {
  const MeAvatar({super.key, this.initials});

  /// Null shows the guest silhouette.
  final String? initials;

  @override
  Widget build(BuildContext context) {
    final size = 64.w;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: initials == null ? AppColors.background : AppColors.primary,
        border: Border.all(color: AppColors.background, width: 3),
      ),
      alignment: Alignment.center,
      child: initials == null
          ? SvgPicture.string(_personIcon, width: 30.w, height: 30.w)
          : Text(
              initials!,
              style: TextStyle(
                fontSize: 22.sp,
                fontWeight: FontWeight.w700,
                color: AppColors.onPrimary,
              ),
            ),
    );
  }
}

/// Initials of the avatar: first letters of the first and last name word, or
/// the email's first letter.
String meInitials(String name, String email) {
  final parts = name
      .trim()
      .split(RegExp(r'\s+'))
      .where((part) => part.isNotEmpty)
      .toList();
  final source = parts.isEmpty ? email.trim() : parts.first;
  final letters = [
    if (source.isNotEmpty) String.fromCharCode(source.runes.first),
    if (parts.length > 1) String.fromCharCode(parts.last.runes.first),
  ];
  return letters.join().toUpperCase();
}

/// Signed-in header: avatar, name and "Member <code>" (skeleton while the
/// profile loads, the error state when it failed).
class MeProfile extends StatelessWidget {
  const MeProfile({super.key, required this.profile, required this.onRetry});

  final AsyncValue<Me?> profile;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final me = profile.value;
    if (profile.hasError && !profile.isLoading) {
      final error = profile.error;
      return ErrorState(
        compact: true,
        failure: error is ApiFailure ? error : null,
        onRetry: onRetry,
      );
    }
    if (me == null) {
      return Row(
        children: [
          SkeletonBox(width: 64, height: 64.w, radius: 32),
          SizedBox(width: 14.w),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SkeletonBox(width: 140, height: 22.w),
                const SizedBox(height: 8),
                SkeletonBox(width: 190, height: 14.w),
              ],
            ),
          ),
        ],
      );
    }
    return Row(
      children: [
        MeAvatar(initials: meInitials(me.name, me.email)),
        SizedBox(width: 14.w),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                me.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 20.sp,
                  fontWeight: FontWeight.w700,
                  color: AppColors.ink,
                ),
              ),
              const SizedBox(height: 4),
              Container(
                padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 2),
                decoration: BoxDecoration(
                  color: AppColors.background,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  'Member {code}'.tr(namedArgs: {'code': me.memberCode}),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11.sp,
                    fontWeight: FontWeight.w600,
                    color: _memberText,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Signed-out header (the website's signed-out mobile menu): welcome line
/// and two equal pills.
class MeGuestHeader extends StatelessWidget {
  const MeGuestHeader({
    super.key,
    required this.onLogin,
    required this.onSignUp,
  });

  final VoidCallback onLogin;
  final VoidCallback onSignUp;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: AppColors.primary,
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: EdgeInsetsDirectional.fromSTEB(16.w, 28, 16.w, 32),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Welcome! Join us to get started'.tr(),
                style: TextStyle(
                  fontSize: 14.sp,
                  color: AppColors.onPrimary.withValues(alpha: 0.85),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                spacing: 12.w,
                children: [
                  Expanded(
                    child: _GuestPill(
                      label: 'Login'.tr(),
                      filled: true,
                      onTap: onLogin,
                    ),
                  ),
                  Expanded(
                    child: _GuestPill(
                      label: 'Sign Up'.tr(),
                      filled: false,
                      onTap: onSignUp,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _GuestPill extends StatelessWidget {
  const _GuestPill({
    required this.label,
    required this.filled,
    required this.onTap,
  });

  final String label;
  final bool filled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = filled ? AppColors.primary : AppColors.onPrimary;
    return Semantics(
      button: true,
      label: label,
      excludeSemantics: true,
      child: Material(
        color: filled ? AppColors.onPrimary : Colors.transparent,
        shape: StadiumBorder(
          side: filled
              ? BorderSide.none
              : const BorderSide(color: AppColors.onPrimary),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 40),
            child: Center(
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 8),
                child: Text(
                  label,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 14.sp,
                    fontWeight: FontWeight.w600,
                    color: color,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
