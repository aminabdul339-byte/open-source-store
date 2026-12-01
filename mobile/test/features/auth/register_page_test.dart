import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jiyun_app_client/core/api/api_failure.dart';
import 'package:jiyun_app_client/features/auth/data/auth_repository.dart';
import 'package:jiyun_app_client/features/auth/register_page.dart';
import 'package:jiyun_app_client/shared/widgets/primary_button.dart';
import 'package:mocktail/mocktail.dart';

import 'auth_test_support.dart';

Finder _field(int index) => find.byType(TextField).at(index);

Future<void> _fill(
  WidgetTester tester, {
  String password = 'secret-pass',
  String confirm = 'secret-pass',
}) async {
  await tester.enterText(_field(0), ' Alex Chen ');
  await tester.enterText(_field(1), 'a@b.co');
  await tester.enterText(_field(2), password);
  await tester.enterText(_field(3), confirm);
  await tester.pump();
}

Future<void> _submit(WidgetTester tester) async {
  await tester.ensureVisible(find.byType(PrimaryButton));
  await tester.tap(find.byType(PrimaryButton));
  await tester.pump();
}

Future<void> _agree(WidgetTester tester) async {
  await tester.ensureVisible(find.byKey(const Key('register-agree')));
  await tester.tap(find.byKey(const Key('register-agree')));
  await tester.pump();
}

void _stubSignUp(AuthHarness h, [SignUpResult? result]) {
  when(
    () => h.repo.signUp(
      any(),
      any(),
      any(),
      turnstileToken: any(named: 'turnstileToken'),
    ),
  ).thenAnswer((_) async => result ?? SignUpResult.verificationRequired);
}

void main() {
  late AuthHarness h;

  setUp(() => h = AuthHarness());

  testWidgets('password hint turns red while shorter than 8', (tester) async {
    await tester.pumpWidget(h.app(const RegisterPage()));
    await tester.pumpAndSettle();

    Color hintColor() =>
        tester.widget<Text>(find.text('At least 8 characters')).style!.color!;
    final neutral = hintColor();

    await tester.enterText(_field(2), 'abc');
    await tester.pump();
    expect(hintColor(), const Color(0xFFCF0C02));

    await tester.enterText(_field(2), 'abcdefgh');
    await tester.pump();
    expect(hintColor(), neutral);
  });

  testWidgets('mismatching passwords toast and do not call the API', (
    tester,
  ) async {
    _stubSignUp(h);
    await tester.pumpWidget(h.app(const RegisterPage()));
    await tester.pumpAndSettle();
    await _fill(tester, confirm: 'different-pass');
    await _agree(tester);
    await _submit(tester);

    expect(h.toaster.messages, ['error: Passwords do not match']);
    verifyNever(
      () => h.repo.signUp(
        any(),
        any(),
        any(),
        turnstileToken: any(named: 'turnstileToken'),
      ),
    );
  });

  testWidgets('a short password toasts the length rule', (tester) async {
    await tester.pumpWidget(h.app(const RegisterPage()));
    await tester.pumpAndSettle();
    await _fill(tester, password: 'short', confirm: 'short');
    await _submit(tester);
    expect(h.toaster.messages, [
      'error: Password must be at least 8 characters',
    ]);
  });

  testWidgets('the agreement is required', (tester) async {
    _stubSignUp(h);
    await tester.pumpWidget(h.app(const RegisterPage()));
    await tester.pumpAndSettle();
    await _fill(tester);
    await _submit(tester);

    expect(h.toaster.messages, ['error: Please agree to the terms']);
    verifyNever(
      () => h.repo.signUp(
        any(),
        any(),
        any(),
        turnstileToken: any(named: 'turnstileToken'),
      ),
    );
  });

  testWidgets('empty fields do nothing', (tester) async {
    await tester.pumpWidget(h.app(const RegisterPage()));
    await tester.pumpAndSettle();
    await _submit(tester);
    expect(h.toaster.messages, isEmpty);
  });

  testWidgets('success shows the verify-your-email state', (tester) async {
    _stubSignUp(h);
    await tester.pumpWidget(h.app(const RegisterPage()));
    await tester.pumpAndSettle();
    await _fill(tester);
    await _agree(tester);
    await _submit(tester);
    await tester.pump();

    verify(
      () => h.repo.signUp(
        'Alex Chen',
        'a@b.co',
        'secret-pass',
        turnstileToken: null,
      ),
    ).called(1);
    expect(h.toaster.messages, ['success: Verification email sent']);
    expect(find.text('Verify Your Email'), findsOneWidget);
    expect(find.text('a@b.co'), findsOneWidget);
    expect(find.text('Resend verification email (60s)'), findsOneWidget);
  });

  testWidgets('a server error is toasted and the form stays', (tester) async {
    when(
      () => h.repo.signUp(
        any(),
        any(),
        any(),
        turnstileToken: any(named: 'turnstileToken'),
      ),
    ).thenThrow(
      const ServerFailure(
        statusCode: 422,
        code: 'USER_ALREADY_EXISTS',
        serverMessage: 'User already exists',
      ),
    );
    await tester.pumpWidget(h.app(const RegisterPage()));
    await tester.pumpAndSettle();
    await _fill(tester);
    await _agree(tester);
    await _submit(tester);
    await tester.pump();

    expect(h.toaster.messages, ['error: User already exists']);
    expect(find.text('Create Account'), findsOneWidget);
  });

  testWidgets('Turnstile is hidden when the server does not require it', (
    tester,
  ) async {
    await tester.pumpWidget(h.app(const RegisterPage()));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('fake-turnstile')), findsNothing);
  });

  testWidgets('Turnstile gates Sign Up until solved', (tester) async {
    h = AuthHarness(security: turnstileOn);
    _stubSignUp(h);
    await tester.pumpWidget(h.app(const RegisterPage()));
    await tester.pumpAndSettle();
    await _fill(tester);
    await _agree(tester);
    expect(
      tester.widget<PrimaryButton>(find.byType(PrimaryButton)).onPressed,
      isNull,
    );
    await tester.ensureVisible(find.byKey(const Key('fake-turnstile')));
    await tester.tap(find.byKey(const Key('fake-turnstile')));
    await tester.pump();
    await _submit(tester);
    await tester.pump();
    verify(
      () => h.repo.signUp(
        'Alex Chen',
        'a@b.co',
        'secret-pass',
        turnstileToken: 'ts-token',
      ),
    ).called(1);
  });

  testWidgets('the sent state counts down, then resends once and restarts', (
    tester,
  ) async {
    _stubSignUp(h);
    when(() => h.repo.sendVerificationEmail(any())).thenAnswer((_) async {});
    await tester.pumpWidget(h.app(const RegisterPage()));
    await tester.pumpAndSettle();
    await _fill(tester);
    await _agree(tester);
    await _submit(tester);
    await tester.pump();

    bool enabled() =>
        tester.widget<PrimaryButton>(find.byType(PrimaryButton)).onPressed !=
        null;
    expect(find.text('Resend verification email (60s)'), findsOneWidget);
    expect(enabled(), isFalse);
    await tester.tap(find.byType(PrimaryButton));
    await tester.pump();
    verifyNever(() => h.repo.sendVerificationEmail(any()));

    await tester.pump(const Duration(seconds: 60));
    expect(find.text('Resend verification email'), findsOneWidget);
    expect(enabled(), isTrue);

    await tester.tap(find.byType(PrimaryButton));
    await tester.pump();
    verify(() => h.repo.sendVerificationEmail('a@b.co')).called(1);
    expect(find.text('Resend verification email (60s)'), findsOneWidget);
    expect(enabled(), isFalse);
  });
}
