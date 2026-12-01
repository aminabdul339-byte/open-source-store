import 'dart:async';

import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/scale.dart';
import '../data/security_config.dart';
import 'turnstile_field.dart';

enum AuthBannerKind { error, success }

/// Canvas banner: red (error) or green (success) rounded strip.
class AuthBanner extends StatelessWidget {
  const AuthBanner({super.key, required this.kind, required this.text});

  final AuthBannerKind kind;
  final String text;

  @override
  Widget build(BuildContext context) {
    final error = kind == AuthBannerKind.error;
    return Semantics(
      liveRegion: true,
      container: true,
      child: Container(
        width: double.infinity,
        padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 12),
        decoration: BoxDecoration(
          color: error ? const Color(0xFFFEF2F2) : const Color(0xFFF0FDF4),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Text(
          text,
          style: TextStyle(
            fontSize: 14.sp,
            height: 1.45,
            color: error ? const Color(0xFFDC2626) : const Color(0xFF15803D),
          ),
        ),
      ),
    );
  }
}

/// Bold red 14 text button used for "Sign Up", "Log In", "Back to login".
class AuthLink extends StatelessWidget {
  const AuthLink({super.key, required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 14.sp,
            fontWeight: FontWeight.w700,
            color: AppColors.primary,
          ),
        ),
      ),
    );
  }
}

/// "Don't have an account?  Sign Up" style line.
class AuthSwitchLine extends StatelessWidget {
  const AuthSwitchLine({
    super.key,
    required this.prompt,
    required this.action,
    required this.onTap,
  });

  final String prompt;
  final String action;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      alignment: WrapAlignment.center,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 4,
      children: [
        Text(
          prompt,
          style: TextStyle(fontSize: 14.sp, color: AppColors.faint),
        ),
        AuthLink(label: action, onTap: onTap),
      ],
    );
  }
}

/// Email address in the grey box of the "check your email" states.
class AuthEmailBox extends StatelessWidget {
  const AuthEmailBox({super.key, required this.email});

  final String email;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 12),
      decoration: BoxDecoration(
        color: const Color(0xFFF9FAFB),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        email,
        textDirection: TextDirection.ltr,
        style: TextStyle(fontSize: 14.sp, color: AppColors.text),
      ),
    );
  }
}

/// Inline "service unavailable, Try again" note under a form.
class AuthRetryNote extends StatelessWidget {
  const AuthRetryNote({super.key, required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      liveRegion: true,
      container: true,
      child: Wrap(
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 6,
        children: [
          Text(
            'The service is temporarily unavailable Please try again'.tr(),
            style: TextStyle(fontSize: 14.sp, color: AppColors.primary),
          ),
          AuthLink(label: 'Try again'.tr(), onTap: onRetry),
        ],
      ),
    );
  }
}

/// What the security config means for one submit button.
class SecurityGate {
  const SecurityGate({required this.loading, required this.blocked});

  /// The config is still loading: show the button spinner.
  final bool loading;

  /// Turnstile is required and there is no token yet (or no site key).
  final bool blocked;
}

SecurityGate securityGate(
  AsyncValue<SecurityConfig> config,
  TurnstileAction action,
  String? token,
) {
  final value = config.value;
  final cfg = value ?? const SecurityConfig();
  return SecurityGate(
    loading: value == null && config.isLoading,
    blocked: cfg.requires(action) && (cfg.siteKey.isEmpty || token == null),
  );
}

/// Whether [AuthSecuritySection] has anything to show (so the caller can skip
/// its slot in a spaced column).
bool securitySectionVisible(
  AsyncValue<SecurityConfig> config,
  TurnstileAction action,
) {
  final cfg = config.value;
  return (cfg != null &&
          (cfg.showsWidget(action) || cfg.misconfigured(action))) ||
      (config.hasError && !config.isLoading);
}

/// Turnstile box, missing-site-key note and the config retry note.
class AuthSecuritySection extends ConsumerWidget {
  const AuthSecuritySection({
    super.key,
    required this.action,
    required this.controller,
    required this.onToken,
  });

  final TurnstileAction action;
  final TurnstileController controller;
  final ValueChanged<String?> onToken;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final config = ref.watch(securityConfigProvider);
    final cfg = config.value;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 12,
      children: [
        if (cfg != null && cfg.showsWidget(action))
          TurnstileField(
            siteKey: cfg.siteKey,
            controller: controller,
            onToken: onToken,
          ),
        if (cfg != null && cfg.misconfigured(action))
          Text(
            'The security check couldn’t load Check your connection, then try again'
                .tr(),
            style: TextStyle(fontSize: 14.sp, color: AppColors.primary),
          ),
        if (config.hasError && !config.isLoading)
          AuthRetryNote(onRetry: () => ref.invalidate(securityConfigProvider)),
      ],
    );
  }
}

/// "Resend … (60s)" countdown shared by the verify-email and reset-email
/// screens.
mixin CooldownState<T extends StatefulWidget> on State<T> {
  static const cooldownSeconds = 60;

  Timer? _cooldownTimer;
  int cooldown = 0;

  void startCooldown() {
    _cooldownTimer?.cancel();
    setState(() => cooldown = cooldownSeconds);
    _cooldownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      setState(() => cooldown = cooldown - 1);
      if (cooldown <= 0) timer.cancel();
    });
  }

  void resetCooldown() {
    _cooldownTimer?.cancel();
    if (mounted) setState(() => cooldown = 0);
  }

  /// `Resend email (59s)` while counting down, else the plain [label].
  String cooldownLabel(String label) =>
      cooldown > 0 ? '$label (${cooldown}s)' : label;

  @override
  void dispose() {
    _cooldownTimer?.cancel();
    super.dispose();
  }
}
