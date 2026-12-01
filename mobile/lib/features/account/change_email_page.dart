import 'dart:async';

import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api/api_failure.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/scale.dart';
import '../../core/ui/toaster.dart';
import '../../gen/account/models/me.dart';
import '../../shared/widgets/error_state.dart';
import '../../shared/widgets/skeleton_box.dart';
import '../auth/data/me_provider.dart';
import 'data/account_repository.dart';
import 'data/account_rules.dart';
import 'widgets/account_widgets.dart';

/// Change Email (website `profile/components/change-email.tsx`, its bottom
/// sheet as a page): new address plus the current password, or for accounts
/// without a password a code mailed to the current address; the change
/// completes through the link mailed to the new one.
class ChangeEmailPage extends ConsumerStatefulWidget {
  const ChangeEmailPage({super.key});

  @override
  ConsumerState<ChangeEmailPage> createState() => _ChangeEmailPageState();
}

class _ChangeEmailPageState extends ConsumerState<ChangeEmailPage> {
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _code = TextEditingController();

  Timer? _timer;
  int _countdown = 0;
  bool _sending = false;
  bool _submitting = false;

  /// Pending address as this page last learnt it: null follows the profile,
  /// empty is "cancelled", anything else was just requested.
  String? _localPending;

  @override
  void initState() {
    super.initState();
    // The pending change may have been confirmed or expired elsewhere.
    Future.microtask(() {
      if (mounted) ref.invalidate(meProvider);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _email.dispose();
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
      await _repo.sendEmailChallenge();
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

  bool _canConfirm(bool withPassword) =>
      !_submitting &&
      !_sending &&
      _email.text.trim().isNotEmpty &&
      (withPassword ? _password.text.isNotEmpty : _code.text.trim().isNotEmpty);

  Future<void> _confirm(bool withPassword) async {
    if (!_canConfirm(withPassword)) return;
    final email = _email.text.trim();
    if (!isValidEmail(email)) {
      _toast.error('Please enter a valid email address'.tr());
      return;
    }
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() => _submitting = true);
    try {
      final pending = await _repo.requestEmailChange(
        email: email,
        password: withPassword ? _password.text : null,
        code: withPassword ? null : _code.text.trim(),
      );
      if (!mounted) return;
      _email.clear();
      _password.clear();
      _code.clear();
      setState(() => _localPending = pending);
      ref.invalidate(meProvider);
      _toast.success('Check your email for a verification link'.tr());
    } on ApiFailure catch (failure) {
      if (!mounted || failure is CancelledFailure) return;
      _toast.error(
        failure.messageWithFallback(
          'Failed to change email Please try again'.tr(),
        ),
      );
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  Future<void> _pendingAction({required bool cancel}) async {
    if (_submitting) return;
    setState(() => _submitting = true);
    try {
      if (cancel) {
        await _repo.cancelEmailChange();
        if (!mounted) return;
        setState(() => _localPending = '');
        ref.invalidate(meProvider);
      } else {
        await _repo.resendEmailChange();
        if (!mounted) return;
        _toast.success('Verification email sent'.tr());
      }
    } on ApiFailure catch (failure) {
      if (!mounted || failure is CancelledFailure) return;
      _toast.error(
        failure.messageWithFallback(
          'Failed to change email Please try again'.tr(),
        ),
      );
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  String? _pendingFor(Me me) {
    final local = _localPending;
    if (local == null) return me.pendingEmail?.email;
    return local.isEmpty ? null : local;
  }

  @override
  Widget build(BuildContext context) {
    final profile = ref.watch(meProfileProvider);
    final me = profile.value;
    final title = 'Modify email address'.tr();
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
            const _EmailSkeleton()
          else
            Text(
              'No profile data available'.tr(),
              style: TextStyle(fontSize: 14.sp, color: AppColors.faint),
            ),
        ],
      );
    }

    final withPassword = hasPassword(me.hasPassword);
    final pending = _pendingFor(me);
    return AccountScaffold(
      title: title,
      spacing: 14,
      footer: AccountFooterButton(
        label: _submitting ? 'Submitting…'.tr() : 'Confirm'.tr(),
        onPressed: _canConfirm(withPassword)
            ? () => unawaited(_confirm(withPassword))
            : null,
      ),
      children: [
        AccountHint(
          'To improve your service experience and ensure account security, please bind a valid email address'
              .tr(),
        ),
        if (pending != null)
          _PendingBanner(
            email: pending,
            busy: _submitting,
            onResend: () => unawaited(_pendingAction(cancel: false)),
            onCancel: () => unawaited(_pendingAction(cancel: true)),
          ),
        AccountFormCard(
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 8.w,
              children: [
                Text(
                  'Old Email'.tr(),
                  style: TextStyle(fontSize: 14.sp, color: AppColors.ink),
                ),
                Directionality(
                  textDirection: TextDirection.ltr,
                  child: Text(
                    me.email,
                    style: TextStyle(
                      fontSize: 14.sp,
                      fontWeight: FontWeight.w700,
                      color: AppColors.ink,
                    ),
                  ),
                ),
              ],
            ),
            AccountField(
              label: 'New Email'.tr(),
              markColor: const Color(0xFFFF0000),
              child: AccountInput(
                controller: _email,
                hint: 'Please enter your new email address'.tr(),
                keyboardType: TextInputType.emailAddress,
                autofillHints: const [AutofillHints.email],
                textInputAction: TextInputAction.next,
                onChanged: (_) => setState(() {}),
              ),
            ),
            if (withPassword)
              AccountField(
                label: 'Current Password'.tr(),
                child: AccountInput(
                  controller: _password,
                  obscure: true,
                  autofillHints: const [AutofillHints.password],
                  textInputAction: TextInputAction.done,
                  onChanged: (_) => setState(() {}),
                  onSubmitted: () => unawaited(_confirm(withPassword)),
                ),
              )
            else
              AccountField(
                label: 'Verification Code'.tr(),
                markColor: const Color(0xFFFF0000),
                child: AccountCodeRow(
                  controller: _code,
                  countdown: _countdown,
                  sending: _sending,
                  disabled: _submitting,
                  onChanged: () => setState(() {}),
                  onGetCode: () => unawaited(_getCode()),
                ),
              ),
          ],
        ),
      ],
    );
  }
}

/// "Check your email for a verification link <address>" with Resend / Cancel.
class _PendingBanner extends StatelessWidget {
  const _PendingBanner({
    required this.email,
    required this.busy,
    required this.onResend,
    required this.onCancel,
  });

  final String email;
  final bool busy;
  final VoidCallback onResend;
  final VoidCallback onCancel;

  @override
  Widget build(BuildContext context) {
    final style = TextStyle(fontSize: 14.sp, height: 1.5, color: AppColors.ink);
    Widget action(String label, Color color, VoidCallback onTap) => Semantics(
      button: true,
      enabled: !busy,
      excludeSemantics: true,
      label: label,
      onTap: busy ? null : onTap,
      child: InkWell(
        onTap: busy ? null : onTap,
        child: Opacity(
          opacity: busy ? 0.5 : 1,
          child: Text(
            label,
            style: style.copyWith(
              color: color,
              decoration: TextDecoration.underline,
              decorationColor: color,
            ),
          ),
        ),
      ),
    );
    return Container(
      padding: EdgeInsets.all(14.w),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text.rich(
            TextSpan(
              children: [
                TextSpan(
                  text: '${'Check your email for a verification link'.tr()} ',
                ),
                TextSpan(
                  text: email,
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
              ],
            ),
            style: style,
          ),
          SizedBox(height: 10.w),
          Wrap(
            spacing: 16.w,
            runSpacing: 8.w,
            children: [
              action(
                'Resend verification email'.tr(),
                AppColors.primary,
                onResend,
              ),
              action('Cancel'.tr(), AppColors.ink, onCancel),
            ],
          ),
        ],
      ),
    );
  }
}

class _EmailSkeleton extends StatelessWidget {
  const _EmailSkeleton();

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: 12,
    children: const [
      SkeletonBox(height: 14, width: 260),
      SkeletonBox(height: 180, radius: 12),
    ],
  );
}
