import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jiyun_app_client/core/api/api_failure.dart';
import 'package:jiyun_app_client/core/theme/app_colors.dart';
import 'package:jiyun_app_client/shared/widgets/error_state.dart';
import 'package:jiyun_app_client/shared/widgets/primary_button.dart';
import 'package:jiyun_app_client/shared/widgets/skeleton_box.dart';
import 'package:mocktail/mocktail.dart';

import 'account_test_support.dart';

void main() {
  testWidgets('shows name, email, initial, User ID and both security rows', (
    tester,
  ) async {
    phoneSurface(tester);
    final h = AccountHarness();
    await tester.pumpWidget(h.app());
    await tester.pumpAndSettle();

    expect(find.text('My account'), findsOneWidget);
    expect(find.text('Alex Chen'), findsOneWidget);
    expect(find.text('alex.chen@example.com'), findsOneWidget);
    expect(find.text('A'), findsOneWidget);
    expect(find.text('User ID:'), findsOneWidget);
    expect(find.text('HB10293'), findsOneWidget);
    expect(find.text('Security'), findsOneWidget);
    expect(find.text('Change Password'), findsOneWidget);
    expect(find.text('Enter your current password to change it'), findsOne);
    expect(find.text('Change Email'), findsOneWidget);
    expect(find.text('Logout'), findsOneWidget);
  });

  testWidgets('User ID falls back to the id and the avatar to the email', (
    tester,
  ) async {
    phoneSurface(tester);
    final h = AccountHarness(
      me: () async => fakeAccountMe(name: '', memberCode: ''),
    );
    await tester.pumpWidget(h.app());
    await tester.pumpAndSettle();
    expect(find.text('u1'), findsOneWidget);
    expect(find.text('A'), findsOneWidget); // alex.chen@example.com
  });

  testWidgets('profile keeps its size on load and copies the bare User ID', (
    tester,
  ) async {
    phoneSurface(tester);
    final pendingProfile = Completer<void>();
    final h = AccountHarness(
      me: () async {
        await pendingProfile.future;
        return fakeAccountMe();
      },
    );
    final messenger = tester.binding.defaultBinaryMessenger;
    final copied = <String>[];
    var copyFails = false;
    messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'Clipboard.setData') {
        if (copyFails) throw PlatformException(code: 'clipboard-unavailable');
        copied.add((call.arguments as Map)['text'] as String);
      }
      return null;
    });
    addTearDown(
      () => messenger.setMockMethodCallHandler(SystemChannels.platform, null),
    );
    Finder cardAround(Finder content) => find.ancestor(
      of: content,
      matching: find.byWidgetPredicate(
        (widget) =>
            widget is Container &&
            widget.decoration ==
                const BoxDecoration(
                  color: AppColors.background,
                  borderRadius: BorderRadius.all(Radius.circular(14)),
                ),
      ),
    );

    await tester.pumpWidget(h.app());
    await tester.pump();
    final skeletonSize = tester.getSize(
      cardAround(find.byType(SkeletonBox).first),
    );
    expect(skeletonSize.width, 358);

    pendingProfile.complete();
    await tester.pumpAndSettle();
    expect(tester.getSize(cardAround(find.text('Alex Chen'))), skeletonSize);
    expect(find.text('alex.chen@example.com'), findsOneWidget);
    expect(find.text('HB10293'), findsOneWidget);

    final copy = find.bySemanticsLabel('Copy User ID');
    await tester.tap(copy);
    await tester.pumpAndSettle();
    expect(copied, ['HB10293']);
    expect(h.toaster.messages, ['success: Copied to clipboard']);

    copyFails = true;
    await tester.tap(copy);
    await tester.pumpAndSettle();
    expect(h.toaster.messages.last, 'error: Copy failed');
  });

  testWidgets('Change Password is hidden for accounts without a password', (
    tester,
  ) async {
    phoneSurface(tester);
    final h = AccountHarness(me: () async => fakeAccountMe(hasPassword: false));
    await tester.pumpWidget(h.app());
    await tester.pumpAndSettle();
    expect(find.text('Change Password'), findsNothing);
    expect(find.text('Change Email'), findsOneWidget);
  });

  testWidgets('a missing hasPassword counts as having one', (tester) async {
    phoneSurface(tester);
    final h = AccountHarness(me: () async => fakeAccountMe(hasPassword: null));
    await tester.pumpWidget(h.app());
    await tester.pumpAndSettle();
    expect(find.text('Change Password'), findsOneWidget);
  });

  testWidgets('Change Email is hidden when email sending is not configured', (
    tester,
  ) async {
    phoneSurface(tester);
    final h = AccountHarness(
      me: () async => fakeAccountMe(emailDeliveryConfigured: false),
    );
    await tester.pumpWidget(h.app());
    await tester.pumpAndSettle();
    expect(find.text('Change Email'), findsNothing);
    expect(find.text('Change Password'), findsOneWidget);
  });

  testWidgets('no security rows at all hides the Security heading', (
    tester,
  ) async {
    phoneSurface(tester);
    final h = AccountHarness(
      me: () async =>
          fakeAccountMe(hasPassword: false, emailDeliveryConfigured: false),
    );
    await tester.pumpWidget(h.app());
    await tester.pumpAndSettle();
    expect(find.text('Security'), findsNothing);
    expect(find.text('Logout'), findsOneWidget);
  });

  testWidgets('skeleton while loading, then error with retry', (tester) async {
    phoneSurface(tester);
    final first = Completer<void>();
    var calls = 0;
    final h = AccountHarness(
      me: () async {
        calls++;
        if (calls <= 2) {
          await first.future;
          throw const ServerFailure(
            statusCode: 500,
            code: 'X',
            serverMessage: 'Profile unavailable',
          );
        }
        return fakeAccountMe();
      },
    );
    await tester.pumpWidget(h.app());
    await tester.pump();
    expect(find.byType(SkeletonBox), findsWidgets);
    // Logout is reachable even without a profile.
    expect(find.text('Logout'), findsOneWidget);

    first.complete();
    await tester.pumpAndSettle();
    expect(find.byType(ErrorState), findsOneWidget);
    expect(find.text(serviceUnavailableKey), findsOneWidget);

    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    expect(find.text('Alex Chen'), findsOneWidget);
  });

  testWidgets('the rows open Change Password and Change Email', (tester) async {
    phoneSurface(tester);
    final h = AccountHarness();
    await tester.pumpWidget(h.app());
    await tester.pumpAndSettle();

    await tester.tap(find.text('Change Password'));
    await tester.pumpAndSettle();
    expect(label('Current Password'), findsOneWidget);
    await tester.tap(find.bySemanticsLabel('Back'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Change Email'));
    await tester.pumpAndSettle();
    expect(find.text('Modify email address'), findsOneWidget);
  });

  testWidgets('logout: Cancel keeps the session, confirm signs out', (
    tester,
  ) async {
    phoneSurface(tester);
    final h = AccountHarness();
    when(() => h.auth.signOut()).thenAnswer((_) async {});
    await tester.pumpWidget(h.app());
    await tester.pumpAndSettle();

    await tester.tap(find.text('Logout'));
    await tester.pumpAndSettle();
    expect(find.text('Are you sure you want to logout?'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    verifyNever(() => h.auth.signOut());
    expect(find.text('Alex Chen'), findsOneWidget);

    await tester.tap(find.text('Logout'));
    await tester.pumpAndSettle();
    await tester.tap(
      find.descendant(
        of: find.byType(PrimaryButton),
        matching: find.text('Logout'),
      ),
    );
    await tester.pumpAndSettle();
    verify(() => h.auth.signOut()).called(1);
    // Lands on the Me tab, as logging out there does.
    expect(find.text('ME TAB'), findsOneWidget);
  });

  testWidgets('the Delete account link opens the delete page', (tester) async {
    phoneSurface(tester);
    final h = AccountHarness();
    await tester.pumpWidget(h.app());
    await tester.pumpAndSettle();
    expect(find.text('Delete account'), findsOneWidget);
    await tester.ensureVisible(find.text('Delete account'));
    await tester.tap(find.text('Delete account'));
    await tester.pumpAndSettle();
    expect(find.text('Delete alex.chen@example.com?'), findsOneWidget);
  });
}
