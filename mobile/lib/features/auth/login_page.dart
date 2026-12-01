import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/navigation.dart';
import '../../app/router.dart';
import '../../core/api/api_failure.dart';
import '../../core/ui/toaster.dart';
import '../../shared/widgets/app_button_size.dart';
import '../../shared/widgets/primary_button.dart';
import '../../shared/widgets/secondary_button.dart';
import 'data/auth_repository.dart';
import 'data/security_config.dart';
import 'google_sign_in.dart';
import 'widgets/auth_scaffold.dart';
import 'widgets/auth_text_field.dart';
import 'widgets/auth_widgets.dart';
import 'widgets/turnstile_field.dart';

/// Sign in with email + password (canvas "Sign in", "Verify Your Email").
///
/// [verified] / [reset] / [error] are the query parameters the server and the
/// reset screen redirect with (`/login?verified=1`, `?reset=1`, `?error=…`).
/// After a successful sign-in the screen goes to `from`, or `/me`.
class LoginPage extends ConsumerStatefulWidget {
  const LoginPage({
    super.key,
    this.from,
    this.verified,
    this.reset,
    this.error,
    @visibleForTesting this.initialErrorBanner,
    @visibleForTesting this.initialPendingEmail,
  });

  /// Location to return to after signing in (validated before use).
  final String? from;

  final String? verified;
  final String? reset;
  final String? error;

  /// Start in a state, for golden tests.
  final String? initialErrorBanner;
  final String? initialPendingEmail;

  @override
  ConsumerState<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends ConsumerState<LoginPage> with CooldownState {
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _turnstile = TurnstileController();

  String? _token;
  late String? _errorBanner = widget.initialErrorBanner;
  late String? _pendingEmail = widget.initialPendingEmail;
  bool _submitting = false;
  bool _resending = false;

  @override
  void initState() {
    super.initState();
    _email.addListener(_rebuild);
    _password.addListener(_rebuild);
    if (_pendingEmail != null) startCooldown();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) ref.retrySecurityIfFailed();
    });
  }

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  void _rebuild() => setState(() {});

  void _onToken(String? token) {
    if (_token == token) return;
    // Also called while the widget is being torn down.
    if (mounted) {
      setState(() => _token = token);
    } else {
      _token = token;
    }
  }

  Toaster get _toast => ref.read(toasterProvider);

  Future<void> _submit() async {
    if (_submitting) return;
    final email = _email.text.trim();
    final password = _password.text;
    if (email.isEmpty || password.isEmpty) return;
    final gate = securityGate(
      ref.read(securityConfigProvider),
      TurnstileAction.login,
      _token,
    );
    if (gate.blocked) {
      _toast.error(
        'The check wasn’t completed Please try again to continue'.tr(),
      );
      return;
    }
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() {
      _submitting = true;
      _errorBanner = null;
    });
    try {
      final result = await ref
          .read(authRepositoryProvider)
          .signIn(email, password, turnstileToken: _token);
      if (!mounted) return;
      switch (result) {
        case SignInResult.signedIn:
          TextInput.finishAutofillContext();
          _toast.success('Signed in successfully'.tr());
          goAfterSignIn(context, from: widget.from);
        case SignInResult.emailNotVerified:
          _password.clear();
          setState(() => _pendingEmail = email);
          // The server just sent a verification email.
          startCooldown();
        case SignInResult.incomplete:
          setState(
            () => _errorBanner = 'Could not complete sign-in Please try again'
                .tr(),
          );
      }
    } on ApiFailure catch (failure) {
      if (!mounted || failure is CancelledFailure) return;
      setState(() => _errorBanner = failure.message);
    } finally {
      if (mounted) {
        setState(() => _submitting = false);
        // Tokens are single use, whatever the outcome.
        _turnstile.reset();
      }
    }
  }

  Future<void> _resend() async {
    final email = _pendingEmail;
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

  void _backToForm() {
    resetCooldown();
    setState(() {
      _pendingEmail = null;
      _errorBanner = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    return AuthScaffold(
      leading: AuthLeading.close,
      onLeading: () => popOrGo(context, '/'),
      child: _pendingEmail == null ? _form(context) : _pending(_pendingEmail!),
    );
  }

  Widget _banner() {
    if (_errorBanner != null) {
      return AuthBanner(kind: AuthBannerKind.error, text: _errorBanner!);
    }
    if (widget.error != null) {
      return AuthBanner(
        kind: AuthBannerKind.error,
        text: 'Invalid or expired link'.tr(),
      );
    }
    if (widget.reset == '1') {
      return AuthBanner(
        kind: AuthBannerKind.success,
        text: 'Your password has been reset Please log in again'.tr(),
      );
    }
    if (widget.verified == '1') {
      return AuthBanner(
        kind: AuthBannerKind.success,
        text: 'Your email address is verified'.tr(),
      );
    }
    return const SizedBox.shrink();
  }

  bool get _hasBanner =>
      _errorBanner != null ||
      widget.error != null ||
      widget.reset == '1' ||
      widget.verified == '1';

  Widget _form(BuildContext context) {
    final config = ref.watch(securityConfigProvider);
    final gate = securityGate(config, TurnstileAction.login, _token);
    final filled = _email.text.trim().isNotEmpty && _password.text.isNotEmpty;
    final canSubmit = filled && !gate.blocked && !gate.loading;
    final googleOn =
        kGoogleSignInAvailable && (config.value?.googleEnabled ?? false);
    return AutofillGroup(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AuthTitle(
            title: 'Welcome back'.tr(),
            subtitle: 'Sign in to continue shopping'.tr(),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 20,
            children: [
              if (_hasBanner) _banner(),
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
                textInputAction: TextInputAction.done,
                autofillHints: const [AutofillHints.password],
                onSubmitted: canSubmit ? _submit : null,
              ),
              Align(
                alignment: AlignmentDirectional.centerEnd,
                child: AuthLink(
                  label: 'Forgot password?'.tr(),
                  onTap: () => const ForgotPasswordRoute().push<void>(context),
                ),
              ),
              if (securitySectionVisible(config, TurnstileAction.login))
                AuthSecuritySection(
                  action: TurnstileAction.login,
                  controller: _turnstile,
                  onToken: _onToken,
                ),
              PrimaryButton(
                label: 'Login'.tr(),
                size: AppButtonSize.form,
                loading: _submitting || gate.loading,
                onPressed: canSubmit ? _submit : null,
              ),
              if (googleOn)
                // TODO(B2): start the native Google sign-in here.
                SecondaryButton(
                  label: 'Continue with Google'.tr(),
                  size: AppButtonSize.form,
                  onPressed: () {},
                ),
              AuthSwitchLine(
                prompt: "Don't have an account?".tr(),
                action: 'Sign Up'.tr(),
                onTap: () => const RegisterRoute().push<void>(context),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _pending(String email) {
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
            Center(
              child: AuthLink(label: 'Log In'.tr(), onTap: _backToForm),
            ),
          ],
        ),
      ],
    );
  }
}
