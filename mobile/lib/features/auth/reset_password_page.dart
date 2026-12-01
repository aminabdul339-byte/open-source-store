import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/navigation.dart';
import '../../app/router.dart';
import '../../core/api/api_failure.dart';
import '../../core/ui/toaster.dart';
import '../../shared/widgets/app_button_size.dart';
import '../../shared/widgets/primary_button.dart';
import 'data/auth_repository.dart';
import 'widgets/auth_scaffold.dart';
import 'widgets/auth_text_field.dart';
import 'widgets/auth_widgets.dart';

const _minPasswordLength = 8;
const _maxPasswordLength = 128;

/// Better Auth's code for a bad / expired / used reset token.
const invalidTokenCode = 'INVALID_TOKEN';

/// Set a new password from the emailed link (`/auth/reset-password?token=…`).
/// The server redirects here with `?error=INVALID_TOKEN` when the link is bad.
class ResetPasswordPage extends ConsumerStatefulWidget {
  const ResetPasswordPage({super.key, this.token, this.error});

  /// One-time reset token from the email link. Not a session token; never log
  /// or store it.
  final String? token;
  final String? error;

  @override
  ConsumerState<ResetPasswordPage> createState() => _ResetPasswordPageState();
}

class _ResetPasswordPageState extends ConsumerState<ResetPasswordPage> {
  final _password = TextEditingController();
  final _confirm = TextEditingController();

  bool _submitting = false;
  bool _tokenRejected = false;

  @override
  void dispose() {
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  String get _token => widget.token?.trim() ?? '';

  bool get _invalid =>
      _token.isEmpty || widget.error == invalidTokenCode || _tokenRejected;

  Toaster get _toast => ref.read(toasterProvider);

  Future<void> _submit() async {
    if (_submitting) return;
    final password = _password.text;
    if (password.length < _minPasswordLength) {
      _toast.error('Password must be at least 8 characters'.tr());
      return;
    }
    if (password != _confirm.text) {
      _toast.error('Passwords do not match'.tr());
      return;
    }
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() => _submitting = true);
    try {
      await ref.read(authRepositoryProvider).resetPassword(_token, password);
      if (!mounted) return;
      const LoginRoute(reset: '1').go(context);
    } on ApiFailure catch (failure) {
      if (!mounted || failure is CancelledFailure) return;
      if (failure is ServerFailure && failure.code == invalidTokenCode) {
        // Used or expired in the meantime: same state as a bad link.
        setState(() => _tokenRejected = true);
      } else {
        _toast.error(
          failure.messageWithFallback(
            'Failed to reset password Please try again'.tr(),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AuthScaffold(
      leading: AuthLeading.back,
      onLeading: () => popOrGo(context, '/login'),
      child: _invalid ? _invalidView(context) : _form(context),
    );
  }

  Widget _invalidView(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AuthTitle(title: 'Invalid or expired link'.tr()),
        AuthLink(
          label: 'Forgot password?'.tr(),
          onTap: () => const ForgotPasswordRoute().go(context),
        ),
      ],
    );
  }

  Widget _form(BuildContext context) {
    return AutofillGroup(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AuthTitle(
            title: 'Reset Password'.tr(),
            subtitle: 'Please enter and confirm your new password'.tr(),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 20,
            children: [
              AuthTextField(
                controller: _password,
                hint: 'New Password'.tr(),
                obscure: true,
                maxLength: _maxPasswordLength,
                textInputAction: TextInputAction.next,
                autofillHints: const [AutofillHints.newPassword],
              ),
              AuthTextField(
                controller: _confirm,
                hint: 'Confirm Password'.tr(),
                obscure: true,
                maxLength: _maxPasswordLength,
                textInputAction: TextInputAction.done,
                autofillHints: const [AutofillHints.newPassword],
                onSubmitted: _submit,
              ),
              PrimaryButton(
                label: 'Reset Password'.tr(),
                size: AppButtonSize.form,
                loading: _submitting,
                onPressed: _submit,
              ),
              Center(
                child: AuthLink(
                  label: 'Back to login'.tr(),
                  onTap: () => const LoginRoute().go(context),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
