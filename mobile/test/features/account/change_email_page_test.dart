import 'dart:async';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jiyun_app_client/core/api/api_failure.dart';
import 'package:jiyun_app_client/gen/account/models/me.dart';
import 'package:mocktail/mocktail.dart';

import 'account_test_support.dart';

const _start = '/member-center/profile/email';

Future<AccountHarness> _open(
  WidgetTester tester, {
  Future<Me?> Function()? me,
}) async {
  phoneSurface(tester);
  final h = AccountHarness(me: me);
  await tester.pumpWidget(h.app(start: _start));
  await tester.pumpAndSettle();
  return h;
}

void _stubRequest(AccountHarness h, {String pending = 'new@example.com'}) {
  when(
    () => h.account.requestEmailChange(
      email: any(named: 'email'),
      password: any(named: 'password'),
      code: any(named: 'code'),
    ),
  ).thenAnswer((_) async => pending);
}

void main() {
  testWidgets('password variant: fields, disabled until filled, payload, '
      'success shows the pending banner and clears the form', (tester) async {
    final h = await _open(tester);
    _stubRequest(h);
    expect(find.text('Modify email address'), findsOneWidget);
    expect(find.text('Old Email'), findsOneWidget);
    expect(find.text('alex.chen@example.com'), findsOneWidget);
    expect(label('New Email'), findsOneWidget);
    expect(label('Current Password'), findsOneWidget);
    expect(label('Verification Code'), findsNothing);
    expect(find.text('Get verification code'), findsNothing);

    // Disabled: nothing happens.
    await tester.enterText(textField(0), 'new@example.com');
    await tester.tap(find.text('Confirm'));
    await tester.pump();
    verifyNever(
      () => h.account.requestEmailChange(
        email: any(named: 'email'),
        password: any(named: 'password'),
        code: any(named: 'code'),
      ),
    );

    await tester.enterText(textField(1), 'secret');
    await tester.pump();
    await tester.tap(find.text('Confirm'));
    await tester.pumpAndSettle();
    verify(
      () => h.account.requestEmailChange(
        email: 'new@example.com',
        password: 'secret',
        code: null,
      ),
    ).called(1);
    expect(h.toaster.messages, [
      'success: Check your email for a verification link',
    ]);
    expect(find.text('Resend verification email'), findsOneWidget);
    expect(find.textContaining('new@example.com'), findsOneWidget);
    expect(tester.widget<TextField>(textField(0)).controller!.text, isEmpty);
    expect(tester.widget<TextField>(textField(1)).controller!.text, isEmpty);
  });

  testWidgets('an invalid new email toasts and sends nothing', (tester) async {
    final h = await _open(tester);
    await tester.enterText(textField(0), 'not-an-email');
    await tester.enterText(textField(1), 'secret');
    await tester.pump();
    await tester.tap(find.text('Confirm'));
    await tester.pump();
    expect(h.toaster.messages, ['error: Please enter a valid email address']);
    verifyNever(
      () => h.account.requestEmailChange(
        email: any(named: 'email'),
        password: any(named: 'password'),
        code: any(named: 'code'),
      ),
    );
  });

  testWidgets('a rejected change toasts the server message', (tester) async {
    final h = await _open(tester);
    when(
      () => h.account.requestEmailChange(
        email: any(named: 'email'),
        password: any(named: 'password'),
        code: any(named: 'code'),
      ),
    ).thenThrow(
      const ServerFailure(
        statusCode: 409,
        code: 'EMAIL_IN_USE',
        serverMessage: 'Email already in use',
      ),
    );
    await tester.enterText(textField(0), 'taken@example.com');
    await tester.enterText(textField(1), 'secret');
    await tester.pump();
    await tester.tap(find.text('Confirm'));
    await tester.pumpAndSettle();
    expect(h.toaster.messages, ['error: Email already in use']);
    expect(find.text('Resend verification email'), findsNothing);
  });

  testWidgets('double tap on Confirm sends one request', (tester) async {
    final h = await _open(tester);
    final gate = Completer<String>();
    when(
      () => h.account.requestEmailChange(
        email: any(named: 'email'),
        password: any(named: 'password'),
        code: any(named: 'code'),
      ),
    ).thenAnswer((_) => gate.future);
    await tester.enterText(textField(0), 'new@example.com');
    await tester.enterText(textField(1), 'secret');
    await tester.pump();
    await tester.tap(find.text('Confirm'));
    await tester.pump();
    expect(find.text('Submitting…'), findsOneWidget);
    await tester.tap(find.text('Submitting…'));
    await tester.pump();
    verify(
      () => h.account.requestEmailChange(
        email: 'new@example.com',
        password: 'secret',
        code: null,
      ),
    ).called(1);
    gate.complete('new@example.com');
    await tester.pumpAndSettle();
  });

  testWidgets('code variant: code field, 60 s countdown, payload', (
    tester,
  ) async {
    final h = await _open(
      tester,
      me: () async => fakeAccountMe(hasPassword: false),
    );
    _stubRequest(h);
    when(() => h.account.sendEmailChallenge()).thenAnswer((_) async {});
    expect(label('Current Password'), findsNothing);
    expect(label('Verification Code'), findsOneWidget);
    expect(find.text('Get verification code'), findsOneWidget);

    await tester.tap(find.text('Get verification code'));
    await tester.pump();
    await tester.pump();
    verify(() => h.account.sendEmailChallenge()).called(1);
    expect(h.toaster.messages, ['success: Verification code sent']);
    expect(find.text('60s'), findsOneWidget);

    // Tapping during the countdown does nothing.
    await tester.tap(find.text('60s'));
    await tester.pump();
    verifyNever(() => h.account.sendEmailChallenge());

    await tester.pump(const Duration(seconds: 1));
    expect(find.text('59s'), findsOneWidget);
    await tester.pump(const Duration(seconds: 59));
    expect(find.text('Get verification code'), findsOneWidget);

    await tester.enterText(textField(0), 'new@example.com');
    await tester.enterText(textField(1), ' 123456 ');
    await tester.pump();
    await tester.tap(find.text('Confirm'));
    await tester.pumpAndSettle();
    verify(
      () => h.account.requestEmailChange(
        email: 'new@example.com',
        password: null,
        code: '123456',
      ),
    ).called(1);
  });

  testWidgets('sending the code shows Sending and a failure toasts', (
    tester,
  ) async {
    final h = await _open(
      tester,
      me: () async => fakeAccountMe(hasPassword: false),
    );
    final gate = Completer<void>();
    when(() => h.account.sendEmailChallenge()).thenAnswer((_) => gate.future);
    await tester.tap(find.text('Get verification code'));
    await tester.pump();
    expect(find.text('Sending'), findsOneWidget);
    await tester.tap(find.text('Sending'));
    await tester.pump();
    verify(() => h.account.sendEmailChallenge()).called(1);

    gate.completeError(const NetworkFailure());
    await tester.pumpAndSettle();
    expect(h.toaster.messages, [
      'error: ${'Failed to send verification code Please try again'.tr()}',
    ]);
    // No countdown after a failure.
    expect(find.text('Get verification code'), findsOneWidget);
  });

  testWidgets('pending change: banner from the profile, Resend and Cancel', (
    tester,
  ) async {
    final h = await _open(
      tester,
      me: () async => fakeAccountMe(pendingEmail: 'alex.new@example.com'),
    );
    when(() => h.account.resendEmailChange()).thenAnswer((_) async {});
    when(() => h.account.cancelEmailChange()).thenAnswer((_) async {});
    expect(
      find.textContaining('Check your email for a verification link'),
      findsOneWidget,
    );
    expect(find.textContaining('alex.new@example.com'), findsOneWidget);

    await tester.tap(find.text('Resend verification email'));
    await tester.pumpAndSettle();
    verify(() => h.account.resendEmailChange()).called(1);
    expect(h.toaster.messages, ['success: Verification email sent']);
    expect(find.text('Resend verification email'), findsOneWidget);

    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    verify(() => h.account.cancelEmailChange()).called(1);
    expect(find.text('Resend verification email'), findsNothing);
  });

  testWidgets('a failed resend toasts the server message', (tester) async {
    final h = await _open(
      tester,
      me: () async => fakeAccountMe(pendingEmail: 'alex.new@example.com'),
    );
    when(() => h.account.resendEmailChange()).thenThrow(
      const ServerFailure(
        statusCode: 429,
        code: 'RATE',
        serverMessage: 'Too many requests',
      ),
    );
    await tester.tap(find.text('Resend verification email'));
    await tester.pumpAndSettle();
    expect(h.toaster.messages, ['error: Too many requests']);
    expect(find.text('Resend verification email'), findsOneWidget);
  });
}
