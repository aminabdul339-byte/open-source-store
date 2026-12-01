import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jiyun_app_client/core/api/api_failure.dart';
import 'package:jiyun_app_client/features/auth/data/auth_repository.dart';
import 'package:jiyun_app_client/features/auth/data/security_config.dart';
import 'package:jiyun_app_client/features/auth/login_page.dart';
import 'package:jiyun_app_client/shared/widgets/primary_button.dart';
import 'package:mocktail/mocktail.dart';

import 'auth_test_support.dart';

Finder _field(int index) => find.byType(TextField).at(index);

bool _loginEnabled(WidgetTester tester) =>
    tester.widget<PrimaryButton>(find.byType(PrimaryButton)).onPressed != null;

Future<void> _fill(WidgetTester tester) async {
  await tester.enterText(_field(0), 'a@b.co');
  await tester.enterText(_field(1), 'secret-pass');
  await tester.pump();
}

Future<void> _tapLogin(WidgetTester tester) async {
  await tester.tap(find.byType(PrimaryButton));
  await tester.pump();
}

void main() {
  late AuthHarness h;

  setUp(() => h = AuthHarness());

  group('form', () {
    testWidgets('Login stays disabled until email and password are filled', (
      tester,
    ) async {
      await tester.pumpWidget(h.app(const LoginPage()));
      await tester.pumpAndSettle();

      expect(find.text('Welcome back'), findsOneWidget);
      expect(_loginEnabled(tester), isFalse);

      await tester.enterText(_field(0), 'a@b.co');
      await tester.pump();
      expect(_loginEnabled(tester), isFalse);

      await tester.enterText(_field(1), 'secret-pass');
      await tester.pump();
      expect(_loginEnabled(tester), isTrue);
    });

    testWidgets('submits trimmed credentials and shows the success toast', (
      tester,
    ) async {
      when(
        () => h.repo.signIn(
          any(),
          any(),
          turnstileToken: any(named: 'turnstileToken'),
        ),
      ).thenAnswer((_) async => SignInResult.signedIn);
      await tester.pumpWidget(h.app(const LoginPage()));
      await tester.pumpAndSettle();

      await tester.enterText(_field(0), '  a@b.co ');
      await tester.enterText(_field(1), 'secret-pass');
      await tester.pump();
      await _tapLogin(tester);

      verify(() => h.repo.signIn('a@b.co', 'secret-pass', turnstileToken: null))
          .called(1);
      expect(h.toaster.messages, ['success: Signed in successfully']);
    });

    testWidgets('a second tap while submitting is ignored', (tester) async {
      final pending = Completer<SignInResult>();
      when(
        () => h.repo.signIn(
          any(),
          any(),
          turnstileToken: any(named: 'turnstileToken'),
        ),
      ).thenAnswer((_) => pending.future);
      await tester.pumpWidget(h.app(const LoginPage()));
      await tester.pumpAndSettle();
      await _fill(tester);

      await _tapLogin(tester);
      expect(
        tester.widget<PrimaryButton>(find.byType(PrimaryButton)).loading,
        isTrue,
      );
      await _tapLogin(tester);
      verify(
        () => h.repo.signIn(
          any(),
          any(),
          turnstileToken: any(named: 'turnstileToken'),
        ),
      ).called(1);

      pending.complete(SignInResult.signedIn);
      await tester.pump();
    });

    testWidgets('a failed sign-in shows the server message in a banner', (
      tester,
    ) async {
      when(
        () => h.repo.signIn(
          any(),
          any(),
          turnstileToken: any(named: 'turnstileToken'),
        ),
      ).thenThrow(
        const UnauthorizedFailure(serverMessage: 'Invalid email or password'),
      );
      await tester.pumpWidget(h.app(const LoginPage()));
      await tester.pumpAndSettle();
      await _fill(tester);
      await _tapLogin(tester);
      await tester.pump();

      expect(find.text('Invalid email or password'), findsOneWidget);
      expect(_loginEnabled(tester), isTrue);
    });

    testWidgets('a closed account shows the server message in the banner', (
      tester,
    ) async {
      when(
        () => h.repo.signIn(
          any(),
          any(),
          turnstileToken: any(named: 'turnstileToken'),
        ),
      ).thenThrow(
        const ServerFailure(
          statusCode: 403,
          code: 'ACCOUNT_CLOSED',
          serverMessage: 'This account has been closed',
        ),
      );
      await tester.pumpWidget(h.app(const LoginPage()));
      await tester.pumpAndSettle();
      await _fill(tester);
      await _tapLogin(tester);
      await tester.pump();

      expect(find.text('This account has been closed'), findsOneWidget);
    });

    testWidgets('an incomplete sign-in shows the canvas error banner', (
      tester,
    ) async {
      when(
        () => h.repo.signIn(
          any(),
          any(),
          turnstileToken: any(named: 'turnstileToken'),
        ),
      ).thenAnswer((_) async => SignInResult.incomplete);
      await tester.pumpWidget(h.app(const LoginPage()));
      await tester.pumpAndSettle();
      await _fill(tester);
      await _tapLogin(tester);
      await tester.pump();

      expect(
        find.text('Could not complete sign-in. Please try again'),
        findsOneWidget,
      );
    });

    testWidgets('banners from the query parameters', (tester) async {
      await tester.pumpWidget(h.app(const LoginPage(verified: '1')));
      await tester.pumpAndSettle();
      expect(find.text('Your email address is verified'), findsOneWidget);

      await tester.pumpWidget(h.app(const LoginPage(reset: '1')));
      await tester.pumpAndSettle();
      expect(
        find.text('Your password has been reset. Please log in again'),
        findsOneWidget,
      );

      await tester.pumpWidget(h.app(const LoginPage(error: 'invalid_token')));
      await tester.pumpAndSettle();
      expect(find.text('Invalid or expired link'), findsOneWidget);
    });

    testWidgets('no Google button while the hook is off', (tester) async {
      await tester.pumpWidget(h.app(const LoginPage()));
      await tester.pumpAndSettle();
      expect(find.text('Continue with Google'), findsNothing);
    });
  });

  group('pending verification', () {
    Future<void> toPending(WidgetTester tester) async {
      when(
        () => h.repo.signIn(
          any(),
          any(),
          turnstileToken: any(named: 'turnstileToken'),
        ),
      ).thenAnswer((_) async => SignInResult.emailNotVerified);
      await tester.pumpWidget(h.app(const LoginPage()));
      await tester.pumpAndSettle();
      await _fill(tester);
      await _tapLogin(tester);
      await tester.pump();
    }

    testWidgets('starts the 60 second resend cooldown on entry', (
      tester,
    ) async {
      when(() => h.repo.sendVerificationEmail(any())).thenAnswer((_) async {});
      await toPending(tester);

      expect(find.text('Verify Your Email'), findsOneWidget);
      expect(find.text('a@b.co'), findsOneWidget);
      expect(find.text('Resend verification email (60s)'), findsOneWidget);
      expect(_loginEnabled(tester), isFalse);
      await _tapLogin(tester);
      verifyNever(() => h.repo.sendVerificationEmail(any()));

      await tester.pump(const Duration(seconds: 30));
      expect(find.text('Resend verification email (30s)'), findsOneWidget);

      await tester.pump(const Duration(seconds: 30));
      expect(find.text('Resend verification email'), findsOneWidget);
      expect(_loginEnabled(tester), isTrue);

      await _tapLogin(tester);
      await tester.pump();
      verify(() => h.repo.sendVerificationEmail('a@b.co')).called(1);
      expect(h.toaster.messages, ['success: Verification email sent']);
      expect(find.text('Resend verification email (60s)'), findsOneWidget);
      expect(_loginEnabled(tester), isFalse);
    });

    testWidgets('signing in again restarts the cooldown', (tester) async {
      await toPending(tester);
      await tester.pump(const Duration(seconds: 40));
      expect(find.text('Resend verification email (20s)'), findsOneWidget);

      await tester.tap(find.text('Log In'));
      await tester.pump();
      await _fill(tester);
      await _tapLogin(tester);
      await tester.pump();
      expect(find.text('Resend verification email (60s)'), findsOneWidget);
      expect(_loginEnabled(tester), isFalse);
    });

    testWidgets('"Log In" goes back to the form', (tester) async {
      await toPending(tester);
      await tester.tap(find.text('Log In'));
      await tester.pump();
      expect(find.text('Welcome back'), findsOneWidget);
    });

    testWidgets('a failed resend toasts the error and keeps it enabled', (
      tester,
    ) async {
      when(() => h.repo.sendVerificationEmail(any())).thenThrow(
        const ServerFailure(
          statusCode: 429,
          code: 'RATE_LIMITED',
          serverMessage: 'Too many requests',
        ),
      );
      await toPending(tester);
      await tester.pump(const Duration(seconds: 60));
      await _tapLogin(tester);
      await tester.pump();
      expect(h.toaster.messages, ['error: Too many requests']);
      expect(find.text('Resend verification email'), findsOneWidget);
    });
  });

  group('Turnstile', () {
    testWidgets('is not built when the server does not require it', (
      tester,
    ) async {
      await tester.pumpWidget(h.app(const LoginPage()));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('fake-turnstile')), findsNothing);
      expect(h.turnstile.builds, 0);
    });

    testWidgets('gates the button until solved, and resets after a submit', (
      tester,
    ) async {
      h = AuthHarness(security: turnstileOn);
      when(
        () => h.repo.signIn(
          any(),
          any(),
          turnstileToken: any(named: 'turnstileToken'),
        ),
      ).thenThrow(const UnauthorizedFailure(serverMessage: 'Nope'));
      await tester.pumpWidget(h.app(const LoginPage()));
      await tester.pumpAndSettle();
      await _fill(tester);

      expect(find.byKey(const Key('fake-turnstile')), findsOneWidget);
      expect(_loginEnabled(tester), isFalse);

      await tester.tap(find.byKey(const Key('fake-turnstile')));
      await tester.pump();
      expect(_loginEnabled(tester), isTrue);

      await _tapLogin(tester);
      await tester.pump();
      verify(
        () =>
            h.repo.signIn('a@b.co', 'secret-pass', turnstileToken: 'ts-token'),
      ).called(1);
      // Single-use token: the widget was reset and the button is gated again.
      expect(h.turnstile.resets, 1);
      expect(_loginEnabled(tester), isFalse);
    });

    testWidgets('Turnstile enabled for register only does not gate login', (
      tester,
    ) async {
      h = AuthHarness(
        security: const SecurityConfig(
          turnstileEnabled: true,
          siteKey: 'k',
          turnstileActions: {},
        ),
      );
      await tester.pumpWidget(h.app(const LoginPage()));
      await tester.pumpAndSettle();
      await _fill(tester);
      expect(find.byKey(const Key('fake-turnstile')), findsNothing);
      expect(_loginEnabled(tester), isTrue);
    });
  });
}
