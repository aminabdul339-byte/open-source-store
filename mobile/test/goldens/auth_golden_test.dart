import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:jiyun_app_client/features/auth/data/security_config.dart';
import 'package:jiyun_app_client/features/auth/forgot_password_page.dart';
import 'package:jiyun_app_client/features/auth/login_page.dart';
import 'package:jiyun_app_client/features/auth/register_page.dart';
import 'package:jiyun_app_client/features/auth/reset_password_page.dart';
import 'package:jiyun_app_client/features/auth/widgets/turnstile_field.dart';

import '../features/auth/auth_test_support.dart';
import 'golden_support.dart';

/// A static stand-in for the Turnstile WebView (300 x 65 box).
Widget _turnstileBox(TurnstileViewConfig config) => SizedBox(
  width: 300,
  height: 65,
  child: DecoratedBox(
    decoration: BoxDecoration(
      color: const Color(0xFFFAFAFA),
      border: Border.all(color: const Color(0xFFD0D0D0)),
      borderRadius: BorderRadius.circular(4),
    ),
  ),
);

Widget _page(Widget page, {SecurityConfig security = const SecurityConfig()}) {
  return ProviderScope(
    overrides: [
      securityConfigProvider.overrideWith((ref) async => security),
      turnstileViewBuilderProvider.overrideWithValue(_turnstileBox),
    ],
    child: page,
  );
}

const _widths390 = [390.0];
const _ltr = {'en': TextDirection.ltr};

void main() {
  const height = 844.0;

  // Login: 390 en + ar, and the narrow 320 en.
  for (final (widths, locales) in [
    (_widths390, goldenLocales),
    (const [320.0], _ltr),
  ]) {
    goldenSuite(
      'auth_login',
      [
        GoldenCase(
          'form + Turnstile',
          () => _page(const LoginPage(), security: turnstileOn),
        ),
        GoldenCase(
          'error banner',
          () => _page(
            const LoginPage(initialErrorBanner: 'Invalid email or password'),
          ),
        ),
        GoldenCase(
          'verified banner',
          () => _page(const LoginPage(verified: '1')),
        ),
        GoldenCase(
          'verify your email',
          () => _page(const LoginPage(initialPendingEmail: 'alex@example.com')),
        ),
      ],
      scenarioHeight: height,
      widths: widths,
      locales: locales,
    );
  }

  goldenSuite(
    'auth_register',
    [
      GoldenCase('form', () => _page(const RegisterPage())),
      GoldenCase(
        'verify your email',
        () => _page(const RegisterPage(initialSentEmail: 'alex@example.com')),
      ),
    ],
    scenarioHeight: height,
    widths: _widths390,
  );

  goldenSuite(
    'auth_forgot_password',
    [
      GoldenCase('form', () => _page(const ForgotPasswordPage())),
      GoldenCase(
        'check your email',
        () => _page(
          const ForgotPasswordPage(initialSentEmail: 'alex@example.com'),
          security: turnstileOn,
        ),
      ),
    ],
    scenarioHeight: height,
    widths: _widths390,
  );

  goldenSuite(
    'auth_reset_password',
    [
      GoldenCase('form', () => _page(const ResetPasswordPage(token: 't'))),
      GoldenCase(
        'invalid or expired link',
        () => _page(const ResetPasswordPage()),
      ),
    ],
    scenarioHeight: height,
    widths: _widths390,
  );
}
