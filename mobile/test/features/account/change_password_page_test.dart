import 'dart:async';
import 'dart:ui' show Tristate;

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jiyun_app_client/core/api/api_failure.dart';
import 'package:mocktail/mocktail.dart';

import 'account_test_support.dart';

const _start = '/member-center/profile/password';

Future<AccountHarness> _open(WidgetTester tester) async {
  phoneSurface(tester);
  final h = AccountHarness();
  await tester.pumpWidget(h.app(start: _start));
  await tester.pumpAndSettle();
  return h;
}

Future<void> _fill(
  WidgetTester tester, {
  String current = '',
  String next = '',
  String confirm = '',
}) async {
  if (current.isNotEmpty) await tester.enterText(textField(0), current);
  if (next.isNotEmpty) await tester.enterText(textField(1), next);
  if (confirm.isNotEmpty) await tester.enterText(textField(2), confirm);
  await tester.pump();
}

bool _confirmEnabled(WidgetTester tester) =>
    tester
        .getSemantics(find.bySemanticsLabel('Confirm'))
        .getSemanticsData()
        .flagsCollection
        .isEnabled ==
    Tristate.isTrue;

void main() {
  testWidgets('renders the fields and keeps Confirm disabled until the current '
      'password is typed', (tester) async {
    final h = await _open(tester);
    expect(find.text('Enter your current password to change it'), findsOne);
    expect(label('Current Password'), findsOneWidget);
    expect(label('New Password'), findsOneWidget);
    expect(label('* Confirm Password'), findsOneWidget);
    expect(fieldWithHint('Please enter new password'), findsOneWidget);

    await tester.tap(find.text('Confirm'));
    await tester.pump();
    expect(h.toaster.messages, isEmpty);
    verifyNever(() => h.account.changePassword(any(), any()));

    await _fill(tester, current: 'old');
    await tester.tap(find.text('Confirm'));
    await tester.pump();
    expect(h.toaster.messages, [
      'error: Please enter and confirm your new password',
    ]);
  });

  testWidgets('mismatching passwords toast and call nothing', (tester) async {
    final h = await _open(tester);
    await _fill(tester, current: 'old', next: 'abcdefgh', confirm: 'abcdefgX');
    await tester.tap(find.text('Confirm'));
    await tester.pump();
    expect(h.toaster.messages, ['error: Passwords do not match']);
    verifyNever(() => h.account.changePassword(any(), any()));
  });

  testWidgets('success sends both passwords, toasts, clears the fields', (
    tester,
  ) async {
    final h = await _open(tester);
    when(() => h.account.changePassword(any(), any())).thenAnswer((_) async {});
    await _fill(
      tester,
      current: 'old-pass',
      next: 'new-pass1',
      confirm: 'new-pass1',
    );
    await tester.tap(find.text('Confirm'));
    await tester.pumpAndSettle();

    verify(() => h.account.changePassword('old-pass', 'new-pass1')).called(1);
    expect(h.toaster.messages, ['success: Password updated successfully']);
    for (var i = 0; i < 3; i++) {
      expect(tester.widget<TextField>(textField(i)).controller!.text, isEmpty);
    }
    // Stays on the page, button disabled again (no current password).
    expect(label('Current Password'), findsOneWidget);
    expect(_confirmEnabled(tester), isFalse);
  });

  testWidgets('a server error is toasted as returned and keeps the input', (
    tester,
  ) async {
    final h = await _open(tester);
    when(() => h.account.changePassword(any(), any())).thenThrow(
      const ServerFailure(
        statusCode: 400,
        code: 'INVALID_PASSWORD',
        serverMessage: 'Invalid password',
      ),
    );
    await _fill(
      tester,
      current: 'bad',
      next: 'new-pass1',
      confirm: 'new-pass1',
    );
    await tester.tap(find.text('Confirm'));
    await tester.pumpAndSettle();
    expect(h.toaster.messages, ['error: Invalid password']);
    expect(tester.widget<TextField>(textField(0)).controller!.text, 'bad');
    expect(find.text('Confirm'), findsOneWidget);
  });

  testWidgets('an error without a server message uses the site fallback', (
    tester,
  ) async {
    final h = await _open(tester);
    when(() => h.account.changePassword(any(), any()))
        .thenThrow(const NetworkFailure());
    await _fill(tester, current: 'a', next: 'b', confirm: 'b');
    await tester.tap(find.text('Confirm'));
    await tester.pumpAndSettle();
    expect(h.toaster.messages, [
      'error: ${'Failed to change password Please try again'.tr()}',
    ]);
  });

  testWidgets('double tap sends one request and shows Updating meanwhile', (
    tester,
  ) async {
    final h = await _open(tester);
    final gate = Completer<void>();
    when(() => h.account.changePassword(any(), any()))
        .thenAnswer((_) => gate.future);
    await _fill(tester, current: 'old', next: 'new', confirm: 'new');
    await tester.tap(find.text('Confirm'));
    await tester.pump();
    expect(find.text('Updating'.tr()), findsOneWidget);
    await tester.tap(find.text('Updating'.tr()));
    await tester.pump();
    verify(() => h.account.changePassword('old', 'new')).called(1);

    gate.complete();
    await tester.pumpAndSettle();
    expect(find.text('Confirm'), findsOneWidget);
    expect(h.toaster.messages, ['success: Password updated successfully']);
  });
}
