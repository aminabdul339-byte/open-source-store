import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../app/navigation.dart';
import '../../app/router.dart';
import '../../core/api/api_failure.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/scale.dart';
import '../../core/ui/toaster.dart';
import '../../shared/widgets/app_button_size.dart';
import '../../shared/widgets/primary_button.dart';
import 'data/auth_repository.dart';
import 'data/security_config.dart';
import 'widgets/auth_scaffold.dart';
import 'widgets/auth_text_field.dart';
import 'widgets/auth_widgets.dart';
import 'widgets/turnstile_field.dart';

/// Website agreements linked from the sign-up checkbox (`/blog/<slug>`).
const registrationAgreementSlug = 'registration-agreement';
const userStatementSlug = 'user-statement';

const _minPasswordLength = 8;

const _checkIcon =
    '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" '
    'stroke="#FFFFFF" stroke-width="3.6" stroke-linecap="round" '
    'stroke-linejoin="round"><path d="m5 12 5 5 9-10"/></svg>';

/// Create account (canvas "Create Account" and its "Verify Your Email" state).
class RegisterPage extends ConsumerStatefulWidget {
  const RegisterPage({super.key, @visibleForTesting this.initialSentEmail});

  /// Start in the verify-your-email state, for golden tests.
  final String? initialSentEmail;

  @override
  ConsumerState<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends ConsumerState<RegisterPage>
    with CooldownState {
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  final _turnstile = TurnstileController();
  late final TapGestureRecognizer _agreeTap;
  late final TapGestureRecognizer _registrationTap;
  late final TapGestureRecognizer _statementTap;

  String? _token;
  late String? _sentEmail = widget.initialSentEmail;
  bool _agreed = false;
  bool _submitting = false;
  bool _resending = false;

  @override
  void initState() {
    super.initState();
    _password.addListener(_rebuild);
    if (_sentEmail != null) startCooldown();
    _agreeTap = TapGestureRecognizer()
      ..onTap = () => setState(() => _agreed = !_agreed);
    _registrationTap = TapGestureRecognizer()
      ..onTap = () =>
          AgreementRoute(slug: registrationAgreementSlug).push<void>(context);
    _statementTap = TapGestureRecognizer()
      ..onTap = () =>
          AgreementRoute(slug: userStatementSlug).push<void>(context);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) ref.retrySecurityIfFailed();
    });
  }

  @override
  void dispose() {
    _agreeTap.dispose();
    _registrationTap.dispose();
    _statementTap.dispose();
    for (final c in [_name, _email, _password, _confirm]) {
      c.dispose();
    }
    super.dispose();
  }

  void _rebuild() => setState(() {});

  void _onToken(String? token) {
    if (_token == token) return;
    if (mounted) {
      setState(() => _token = token);
    } else {
      _token = token;
    }
  }

  Toaster get _toast => ref.read(toasterProvider);

  Future<void> _submit() async {
    if (_submitting) return;
    final name = _name.text.trim();
    final email = _email.text.trim();
    final password = _password.text;
    if (name.isEmpty || email.isEmpty || password.isEmpty) return;
    if (password.length < _minPasswordLength) {
      _toast.error('Password must be at least 8 characters'.tr());
      return;
    }
    if (password != _confirm.text) {
      _toast.error('Passwords do not match'.tr());
      return;
    }
    if (!_agreed) {
      _toast.error('Please agree to the terms'.tr());
      return;
    }
    final gate = securityGate(
      ref.read(securityConfigProvider),
      TurnstileAction.register,
      _token,
    );
    if (gate.blocked) {
      _toast.error(
        'The check wasn’t completed Please try again to continue'.tr(),
      );
      return;
    }
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() => _submitting = true);
    try {
      final result = await ref
          .read(authRepositoryProvider)
          .signUp(name, email, password, turnstileToken: _token);
      if (!mounted) return;
      _password.clear();
      _confirm.clear();
      switch (result) {
        case SignUpResult.signedIn:
          TextInput.finishAutofillContext();
          _toast.success('Signed in successfully'.tr());
          goAfterSignIn(context);
        case SignUpResult.verificationRequired:
          setState(() => _sentEmail = email);
          // The server just sent a verification email.
          startCooldown();
          _toast.success('Verification email sent'.tr());
      }
    } on ApiFailure catch (failure) {
      if (!mounted || failure is CancelledFailure) return;
      _toast.error(failure.message);
    } finally {
      if (mounted) {
        setState(() => _submitting = false);
        _turnstile.reset();
      }
    }
  }

  Future<void> _resend() async {
    final email = _sentEmail;
    if (email == null || _resending || cooldown > 0) return;
    setState(() => _resending = true);
    try {
      await ref.read(authRepositoryProvider).sendVerificationEmail(email);
      if (!mounted) return;
      startCooldown();
      _toast.success('Verification email sent'.tr());
    } on ApiFailure catch (failure) {
      if (!mounted || failure is CancelledFailure) return;
      _toast.error(
        failure.messageWithFallback(
          'Failed to send verification code Please try again'.tr(),
        ),
      );
    } finally {
      if (mounted) setState(() => _resending = false);
    }
  }

  void _toLogin() => popOrGo(context, '/login');

  @override
  Widget build(BuildContext context) {
    return AuthScaffold(
      leading: AuthLeading.back,
      onLeading: () => popOrGo(context, '/login'),
      child: _sentEmail == null ? _form(context) : _sent(_sentEmail!),
    );
  }

  Widget _form(BuildContext context) {
    final config = ref.watch(securityConfigProvider);
    final gate = securityGate(config, TurnstileAction.register, _token);
    final shortPassword =
        _password.text.isNotEmpty && _password.text.length < _minPasswordLength;
    return AutofillGroup(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AuthTitle(
            title: 'Create Account'.tr(),
            subtitle: 'Join us to start shopping worldwide'.tr(),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 18,
            children: [
              AuthTextField(
                controller: _name,
                hint: 'Name'.tr(),
                ltr: false,
                keyboardType: TextInputType.name,
                textCapitalization: TextCapitalization.words,
                textInputAction: TextInputAction.next,
                autofillHints: const [AutofillHints.name],
              ),
              AuthTextField(
                controller: _email,
                hint: 'Email'.tr(),
                keyboardType: TextInputType.emailAddress,
                textInputAction: TextInputAction.next,
                autofillHints: const [AutofillHints.email],
              ),
              AuthTextField(
                controller: _password,
                hint: 'password'.tr(),
                obscure: true,
                maxLength: 128,
                textInputAction: TextInputAction.next,
                autofillHints: const [AutofillHints.newPassword],
              ),
              Padding(
                padding: EdgeInsetsDirectional.only(start: 2, top: 0.w),
                child: Transform.translate(
                  offset: const Offset(0, -6),
                  child: Text(
                    'At least 8 characters'.tr(),
                    style: TextStyle(
                      fontSize: 11.5.sp,
                      color: shortPassword
                          ? AppColors.primary
                          : AppColors.subtle,
                    ),
                  ),
                ),
              ),
              AuthTextField(
                controller: _confirm,
                hint: 'Confirm Password'.tr(),
                obscure: true,
                maxLength: 128,
                textInputAction: TextInputAction.done,
                autofillHints: const [AutofillHints.newPassword],
                onSubmitted: _submit,
              ),
              _agreement(),
              if (securitySectionVisible(config, TurnstileAction.register))
                AuthSecuritySection(
                  action: TurnstileAction.register,
                  controller: _turnstile,
                  onToken: _onToken,
                ),
              PrimaryButton(
                label: 'Sign Up'.tr(),
                size: AppButtonSize.form,
                loading: _submitting || gate.loading,
                onPressed: gate.blocked ? null : _submit,
              ),
              AuthSwitchLine(
                prompt: 'Already have an account?'.tr(),
                action: 'Log In'.tr(),
                onTap: _toLogin,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _agreement() {
    final linkStyle = TextStyle(
      fontWeight: FontWeight.w700,
      color: AppColors.primary,
    );
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Semantics(
          checked: _agreed,
          label: 'I have read and agreed to the'.tr(),
          excludeSemantics: true,
          onTap: () => setState(() => _agreed = !_agreed),
          child: GestureDetector(
            key: const Key('register-agree'),
            behavior: HitTestBehavior.opaque,
            onTap: () => setState(() => _agreed = !_agreed),
            child: Padding(
              padding: EdgeInsetsDirectional.only(end: 6.w, bottom: 8, top: 5),
              child: Container(
                width: 18.w,
                height: 18.w,
                decoration: BoxDecoration(
                  color: _agreed ? AppColors.primary : AppColors.background,
                  borderRadius: BorderRadius.circular(4),
                  border: _agreed
                      ? null
                      : Border.all(color: const Color(0xFFC9CDD4), width: 1.5),
                ),
                alignment: Alignment.center,
                child: _agreed
                    ? SvgPicture.string(_checkIcon, width: 11.w, height: 11.w)
                    : null,
              ),
            ),
          ),
        ),
        Expanded(
          child: Text.rich(
            TextSpan(
              style: TextStyle(
                fontSize: 13.sp,
                height: 1.5,
                color: AppColors.captionStrong,
              ),
              children: [
                TextSpan(
                  text: 'I have read and agreed to the'.tr(),
                  recognizer: _agreeTap,
                ),
                const TextSpan(text: ' '),
                TextSpan(
                  text: 'Registration Agreement'.tr(),
                  style: linkStyle,
                  recognizer: _registrationTap,
                ),
                TextSpan(text: ' ${'and'.tr()} '),
                TextSpan(
                  text: 'User Statement'.tr(),
                  style: linkStyle,
                  recognizer: _statementTap,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _sent(String email) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AuthTitle(
          title: 'Verify Your Email'.tr(),
          subtitle: 'Check your email for a verification link'.tr(),
        ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 20,
          children: [
            AuthEmailBox(email: email),
            PrimaryButton(
              label: cooldownLabel('Resend verification email'.tr()),
              size: AppButtonSize.form,
              loading: _resending,
              onPressed: cooldown > 0 ? null : _resend,
            ),
            AuthSwitchLine(
              prompt: 'Already have an account?'.tr(),
              action: 'Log In'.tr(),
              onTap: _toLogin,
            ),
          ],
        ),
      ],
    );
  }
}
