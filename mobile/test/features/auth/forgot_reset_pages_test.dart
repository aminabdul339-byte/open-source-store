import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jiyun_app_client/core/api/api_failure.dart';
import 'package:jiyun_app_client/features/auth/forgot_password_page.dart';
import 'package:jiyun_app_client/features/auth/reset_password_page.dart';
import 'package:jiyun_app_client/shared/widgets/primary_button.dart';
import 'package:mocktail/mocktail.dart';

import 'auth_test_support.dart';

Finder _field(int index) => find.byType(TextField).at(index);

bool _enabled(WidgetTester tester) =>
    tester.widget<PrimaryButton>(find.byType(PrimaryButton)).onPressed != null;

void _stubReset(AuthHarness h) => when(
  () => h.repo.requestPasswordReset(
    any(),
    turnstileToken: any(named: 'turnstileToken'),
  ),
).thenAnswer((_) async {});

void main() {
  late AuthHarness h;

  setUp(() => h = AuthHarness());

  group('ForgotPasswordPage', () {
    testWidgets('sends the email, then shows the sent state with cooldown', (
      tester,
    ) async {
      _stubReset(h);
      await tester.pumpWidget(h.app(const ForgotPasswordPage()));
      await tester.pumpAndSettle();
      expect(find.text('Forgot password'), findsOneWidget);
      expect(_enabled(tester), isFalse);

      await tester.enterText(_field(0), ' a@b.co ');
      await tester.pump();
      expect(_enabled(tester), isTrue);
      await tester.tap(find.byType(PrimaryButton));
      await tester.pump();

      verify(() => h.repo.requestPasswordReset('a@b.co', turnstileToken: null))
          .called(1);
      expect(h.toaster.messages, ['success: Password reset email sent']);
      expect(find.text('Check your email'), findsOneWidget);
      expect(find.text('We sent a password reset link to'), findsOneWidget);
      expect(find.text('a@b.co'), findsOneWidget);
      expect(find.text('The link is valid for 1 hour'), findsOneWidget);
      expect(find.text('Resend email (60s)'), findsOneWidget);
      expect(_enabled(tester), isFalse);

      await tester.pump(const Duration(seconds: 59));
      expect(find.text('Resend email (1s)'), findsOneWidget);
      await tester.pump(const Duration(seconds: 1));
      expect(find.text('Resend email'), findsOneWidget);
      expect(_enabled(tester), isTrue);

      await tester.ensureVisible(find.byType(PrimaryButton));
      await tester.tap(find.byType(PrimaryButton));
      await tester.pump();
      // One more call (mocktail does not count the already verified one).
      verify(() => h.repo.requestPasswordReset('a@b.co', turnstileToken: null))
          .called(1);
      expect(find.text('Resend email (60s)'), findsOneWidget);
    });

    testWidgets('a failure toasts and keeps the form', (tester) async {
      when(
        () => h.repo.requestPasswordReset(
          any(),
          turnstileToken: any(named: 'turnstileToken'),
        ),
      ).thenThrow(const NetworkFailure());
      await tester.pumpWidget(h.app(const ForgotPasswordPage()));
      await tester.pumpAndSettle();
      await tester.enterText(_field(0), 'a@b.co');
      await tester.pump();
      await tester.tap(find.byType(PrimaryButton));
      await tester.pump();

      expect(h.toaster.messages, [
        'error: Failed to send reset email. Please try again',
      ]);
      expect(find.text('Forgot password'), findsOneWidget);
    });

    testWidgets('Turnstile is required for reset when the server says so', (
      tester,
    ) async {
      h = AuthHarness(security: turnstileOn);
      _stubReset(h);
      await tester.pumpWidget(h.app(const ForgotPasswordPage()));
      await tester.pumpAndSettle();
      await tester.enterText(_field(0), 'a@b.co');
      await tester.pump();
      expect(_enabled(tester), isFalse);

      await tester.tap(find.byKey(const Key('fake-turnstile')));
      await tester.pump();
      expect(_enabled(tester), isTrue);
      await tester.tap(find.byType(PrimaryButton));
      await tester.pump();
      verify(
        () => h.repo.requestPasswordReset('a@b.co', turnstileToken: 'ts-token'),
      ).called(1);
      // Sent state shows the widget again for the resend.
      await tester.pump(const Duration(seconds: 60));
      expect(find.byKey(const Key('fake-turnstile')), findsOneWidget);
    });
  });

  group('ResetPasswordPage', () {
    testWidgets('missing token shows the invalid / expired state', (
      tester,
    ) async {
      await tester.pumpWidget(h.app(const ResetPasswordPage()));
      await tester.pumpAndSettle();
      expect(find.text('Invalid or expired link'), findsOneWidget);
      expect(find.text('Forgot password?'), findsOneWidget);
      expect(find.byType(TextField), findsNothing);
    });

    testWidgets('error=INVALID_TOKEN shows the invalid state', (tester) async {
      await tester.pumpWidget(
        h.app(const ResetPasswordPage(token: 't', error: 'INVALID_TOKEN')),
      );
      await tester.pumpAndSettle();
      expect(find.text('Invalid or expired link'), findsOneWidget);
    });

    testWidgets('validates length and match before calling the API', (
      tester,
    ) async {
      await tester.pumpWidget(h.app(const ResetPasswordPage(token: 'tok')));
      await tester.pumpAndSettle();

      await tester.enterText(_field(0), 'short');
      await tester.enterText(_field(1), 'short');
      await tester.tap(find.byType(PrimaryButton));
      await tester.pump();
      await tester.enterText(_field(0), 'long-enough-1');
      await tester.enterText(_field(1), 'long-enough-2');
      await tester.tap(find.byType(PrimaryButton));
      await tester.pump();

      expect(h.toaster.messages, [
        'error: Password must be at least 8 characters',
        'error: Passwords do not match',
      ]);
      verifyNever(() => h.repo.resetPassword(any(), any()));
    });

    testWidgets('a rejected token switches to the invalid state', (
      tester,
    ) async {
      when(() => h.repo.resetPassword(any(), any())).thenThrow(
        const ServerFailure(
          statusCode: 400,
          code: 'INVALID_TOKEN',
          serverMessage: 'Invalid token',
        ),
      );
      await tester.pumpWidget(h.app(const ResetPasswordPage(token: 'used')));
      await tester.pumpAndSettle();
      await tester.enterText(_field(0), 'long-enough-1');
      await tester.enterText(_field(1), 'long-enough-1');
      await tester.tap(find.byType(PrimaryButton));
      await tester.pump();

      verify(() => h.repo.resetPassword('used', 'long-enough-1')).called(1);
      expect(find.text('Invalid or expired link'), findsOneWidget);
      expect(h.toaster.messages, isEmpty);
    });

    testWidgets('other failures are toasted', (tester) async {
      when(() => h.repo.resetPassword(any(), any()))
          .thenThrow(const NetworkFailure());
      await tester.pumpWidget(h.app(const ResetPasswordPage(token: 'tok')));
      await tester.pumpAndSettle();
      await tester.enterText(_field(0), 'long-enough-1');
      await tester.enterText(_field(1), 'long-enough-1');
      await tester.tap(find.byType(PrimaryButton));
      await tester.pump();
      expect(h.toaster.messages, [
        'error: Failed to reset password. Please try again',
      ]);
    });
  });
}
