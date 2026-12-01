import 'dart:async';

import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../app/router.dart';
import '../../core/api/api_failure.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/scale.dart';
import '../../core/ui/toaster.dart';
import '../../gen/account/models/me.dart';
import '../../shared/widgets/app_confirm_dialog.dart';
import '../../shared/widgets/error_state.dart';
import '../../shared/widgets/skeleton_box.dart';
import '../auth/data/auth_repository.dart';
import '../auth/data/me_provider.dart';
import 'data/account_rules.dart';
import 'widgets/account_widgets.dart';

const _lockIcon =
    '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" '
    'stroke="#222222" stroke-width="1.9" stroke-linecap="round" '
    'stroke-linejoin="round"><rect x="5" y="11" width="14" height="9" rx="2"/>'
    '<path d="M8 11V8a4 4 0 0 1 8 0v3"/></svg>';

const _mailIcon =
    '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" '
    'stroke="#222222" stroke-width="1.9" stroke-linecap="round" '
    'stroke-linejoin="round"><rect x="3" y="5" width="18" height="14" rx="2"/>'
    '<path d="m3 7 9 6 9-6"/></svg>';

const _chevronIcon =
    '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" '
    'stroke="#B0B5BD" stroke-width="2.2" stroke-linecap="round" '
    'stroke-linejoin="round"><path d="m9 6 6 6-6 6"/></svg>';

const _logoutIcon =
    '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" '
    'stroke="#CF1322" stroke-width="2" stroke-linecap="round" '
    'stroke-linejoin="round"><path d="M9 21H5a2 2 0 0 1-2-2V5a2 2 0 0 1 2-2h4"/>'
    '<path d="m16 17 5-5-5-5"/><path d="M21 12H9"/></svg>';

const _logoutColor = Color(0xFFCF1322);
const _rowDivider = AppColors.borderHairline;

/// My account (Me -> settings): profile header, Security (Change Password,
/// Change Email) and Logout. Mirrors the Security tab of the website's
/// `/member-center/profile` (`page-client.tsx` `SecurityPanel`).
class AccountPage extends ConsumerStatefulWidget {
  const AccountPage({super.key});

  @override
  ConsumerState<AccountPage> createState() => _AccountPageState();
}

class _AccountPageState extends ConsumerState<AccountPage> {
  @override
  void initState() {
    super.initState();
    // The website reloads the profile when the Security tab opens.
    Future.microtask(() {
      if (mounted) ref.invalidate(meProvider);
    });
  }

  Future<void> _confirmLogout() async {
    final confirmed = await showAppConfirmDialog(
      context,
      title: 'Logout'.tr(),
      message: 'Are you sure you want to logout?'.tr(),
      confirmLabel: 'Logout'.tr(),
    );
    if (!confirmed || !mounted) return;
    final repository = ref.read(authRepositoryProvider);
    // Leave first: this page needs a session, so clearing it while still here
    // would send the customer to the sign-in screen. The Me tab then shows
    // the guest header (as after logging out there).
    const MeRoute().go(context);
    await repository.signOut();
  }

  @override
  Widget build(BuildContext context) {
    final profile = ref.watch(meProfileProvider);
    final me = profile.value;
    final Widget top;
    if (me != null) {
      top = _ProfileCard(me: me);
    } else if (profile.hasError && !profile.isLoading) {
      final error = profile.error;
      top = ErrorState(
        compact: true,
        failure: error is ApiFailure ? error : null,
        onRetry: () => ref.invalidate(meProvider),
      );
    } else if (profile.isLoading) {
      top = const _ProfileSkeleton();
    } else {
      top = Text(
        'No profile data available'.tr(),
        style: TextStyle(fontSize: 14.sp, color: AppColors.faint),
      );
    }

    final showPassword = me != null && hasPassword(me.hasPassword);
    final showEmail = me != null && me.emailDeliveryConfigured;
    return AccountScaffold(
      title: 'My account'.tr(),
      padding: EdgeInsetsDirectional.fromSTEB(16.w, 12.w, 16.w, 28.w),
      spacing: 12,
      children: [
        top,
        if (showPassword || showEmail) ...[
          Padding(
            padding: EdgeInsetsDirectional.fromSTEB(4.w, 4, 4.w, 0),
            child: Text(
              'Security'.tr(),
              style: TextStyle(
                fontSize: 13.sp,
                fontWeight: FontWeight.w600,
                color: AppColors.subtle,
              ),
            ),
          ),
          Container(
            clipBehavior: Clip.antiAlias,
            decoration: BoxDecoration(
              color: AppColors.background,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Column(
              children: [
                if (showPassword)
                  _SecurityRow(
                    icon: _lockIcon,
                    title: 'Change Password'.tr(),
                    subtitle: 'Enter your current password to change it'.tr(),
                    divider: showEmail,
                    onTap: () => unawaited(
                      const ChangePasswordRoute().push<void>(context),
                    ),
                  ),
                if (showEmail)
                  _SecurityRow(
                    icon: _mailIcon,
                    title: 'Change Email'.tr(),
                    onTap: () =>
                        unawaited(const ChangeEmailRoute().push<void>(context)),
                  ),
              ],
            ),
          ),
        ],
        _LogoutButton(onTap: () => unawaited(_confirmLogout())),
        _DeleteAccountLink(
          onTap: () =>
              unawaited(const DeleteAccountRoute().push<void>(context)),
        ),
      ],
    );
  }
}

const _profileDecoration = BoxDecoration(
  color: AppColors.background,
  borderRadius: BorderRadius.all(Radius.circular(14)),
);

const _copyIcon =
    '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" '
    'stroke="currentColor" stroke-width="2" stroke-linecap="round" '
    'stroke-linejoin="round"><rect x="8" y="8" width="14" height="14" rx="2"/>'
    '<path d="M4 16c-1.1 0-2-.9-2-2V4c0-1.1.9-2 2-2h10c1.1 0 2 .9 2 2"/></svg>';

const _copyTarget = 32.0;

TextStyle get _profileNameStyle => TextStyle(
  fontSize: 17.sp,
  fontWeight: FontWeight.w600,
  color: AppColors.ink,
);

TextStyle get _profileEmailStyle =>
    TextStyle(fontSize: 13.sp, color: AppColors.subtle);

class _ProfileCard extends ConsumerWidget {
  const _ProfileCard({required this.me});

  final Me me;

  Future<void> _copyUserId(WidgetRef ref, String userId) async {
    final toaster = ref.read(toasterProvider);
    try {
      await Clipboard.setData(ClipboardData(text: userId));
      toaster.success('Copied to clipboard'.tr());
    } on Object {
      toaster.error('Copy failed'.tr());
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final userId = accountUserId(me.memberCode, me.id);
    final idLabel = 'User ID:'.tr();
    final idStyle = TextStyle(fontSize: 12.sp, color: AppColors.subtle);
    void copy() => unawaited(_copyUserId(ref, userId));

    return _ProfileLayout(
      avatar: Container(
        width: 56.w,
        height: 56.w,
        alignment: Alignment.center,
        decoration: const BoxDecoration(
          shape: BoxShape.circle,
          color: Color(0xFFFDE8E6),
        ),
        child: ExcludeSemantics(
          child: Text(
            accountInitial(me.name, me.email),
            style: TextStyle(
              fontSize: 22.sp,
              fontWeight: FontWeight.w600,
              color: AppColors.primary,
            ),
          ),
        ),
      ),
      name: Text(
        me.name,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: _profileNameStyle,
      ),
      email: Text(
        me.email,
        textDirection: TextDirection.ltr,
        textAlign: TextAlign.start,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: _profileEmailStyle,
      ),
      userId: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: 4.w,
        children: [
          Flexible(
            child: Text(
              idLabel,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: idStyle,
            ),
          ),
          Flexible(
            child: Text(
              userId,
              textDirection: TextDirection.ltr,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: idStyle,
            ),
          ),
          Semantics(
            button: true,
            label: 'Copy {label}'.tr(
              namedArgs: {'label': idLabel.replaceFirst(RegExp(r'[:：]$'), '')},
            ),
            onTap: copy,
            excludeSemantics: true,
            child: InkWell(
              onTap: copy,
              borderRadius: BorderRadius.circular(_copyTarget / 2),
              child: SizedBox.square(
                dimension: _copyTarget,
                child: Center(
                  child: SvgPicture.string(
                    _copyIcon,
                    width: 16.w,
                    height: 16.w,
                    theme: const SvgTheme(currentColor: AppColors.subtle),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ProfileSkeleton extends StatelessWidget {
  const _ProfileSkeleton();

  @override
  Widget build(BuildContext context) => _ProfileLayout(
    avatar: SkeletonBox(width: 56.w, height: 56.w, radius: 28.w),
    name: _ProfileLineSkeleton(width: 110, style: _profileNameStyle),
    email: _ProfileLineSkeleton(width: 170, style: _profileEmailStyle),
    userId: ConstrainedBox(
      constraints: const BoxConstraints(minHeight: _copyTarget),
      child: _ProfileLineSkeleton(
        width: 120,
        style: TextStyle(fontSize: 12.sp),
      ),
    ),
  );
}

class _ProfileLineSkeleton extends StatelessWidget {
  const _ProfileLineSkeleton({required this.width, required this.style});

  final double width;
  final TextStyle style;

  @override
  Widget build(BuildContext context) => Stack(
    alignment: AlignmentDirectional.centerStart,
    children: [
      // Reserve the same line height as the loaded text.
      Opacity(opacity: 0, child: Text(' ', style: style)),
      SkeletonBox(width: width, height: style.fontSize!),
    ],
  );
}

class _ProfileLayout extends StatelessWidget {
  const _ProfileLayout({
    required this.avatar,
    required this.name,
    required this.email,
    required this.userId,
  });

  final Widget avatar;
  final Widget name;
  final Widget email;
  final Widget userId;

  @override
  Widget build(BuildContext context) => Container(
    padding: EdgeInsets.all(16.w),
    decoration: _profileDecoration,
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 14.w,
      children: [
        avatar,
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              name,
              const SizedBox(height: 2),
              email,
              SizedBox(height: 6.w),
              userId,
            ],
          ),
        ),
      ],
    ),
  );
}

class _SecurityRow extends StatelessWidget {
  const _SecurityRow({
    required this.icon,
    required this.title,
    required this.onTap,
    this.subtitle,
    this.divider = false,
  });

  final String icon;
  final String title;
  final String? subtitle;
  final bool divider;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      container: true,
      child: InkWell(
        onTap: onTap,
        child: Container(
          padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 14.w),
          decoration: BoxDecoration(
            border: divider
                ? const Border(bottom: BorderSide(color: _rowDivider))
                : null,
          ),
          child: Row(
            spacing: 12.w,
            children: [
              Container(
                width: 34.w,
                height: 34.w,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: AppColors.pageBackground,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: SvgPicture.string(icon, width: 18.w, height: 18.w),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        fontSize: 14.sp,
                        fontWeight: FontWeight.w500,
                        color: AppColors.ink,
                      ),
                    ),
                    if (subtitle != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 2),
                        child: Text(
                          subtitle!,
                          style: TextStyle(
                            fontSize: 11.5.sp,
                            color: AppColors.subtle,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              SvgPicture.string(
                _chevronIcon,
                width: 16.w,
                height: 16.w,
                matchTextDirection: true,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _LogoutButton extends StatelessWidget {
  const _LogoutButton({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      excludeSemantics: true,
      label: 'Logout'.tr(),
      onTap: onTap,
      child: Material(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(14),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: SizedBox(
            height: 48,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              spacing: 8.w,
              children: [
                SvgPicture.string(_logoutIcon, width: 18.w, height: 18.w),
                Text(
                  'Logout'.tr(),
                  style: TextStyle(
                    fontSize: 15.sp,
                    fontWeight: FontWeight.w600,
                    color: _logoutColor,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Small underlined link under Logout (App Store / Play: in-app account
/// deletion).
class _DeleteAccountLink extends StatelessWidget {
  const _DeleteAccountLink({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final label = 'Delete account'.tr();
    return Semantics(
      button: true,
      excludeSemantics: true,
      label: label,
      onTap: onTap,
      child: Center(
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 8),
            child: Text(
              label,
              style: TextStyle(
                fontSize: 13.sp,
                color: AppColors.subtle,
                decoration: TextDecoration.underline,
                decorationColor: AppColors.subtle,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
