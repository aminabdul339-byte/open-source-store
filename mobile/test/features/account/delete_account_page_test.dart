import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:jiyun_app_client/core/api/api_failure.dart';
import 'package:jiyun_app_client/shared/widgets/primary_button.dart';
import 'package:mocktail/mocktail.dart';

import 'account_test_support.dart';

const _start = '/member-center/profile/delete';
const _agree =
    'I understand my account and its data will be permanently deleted.';

Future<AccountHarness> _open(
  WidgetTester tester, {
  bool? hasPassword = true,
}) async {
  phoneSurface(tester);
  final h = AccountHarness(
    me: () async => fakeAccountMe(hasPassword: hasPassword),
  );
  when(() => h.auth.signOut()).thenAnswer((_) async {});
  await tester.pumpWidget(h.app(start: _start));
  await tester.pumpAndSettle();
  return h;
}

Future<void> _agreeTap(WidgetTester tester) async {
  await tester.ensureVisible(find.text(_agree));
  await tester.pumpAndSettle();
  await tester.tap(find.text(_agree));
}

Future<void> _tapDelete(WidgetTester tester) async {
  await tester.tap(find.text('Delete account').last);
  await tester.pumpAndSettle();
}

Future<void> _confirmDialog(WidgetTester tester) async {
  await tester.tap(
    find.descendant(
      of: find.byType(PrimaryButton),
      matching: find.text('Delete'),
    ),
  );
  await tester.pumpAndSettle();
}

void _stubClose(AccountHarness h) => when(
  () => h.account.closeAccount(
    password: any(named: 'password'),
    code: any(named: 'code'),
  ),
).thenAnswer((_) async {});

void main() {
  testWidgets('password variant shows the canvas copy and a password field', (
    tester,
  ) async {
    await _open(tester);
    expect(find.text('Delete alex.chen@example.com?'), findsOneWidget);
    expect(
      find.text("This permanently removes your account. It can't be undone."),
      findsOneWidget,
    );
    expect(find.text('Before you delete'), findsOneWidget);
    expect(find.text('Ship out parcels still in our warehouse.'), findsOne);
    expect(label('Current Password'), findsOneWidget);
    expect(label('Verification Code'), findsNothing);
    expect(find.text('Get verification code'), findsNothing);
    expect(find.text(_agree), findsOneWidget);
  });

  testWidgets('disabled until the password and the checkbox are filled', (
    tester,
  ) async {
    final h = await _open(tester);
    _stubClose(h);
    await _tapDelete(tester);
    expect(find.text('Delete account?'), findsNothing);

    await tester.enterText(textField(0), 'secret');
    await tester.pump();
    await _tapDelete(tester);
    expect(find.text('Delete account?'), findsNothing);

    await _agreeTap(tester);
    await tester.pump();
    await tester.enterText(textField(0), '');
    await tester.pump();
    await _tapDelete(tester);
    expect(find.text('Delete account?'), findsNothing);
    verifyNever(
      () => h.account.closeAccount(
        password: any(named: 'password'),
        code: any(named: 'code'),
      ),
    );
  });

  testWidgets('cancelling the confirm dialog sends nothing', (tester) async {
    final h = await _open(tester);
    await tester.enterText(textField(0), 'secret');
    await _agreeTap(tester);
    await tester.pump();
    await _tapDelete(tester);
    expect(find.text('Delete account?'), findsOneWidget);
    expect(
      find.text(
        "You will be signed out and won't be able to sign in with this account again.",
      ),
      findsOneWidget,
    );
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    verifyNever(
      () => h.account.closeAccount(
        password: any(named: 'password'),
        code: any(named: 'code'),
      ),
    );
    expect(find.text('Delete account?'), findsNothing);
    verifyNever(() => h.auth.signOut());
  });

  testWidgets('success signs out, lands on Home and toasts', (tester) async {
    final h = await _open(tester);
    _stubClose(h);
    await tester.enterText(textField(0), 'secret');
    await _agreeTap(tester);
    await tester.pump();
    await _tapDelete(tester);
    await _confirmDialog(tester);
    verify(() => h.account.closeAccount(password: 'secret', code: null))
        .called(1);
    verify(() => h.auth.signOut()).called(1);
    expect(find.text('HOME TAB'), findsOneWidget);
    expect(h.toaster.messages, ['success: Your account has been closed']);
  });

  testWidgets('a server error toasts and keeps the page and session', (
    tester,
  ) async {
    final h = await _open(tester);
    when(
      () => h.account.closeAccount(
        password: any(named: 'password'),
        code: any(named: 'code'),
      ),
    ).thenThrow(
      const ServerFailure(
        statusCode: 403,
        code: 'FORBIDDEN',
        serverMessage: 'Current password was not accepted.',
      ),
    );
    await tester.enterText(textField(0), 'nope');
    await _agreeTap(tester);
    await tester.pump();
    await _tapDelete(tester);
    await _confirmDialog(tester);
    expect(h.toaster.messages, ['error: Current password was not accepted.']);
    verifyNever(() => h.auth.signOut());
    expect(find.text('HOME TAB'), findsNothing);
    expect(find.text('Delete alex.chen@example.com?'), findsOneWidget);
  });

  testWidgets('a second tap while the request runs sends only one', (
    tester,
  ) async {
    final h = await _open(tester);
    final pending = Completer<void>();
    when(
      () => h.account.closeAccount(
        password: any(named: 'password'),
        code: any(named: 'code'),
      ),
    ).thenAnswer((_) => pending.future);
    await tester.enterText(textField(0), 'secret');
    await _agreeTap(tester);
    await tester.pump();
    await _tapDelete(tester);
    await _confirmDialog(tester);
    expect(find.text('Submitting…'), findsOneWidget);
    await tester.tap(find.text('Submitting…'));
    await tester.pump();
    verify(
      () => h.account.closeAccount(
        password: any(named: 'password'),
        code: any(named: 'code'),
      ),
    ).called(1);
    pending.complete();
    await tester.pumpAndSettle();
  });

  testWidgets('code variant: get code, countdown, then close with the code', (
    tester,
  ) async {
    final h = await _open(tester, hasPassword: false);
    _stubClose(h);
    when(() => h.account.sendCloseAccountChallenge()).thenAnswer((_) async {});
    expect(label('Current Password'), findsNothing);
    expect(label('Verification Code'), findsOneWidget);

    await tester.tap(find.text('Get verification code'));
    await tester.pump();
    await tester.pump();
    verify(() => h.account.sendCloseAccountChallenge()).called(1);
    expect(h.toaster.messages, ['success: Verification code sent']);
    expect(find.text('60s'), findsOneWidget);

    await tester.enterText(textField(0), '123456');
    await _agreeTap(tester);
    await tester.pump();
    await _tapDelete(tester);
    await _confirmDialog(tester);
    verify(() => h.account.closeAccount(password: null, code: '123456'))
        .called(1);
    expect(find.text('HOME TAB'), findsOneWidget);
  });
}
