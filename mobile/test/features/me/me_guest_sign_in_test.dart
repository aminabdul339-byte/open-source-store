import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jiyun_app_client/core/session/session_provider.dart';
import 'package:jiyun_app_client/features/auth/data/auth_repository.dart';
import 'package:jiyun_app_client/shared/widgets/primary_button.dart';
import 'package:mocktail/mocktail.dart';

import 'me_test_support.dart';

void main() {
  meTestSetUp();

  testWidgets('guest: sign in from the Me tab ends on an authenticated Me', (
    tester,
  ) async {
    final f = MeFixture();
    when(() => f.repo.fetchMe()).thenAnswer((_) async => fakeMe());
    when(
      () => f.repo.signIn(
        any(),
        any(),
        turnstileToken: any(named: 'turnstileToken'),
      ),
    ).thenAnswer((_) async {
      await f.container.read(sessionProvider.notifier).signIn('signed.token');
      return SignInResult.signedIn;
    });
    startAtHome(tester);
    await tester.pumpWidget(f.app());
    await tester.pumpAndSettle();
    await openMe(tester);

    expect(find.text('Welcome! Join us to get started'), findsOneWidget);
    expect(find.text('Sign Up'), findsOneWidget);
    await tester.tap(find.text('Login'));
    await tester.pumpAndSettle();
    expect(find.text('Welcome back'), findsOneWidget);

    await tester.enterText(find.byType(TextField).at(0), 'alex@example.com');
    await tester.enterText(find.byType(TextField).at(1), 'secret-pass');
    await tester.pump();
    await tester.tap(find.byType(PrimaryButton));
    await tester.pumpAndSettle();

    // The sign-in gate sent the customer back to the (now authenticated) tab.
    expect(find.text('Welcome back'), findsNothing);
    expect(find.text('Alex Chen'), findsOneWidget);
    expect(find.text('Member HB10293'), findsOneWidget);
    expect(find.byKey(const ValueKey('me-settings')), findsOneWidget);
    expect(find.text('Welcome! Join us to get started'), findsNothing);
  });
}
