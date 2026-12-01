import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/navigation.dart';
import '../../core/api/api_failure.dart';
import '../../core/ui/toaster.dart';
import '../../shared/widgets/app_button_size.dart';
import '../../shared/widgets/primary_button.dart';
import 'data/auth_repository.dart';
import 'data/security_config.dart';
import 'widgets/auth_scaffold.dart';
import 'widgets/auth_text_field.dart';
import 'widgets/auth_widgets.dart';
import 'widgets/turnstile_field.dart';

/// Request a password-reset email (canvas "Forgot password" and "Check your
/// email").
class ForgotPasswordPage extends ConsumerStatefulWidget {
  const ForgotPasswordPage({
    super.key,
    @visibleForTesting this.initialSentEmail,
  });

  /// Start in the "check your email" state, for golden tests.
  final String? initialSentEmail;

  @override
  ConsumerState<ForgotPasswordPage> createState() => _ForgotPasswordPageState();
}

class _ForgotPasswordPageState extends ConsumerState<ForgotPasswordPage>
    with CooldownState {
  final _email = TextEditingController();
  final _turnstile = TurnstileController();

  String? _token;
  late String? _sentEmail = widget.initialSentEmail;
  bool _submitting = false;

  @override
  void initState() {
    super.initState();
    _email.addListener(_rebuild);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) ref.retrySecurityIfFailed();
    });
  }

  @override
  void dispose() {
    _email.dispose();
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

  /// Sends the email; [first] switches to the "sent" state and starts the
  /// resend cooldown, a resend only restarts the cooldown.
  Future<void> _send(String email, {required bool first}) async {
    if (_submitting) return;
    final gate = securityGate(
      ref.read(securityConfigProvider),
      TurnstileAction.reset,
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
      await ref
          .read(authRepositoryProvider)
          .requestPasswordReset(email, turnstileToken: _token);
      if (!mounted) return;
      if (first) setState(() => _sentEmail = email);
      startCooldown();
      _toast.success('Password reset email sent'.tr());
    } on ApiFailure catch (failure) {
      if (!mounted || failure is CancelledFailure) return;
      _toast.error(
        failure.messageWithFallback(
          'Failed to send reset email Please try again'.tr(),
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _submitting = false);
        _turnstile.reset();
      }
    }
  }

  void _submit() {
    final email = _email.text.trim();
    if (email.isEmpty) return;
    _send(email, first: true);
  }

  @override
  Widget build(BuildContext context) {
    final config = ref.watch(securityConfigProvider);
    final gate = securityGate(config, TurnstileAction.reset, _token);
    final sent = _sentEmail;
    return AuthScaffold(
      leading: AuthLeading.back,
      onLeading: () => popOrGo(context, '/login'),
      child: sent == null ? _form(config, gate) : _sentView(config, gate, sent),
    );
  }

  Widget _security(AsyncValue<SecurityConfig> config) => AuthSecuritySection(
    action: TurnstileAction.reset,
    controller: _turnstile,
    onToken: _onToken,
  );

  Widget _form(AsyncValue<SecurityConfig> config, SecurityGate gate) {
    final canSubmit = _email.text.trim().isNotEmpty && !gate.blocked;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AuthTitle(
          title: 'Forgot password'.tr(),
          subtitle: 'Please enter the email connected to your account'.tr(),
        ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 20,
          children: [
            AuthTextField(
              controller: _email,
              hint: 'Email'.tr(),
              keyboardType: TextInputType.emailAddress,
              textInputAction: TextInputAction.done,
              autofillHints: const [AutofillHints.email],
              onSubmitted: canSubmit ? _submit : null,
            ),
            if (securitySectionVisible(config, TurnstileAction.reset))
              _security(config),
            PrimaryButton(
              label: 'Reset Password'.tr(),
              size: AppButtonSize.form,
              loading: _submitting || gate.loading,
              onPressed: canSubmit ? _submit : null,
            ),
            Center(
              child: AuthLink(
                label: 'Back to login'.tr(),
                onTap: () => popOrGo(context, '/login'),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _sentView(
    AsyncValue<SecurityConfig> config,
    SecurityGate gate,
    String email,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AuthTitle(
          title: 'Check your email'.tr(),
          subtitle: 'We sent a password reset link to'.tr(),
        ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 20,
          children: [
            AuthEmailBox(email: email),
            Text(
              'The link is valid for 1 hour'.tr(),
              style: const TextStyle(fontSize: 14, color: Color(0xFF999999)),
            ),
            if (securitySectionVisible(config, TurnstileAction.reset))
              _security(config),
            PrimaryButton(
              label: cooldownLabel('Resend email'.tr()),
              size: AppButtonSize.form,
              loading: _submitting || gate.loading,
              onPressed: cooldown > 0 || gate.blocked
                  ? null
                  : () => _send(email, first: false),
            ),
            Center(
              child: AuthLink(
                label: 'Back to login'.tr(),
                onTap: () => popOrGo(context, '/login'),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
