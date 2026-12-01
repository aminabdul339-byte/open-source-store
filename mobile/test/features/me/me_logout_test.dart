import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jiyun_app_client/core/session/session_provider.dart';
import 'package:mocktail/mocktail.dart';

import 'me_test_support.dart';

void main() {
  meTestSetUp();

  testWidgets('signed in: shows the profile and logs out after confirming', (
    tester,
  ) async {
    final f = MeFixture(token: 'stored');
    when(() => f.repo.fetchMe()).thenAnswer((_) async => fakeMe());
    when(
      () => f.repo.signOut(),
    ).thenAnswer((_) => f.container.read(sessionProvider.notifier).signOut());
    startAtHome(tester);
    await tester.pumpWidget(f.app());
    await tester.pumpAndSettle();
    await openMe(tester);

    expect(find.text('Alex Chen'), findsOneWidget);
    expect(find.text('AC'), findsOneWidget);

    // Logout lives on My account (the settings gear).
    await tester.tap(find.byKey(const ValueKey('me-settings')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Logout'));
    await tester.pumpAndSettle();
    expect(find.text('Are you sure you want to logout?'), findsOneWidget);

    // Cancel keeps the session.
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    verifyNever(() => f.repo.signOut());
    expect(find.text('Alex Chen'), findsWidgets);

    await tester.tap(find.text('Logout'));
    await tester.pumpAndSettle();
    await tester.tap(
      find
          .descendant(of: find.byType(Dialog), matching: find.text('Logout'))
          .last,
    );
    await tester.pumpAndSettle();

    verify(() => f.repo.signOut()).called(1);
    // Back on Me, now as a guest.
    expect(find.text('Welcome! Join us to get started'), findsOneWidget);
    expect(find.text('Alex Chen'), findsNothing);
  });
}
