import 'dart:async';

import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter/material.dart';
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
import 'data/account_repository.dart';
import 'data/account_rules.dart';
import 'widgets/account_widgets.dart';

const _warningIcon =
    '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" '
    'stroke="#DC2626" stroke-width="2" stroke-linecap="round" '
    'stroke-linejoin="round"><path d="M10.3 3.9 1.8 18a2 2 0 0 0 1.7 3h17a2 2 '
    '0 0 0 1.7-3L13.7 3.9a2 2 0 0 0-3.4 0z"/><path d="M12 9v4M12 17h.01"/></svg>';

const _checkIcon =
    '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" '
    'stroke="#FFFFFF" stroke-width="3.6" stroke-linecap="round" '
    'stroke-linejoin="round"><path d="m5 12 5 5 9-10"/></svg>';

const _danger = Color(0xFFDC2626);
const _dangerDisabled = Color(0xFFF1A9A9);
const _bodyText = Color(0xFF4A4F57);
const _heading = Color(0xFF111827);
const _checkBorder = Color(0xFFB4B8BF);

/// Delete account (Me -> settings). The server closes the account: all its
/// records are kept, but it can no longer sign in. Password accounts confirm
/// with the password, accounts without one with a code mailed to the address.
class DeleteAccountPage extends ConsumerStatefulWidget {
  const DeleteAccountPage({super.key});

  @override
  ConsumerState<DeleteAccountPage> createState() => _DeleteAccountPageState();
}

class _DeleteAccountPageState extends ConsumerState<DeleteAccountPage> {
  final _password = TextEditingController();
  final _code = TextEditingController();

  Timer? _timer;
  int _countdown = 0;
  bool _sending = false;
  bool _submitting = false;
  bool _agreed = false;

  @override
  void dispose() {
    _timer?.cancel();
    _password.dispose();
    _code.dispose();
    super.dispose();
  }

  Toaster get _toast => ref.read(toasterProvider);
  AccountRepository get _repo => ref.read(accountRepositoryProvider);

  void _startCountdown() {
    _timer?.cancel();
    setState(() => _countdown = resendCodeSeconds);
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) return;
      setState(() => _countdown--);
      if (_countdown <= 0) timer.cancel();
    });
  }

  Future<void> _getCode() async {
    if (_sending || _submitting || _countdown > 0) return;
    setState(() => _sending = true);
    try {
      await _repo.sendCloseAccountChallenge();
      if (!mounted) return;
      _toast.success('Verification code sent'.tr());
      _startCountdown();
    } on ApiFailure catch (failure) {
      if (!mounted || failure is CancelledFailure) return;
      _toast.error(
        failure.messageWithFallback(
          'Failed to send verification code Please try again'.tr(),
        ),
      );
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  bool _canDelete(bool withPassword) =>
      !_submitting &&
      !_sending &&
      _agreed &&
      (withPassword ? _password.text.isNotEmpty : _code.text.trim().isNotEmpty);

  Future<void> _ask(bool withPassword) async {
    if (!_canDelete(withPassword)) return;
    FocusManager.instance.primaryFocus?.unfocus();
    final confirmed = await showAppConfirmDialog(
      context,
      title: 'Delete account?'.tr(),
      message: "You will be signed out and won't be able to sign in with this account again."
          .tr(),
      confirmLabel: 'Delete'.tr(),
    );
    if (!confirmed || !mounted || _submitting) return;
    await _delete(withPassword);
  }

  Future<void> _delete(bool withPassword) async {
    setState(() => _submitting = true);
    final toast = _toast;
    final auth = ref.read(authRepositoryProvider);
    try {
      await _repo.closeAccount(
        password: withPassword ? _password.text : null,
        code: withPassword ? null : _code.text.trim(),
      );
      if (!mounted) return;
      toast.success('Your account has been closed'.tr());
      // Leave first: this page needs a session, so clearing it while still
      // here would send the customer to the sign-in screen.
      const HomeRoute().go(context);
      await auth.signOut();
    } on ApiFailure catch (failure) {
      if (!mounted || failure is CancelledFailure) return;
      toast.error(
        failure.messageWithFallback(
          'Failed to delete account Please try again'.tr(),
        ),
      );
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final profile = ref.watch(meProfileProvider);
    final me = profile.value;
    final title = 'Delete account'.tr();
    if (me == null) {
      return AccountScaffold(
        title: title,
        children: [
          if (profile.hasError && !profile.isLoading)
            ErrorState(
              compact: true,
              failure: profile.error is ApiFailure
                  ? profile.error! as ApiFailure
                  : null,
              onRetry: () => ref.invalidate(meProvider),
            )
          else if (profile.isLoading)
            const _DeleteSkeleton()
          else
            Text(
              'No profile data available'.tr(),
              style: TextStyle(fontSize: 14.sp, color: AppColors.faint),
            ),
        ],
      );
    }
    final withPassword = hasPassword(me.hasPassword);
    return AccountScaffold(
      title: title,
      padding: EdgeInsetsDirectional.fromSTEB(16.w, 20.w, 16.w, 20.w),
      spacing: 14,
      footer: _DeleteFooter(
        label: _submitting ? 'Submitting…'.tr() : 'Delete account'.tr(),
        onPressed: _canDelete(withPassword)
            ? () => unawaited(_ask(withPassword))
            : null,
      ),
      children: [
        _Intro(me: me),
        const _Warnings(),
        Container(
          padding: EdgeInsets.all(16.w),
          decoration: BoxDecoration(
            color: AppColors.background,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 14,
            children: [
              if (withPassword)
                _Labelled(
                  label: 'Current Password'.tr(),
                  child: AccountInput(
                    controller: _password,
                    hint: 'Enter your password'.tr(),
                    obscure: true,
                    autofillHints: const [AutofillHints.password],
                    textInputAction: TextInputAction.done,
                    onChanged: (_) => setState(() {}),
                    onSubmitted: () => unawaited(_ask(withPassword)),
                  ),
                )
              else
                _Labelled(
                  label: 'Verification Code'.tr(),
                  child: AccountCodeRow(
                    controller: _code,
                    countdown: _countdown,
                    sending: _sending,
                    disabled: _submitting,
                    onChanged: () => setState(() {}),
                    onGetCode: () => unawaited(_getCode()),
                  ),
                ),
              _AgreeRow(
                checked: _agreed,
                onTap: _submitting
                    ? null
                    : () => setState(() => _agreed = !_agreed),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _Intro extends StatelessWidget {
  const _Intro({required this.me});

  final Me me;

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsetsDirectional.fromSTEB(8.w, 6, 8.w, 4),
    child: Column(
      spacing: 10,
      children: [
        Container(
          width: 60.w,
          height: 60.w,
          alignment: Alignment.center,
          decoration: const BoxDecoration(
            shape: BoxShape.circle,
            color: Color(0xFFFFF0EF),
          ),
          child: SvgPicture.string(_warningIcon, width: 30.w, height: 30.w),
        ),
        Text(
          'Delete {email}?'.tr(namedArgs: {'email': me.email}),
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 18.sp,
            fontWeight: FontWeight.w700,
            color: AppColors.ink,
          ),
        ),
        Text(
          "This permanently removes your account. It can't be undone.".tr(),
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 13.sp,
            height: 1.55,
            color: AppColors.muted,
          ),
        ),
      ],
    ),
  );
}

class _Warnings extends StatelessWidget {
  const _Warnings();

  @override
  Widget build(BuildContext context) {
    final bullets = [
      'Finish or cancel unpaid purchase orders and shipments.'.tr(),
      'Ship out parcels still in our warehouse.'.tr(),
      "Wallet balance can't be recovered after deletion.".tr(),
      'Addresses, favorites, history and messages are removed. Order records we must keep by law stay on file.'
          .tr(),
    ];
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 14.w),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 10,
        children: [
          Text(
            'Before you delete'.tr(),
            style: TextStyle(
              fontSize: 13.sp,
              fontWeight: FontWeight.w600,
              color: _heading,
            ),
          ),
          for (final text in bullets)
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 8.w,
              children: [
                Padding(
                  padding: const EdgeInsetsDirectional.only(top: 7),
                  child: Container(
                    width: 6,
                    height: 6,
                    decoration: BoxDecoration(
                      color: AppColors.primary,
                      borderRadius: BorderRadius.circular(3),
                    ),
                  ),
                ),
                Expanded(
                  child: Text(
                    text,
                    style: TextStyle(
                      fontSize: 12.5.sp,
                      height: 1.5,
                      color: _bodyText,
                    ),
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }
}

class _Labelled extends StatelessWidget {
  const _Labelled({required this.label, required this.child});

  final String label;
  final Widget child;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: 6,
    children: [
      Text.rich(
        TextSpan(
          children: [
            TextSpan(text: label),
            const TextSpan(
              text: ' *',
              style: TextStyle(color: AppColors.primary),
            ),
          ],
        ),
        style: TextStyle(
          fontSize: 13.sp,
          fontWeight: FontWeight.w600,
          color: _heading,
        ),
      ),
      child,
    ],
  );
}

class _AgreeRow extends StatelessWidget {
  const _AgreeRow({required this.checked, required this.onTap});

  final bool checked;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final label =
        'I understand my account and its data will be permanently deleted.'
            .tr();
    return Semantics(
      checked: checked,
      excludeSemantics: true,
      label: label,
      onTap: onTap,
      child: InkWell(
        onTap: onTap,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 10.w,
          children: [
            Padding(
              padding: const EdgeInsetsDirectional.only(top: 1),
              child: Container(
                key: const Key('delete-account-checkbox'),
                width: 18,
                height: 18,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: checked ? AppColors.primary : AppColors.background,
                  borderRadius: BorderRadius.circular(4),
                  border: checked
                      ? null
                      : Border.all(color: _checkBorder, width: 1.5),
                ),
                child: checked
                    ? SvgPicture.string(_checkIcon, width: 11, height: 11)
                    : null,
              ),
            ),
            Expanded(
              child: Text(
                label,
                style: TextStyle(
                  fontSize: 12.5.sp,
                  height: 1.5,
                  color: _bodyText,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Pinned white bar with the 48 high destructive pill (canvas).
class _DeleteFooter extends StatelessWidget {
  const _DeleteFooter({required this.label, required this.onPressed});

  final String label;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null;
    final bottom = MediaQuery.viewPaddingOf(context).bottom;
    return DecoratedBox(
      decoration: const BoxDecoration(
        color: AppColors.background,
        boxShadow: [
          BoxShadow(
            color: Color(0x12000000),
            blurRadius: 16,
            offset: Offset(0, -4),
          ),
        ],
      ),
      child: Padding(
        padding: EdgeInsetsDirectional.fromSTEB(
          16.w,
          12,
          16.w,
          bottom > 0 ? bottom : 28,
        ),
        child: Semantics(
          button: true,
          enabled: enabled,
          label: label,
          excludeSemantics: true,
          onTap: onPressed,
          child: Material(
            color: enabled ? _danger : _dangerDisabled,
            borderRadius: BorderRadius.circular(24),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: onPressed,
              child: SizedBox(
                height: 48,
                width: double.infinity,
                child: Center(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 15.sp,
                      fontWeight: FontWeight.w600,
                      color: AppColors.onPrimary,
                    ),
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

class _DeleteSkeleton extends StatelessWidget {
  const _DeleteSkeleton();

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: 12,
    children: const [
      SkeletonBox(height: 120, radius: 12),
      SkeletonBox(height: 140, radius: 12),
    ],
  );
}
